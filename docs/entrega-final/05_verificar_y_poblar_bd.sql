-- =====================================================================================
-- MarketMaps — Verificación y poblamiento de la base de datos (Supabase / PostgreSQL)
-- =====================================================================================
--
-- Cómo ejecutar:
--   Supabase Dashboard → SQL Editor → pegar el archivo completo → Run.
--   Se ejecuta con el rol `postgres` del editor, que no está sujeto a RLS. Es necesario,
--   porque `offers` y `stores` no permiten escrituras directas desde la aplicación.
--
-- Requisitos:
--   Todas las migraciones de supabase/migrations/ aplicadas (20261002000000 → 20261009000000).
--
-- Qué hace:
--   PARTE 1  Muestra el conteo actual de filas de TODAS las tablas del esquema `public`.
--   PARTE 2  Inserta datos de demostración del Gran Concepción / Talcahuano SOLO en las
--            tablas con menos de 10 filas, hasta dejarlas con al menos 10:
--              2.1 stores            (locales)
--              2.2 offers            (ofertas vigentes, asociadas a locales existentes)
--              2.3 auth.users        (10 usuarios anónimos de demostración, si hacen falta)
--              2.4 user_preferences  (categorías favoritas)
--              2.5 offer_votes       (votos, con ajuste de los contadores de `offers`)
--   PARTE 3  Repite el conteo para verificar el resultado.
--
-- Por qué es seguro:
--   * Todo corre en una sola transacción: si algo falla, no se guarda nada.
--   * Cada bloque revisa el conteo antes de insertar y, si la tabla ya tiene 10 o más filas,
--     no hace nada. Se puede ejecutar varias veces.
--   * No modifica ni borra datos existentes. La única excepción son los contadores
--     `confirmations` / `reports` de las ofertas que reciben votos nuevos, que se
--     incrementan para mantenerlos consistentes con `offer_votes` (igual que set_offer_vote).
--   * Respeta todas las restricciones del modelo: categorías válidas, precios entre $50 y
--     $500.000, nombres de 2 a 80 caracteres, ubicaciones dentro del área de cobertura
--     (≤ 40 km de Concepción), un voto por usuario y oferta, y ningún autovoto.
--   * Los usuarios de demostración son anónimos, tienen UUID fijo con prefijo `de000000-`
--     y la marca `raw_user_meta_data.demo_seed = true`, para identificarlos y borrarlos
--     fácilmente (ver el bloque de limpieza al final).
--
-- Nota: las coordenadas y direcciones son aproximadas y sirven solo como datos de prueba.
-- =====================================================================================


-- =====================================================================================
-- PARTE 1 — Conteo actual de filas de todas las tablas de `public`
-- =====================================================================================
-- Recorre dinámicamente information_schema, así que incluye cualquier tabla nueva.

select
  t.table_name as tabla,
  (xpath(
     '/row/filas/text()',
     query_to_xml(format('select count(*) as filas from %I.%I', t.table_schema, t.table_name),
                  false, true, '')
   ))[1]::text::bigint as filas
from information_schema.tables t
where t.table_schema = 'public'
  and t.table_type = 'BASE TABLE'
order by t.table_name;

-- Referencia: usuarios registrados en Supabase Auth (anónimos + vinculados).
select count(*) as usuarios_auth from auth.users;


-- =====================================================================================
-- PARTE 2 — Poblamiento condicional (solo tablas con menos de 10 filas)
-- =====================================================================================

begin;

-- -------------------------------------------------------------------------------------
-- 2.1 stores — Supermercados y almacenes de Talcahuano, Hualpén, Concepción y alrededores
-- -------------------------------------------------------------------------------------
do $$
declare
  current_count integer;
  inserted integer;
begin
  select count(*) into current_count from public.stores;

  if current_count >= 10 then
    raise notice '[stores] % filas: no se insertan datos.', current_count;
    return;
  end if;

  -- Nota: extensions.st_makepoint recibe (longitud, latitud).
  with demo (name, address, lat, lng) as (
    values
      ('Unimarc Talcahuano Centro',      'Calle Colón, Talcahuano',                     -36.7142, -73.1131),
      ('Santa Isabel Las Higueras',      'Av. Colón, sector Las Higueras, Talcahuano',  -36.7357, -73.1018),
      ('Líder Trébol',                   'Av. Jorge Alessandri, Talcahuano',            -36.7931, -73.0641),
      ('Jumbo Mall Plaza Trébol',        'Av. Jorge Alessandri, Talcahuano',            -36.7899, -73.0672),
      ('Acuenta Hualpén',                'Av. Colón, Hualpén',                          -36.7702, -73.0853),
      ('Mayorista 10 Hualpén',           'Av. Gran Bretaña, Hualpén',                   -36.7801, -73.0902),
      ('Almacén Doña Marta',             'Pasaje Los Aromos, Talcahuano',               -36.7268, -73.1065),
      ('Feria Libre Talcahuano',         'Calle Valdivia, Talcahuano',                  -36.7205, -73.1168),
      ('Panadería La Espiga',            'Av. Las Golondrinas, Hualpén',                -36.7884, -73.0948),
      ('Tottus Concepción Centro',       'Av. Los Carrera, Concepción',                 -36.8268, -73.0503),
      ('Unimarc San Pedro de la Paz',    'Av. Pedro Aguirre Cerda, San Pedro de la Paz', -36.8431, -73.1052),
      ('Santa Isabel Chiguayante',       'Av. 8 Oriente, Chiguayante',                  -36.9248, -73.0302)
  ),
  ins as (
    insert into public.stores (name, address, location, created_by)
    select
      d.name,
      d.address,
      extensions.st_setsrid(extensions.st_makepoint(d.lng, d.lat), 4326)::extensions.geography,
      null
    from demo d
    -- Misma regla de deduplicación que submit_offer: mismo nombre a menos de 150 m.
    where not exists (
      select 1
      from public.stores s
      where lower(s.name) = lower(d.name)
        and extensions.st_dwithin(
              s.location,
              extensions.st_setsrid(extensions.st_makepoint(d.lng, d.lat), 4326)::extensions.geography,
              150)
    )
    returning 1
  )
  select count(*) into inserted from ins;

  raise notice '[stores] tenía % filas; se insertaron %.', current_count, inserted;
end;
$$;


-- -------------------------------------------------------------------------------------
-- 2.2 offers — Ofertas vigentes (publicadas en las últimas horas, visibles 7 días)
-- -------------------------------------------------------------------------------------
-- Cada producto se asigna a un local. Se prefieren los locales de demostración de 2.1 y,
-- si faltan, se reparten entre los locales existentes. store_name y location se copian
-- del local (desnormalización exigida por el modelo, igual que en submit_offer).
do $$
declare
  current_count integer;
  store_count integer;
  inserted integer;
begin
  select count(*) into current_count from public.offers;

  if current_count >= 10 then
    raise notice '[offers] % filas: no se insertan datos.', current_count;
    return;
  end if;

  select count(*) into store_count from public.stores;
  if store_count = 0 then
    raise exception '[offers] No hay locales en public.stores; no se pueden crear ofertas.';
  end if;

  with demo (n, preferred_store, product, price, category, age) as (
    values
      ( 1, 'Unimarc Talcahuano Centro',   'Leche entera Colun 1 L',            1150, 'lacteos',         interval '35 minutes'),
      ( 2, 'Santa Isabel Las Higueras',   'Pan hallulla 1 kg',                 1890, 'panaderia',       interval '1 hour'),
      ( 3, 'Líder Trébol',                'Arroz grado 1 Tucapel 1 kg',        1590, 'abarrotes',       interval '2 hours'),
      ( 4, 'Jumbo Mall Plaza Trébol',     'Aceite vegetal Belmont 1 L',        2490, 'abarrotes',       interval '3 hours'),
      ( 5, 'Acuenta Hualpén',             'Coca-Cola 3 L',                     2990, 'bebidas',         interval '4 hours'),
      ( 6, 'Mayorista 10 Hualpén',        'Detergente en polvo 3 kg',          6990, 'aseo',            interval '5 hours'),
      ( 7, 'Almacén Doña Marta',          'Huevos color 12 unidades',          3290, 'abarrotes',       interval '6 hours'),
      ( 8, 'Feria Libre Talcahuano',      'Tomate larga vida 1 kg',            1200, 'frutas_verduras', interval '8 hours'),
      ( 9, 'Feria Libre Talcahuano',      'Merluza fresca 1 kg',               3990, 'carnes',          interval '9 hours'),
      (10, 'Panadería La Espiga',         'Marraqueta 1 kg',                   1790, 'panaderia',       interval '12 hours'),
      (11, 'Tottus Concepción Centro',    'Yogur batido frutilla 1 L',         1690, 'lacteos',         interval '1 day'),
      (12, 'Unimarc San Pedro de la Paz', 'Pechuga de pollo deshuesada 1 kg',  5990, 'carnes',          interval '1 day 6 hours'),
      (13, 'Santa Isabel Chiguayante',    'Papel higiénico doble hoja 12 rollos', 5490, 'aseo',         interval '2 days'),
      (14, 'Líder Trébol',                'Fideos spaghetti Carozzi 400 g',     990, 'abarrotes',       interval '3 days')
  ),
  ranked_stores as (
    -- Primero los locales de demostración (por nombre); luego el resto, por antigüedad.
    select
      s.id, s.name, s.location,
      row_number() over (
        order by (s.name in (select preferred_store from demo)) desc, s.created_at, s.id
      ) as rn
    from public.stores s
  ),
  assigned as (
    select
      d.*,
      coalesce(
        (select rs.id from ranked_stores rs where rs.name = d.preferred_store order by rs.rn limit 1),
        (select rs.id from ranked_stores rs where rs.rn = ((d.n - 1) % store_count) + 1)
      ) as store_id
    from demo d
  ),
  ins as (
    insert into public.offers
      (product, price, store_name, location, store_id, category, created_at, created_by)
    select
      a.product, a.price, s.name, s.location, s.id, a.category, now() - a.age, null
    from assigned a
    join public.stores s on s.id = a.store_id
    -- No repetir la misma oferta (mismo local, producto y precio).
    where not exists (
      select 1 from public.offers o
      where o.store_id = s.id
        and lower(o.product) = lower(a.product)
        and o.price = a.price
    )
    returning 1
  )
  select count(*) into inserted from ins;

  raise notice '[offers] tenía % filas; se insertaron %.', current_count, inserted;
end;
$$;


-- -------------------------------------------------------------------------------------
-- 2.3 auth.users — Usuarios anónimos de demostración
-- -------------------------------------------------------------------------------------
-- offer_votes y user_preferences referencian a auth.users. user_preferences admite una
-- fila por usuario, por lo que llegar a 10 filas requiere al menos 10 usuarios.
-- Para no alterar la experiencia de usuarios reales, 2.4 y 2.5 usan SOLO estos usuarios
-- de demostración: nunca se asignan preferencias ni votos a cuentas reales.
-- Los usuarios creados aquí son anónimos y nunca inician sesión. Los campos de token se
-- dejan como '' (no NULL) para que el panel de Authentication de Supabase los liste sin
-- errores. Solo se crean si user_preferences u offer_votes tienen menos de 10 filas, y
-- ON CONFLICT evita duplicarlos si el script se ejecuta de nuevo.
do $$
declare
  user_count integer;
  prefs_count integer;
  votes_count integer;
  inserted integer;
begin
  select count(*) into user_count from auth.users;
  select count(*) into prefs_count from public.user_preferences;
  select count(*) into votes_count from public.offer_votes;

  if prefs_count >= 10 and votes_count >= 10 then
    raise notice '[auth.users] user_preferences y offer_votes ya tienen ≥ 10 filas: no se crean usuarios.';
    return;
  end if;

  with ins as (
    insert into auth.users (
      instance_id, id, aud, role, is_anonymous,
      raw_app_meta_data, raw_user_meta_data,
      created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change
    )
    select
      '00000000-0000-0000-0000-000000000000'::uuid,
      ('de000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
      'authenticated',
      'authenticated',
      true,
      '{"provider": "anonymous", "providers": ["anonymous"]}'::jsonb,
      jsonb_build_object('demo_seed', true, 'demo_label', 'Vecino demo ' || g),
      now() - make_interval(days => 10 - g),
      now(),
      '', '', '', ''
    from generate_series(1, 10) as g
    on conflict (id) do nothing
    returning 1
  )
  select count(*) into inserted from ins;

  raise notice '[auth.users] tenía % usuarios; se crearon % usuarios demo.', user_count, inserted;
end;
$$;


-- -------------------------------------------------------------------------------------
-- 2.4 user_preferences — Categorías favoritas («Para ti»)
-- -------------------------------------------------------------------------------------
-- Solo para usuarios de DEMOSTRACIÓN que aún no tienen preferencias (no toca cuentas reales
-- ni sobrescribe preferencias existentes). Siempre hay suficientes: existen 10 usuarios demo
-- y, como mucho, current_count de ellos ya tienen fila.
do $$
declare
  current_count integer;
  missing integer;
  inserted integer;
begin
  select count(*) into current_count from public.user_preferences;

  if current_count >= 10 then
    raise notice '[user_preferences] % filas: no se insertan datos.', current_count;
    return;
  end if;

  missing := 10 - current_count;

  with demo (n, cats) as (
    values
      ( 1, array['lacteos', 'panaderia']::text[]),
      ( 2, array['abarrotes']::text[]),
      ( 3, array['frutas_verduras', 'carnes']::text[]),
      ( 4, array['bebidas', 'abarrotes']::text[]),
      ( 5, array['aseo']::text[]),
      ( 6, array['carnes', 'lacteos', 'abarrotes']::text[]),
      ( 7, array['panaderia']::text[]),
      ( 8, array['frutas_verduras']::text[]),
      ( 9, array['abarrotes', 'aseo', 'bebidas']::text[]),
      (10, array['lacteos']::text[])
  ),
  candidates as (
    select u.id, row_number() over (order by u.id) as rn
    from auth.users u
    where u.raw_user_meta_data ->> 'demo_seed' = 'true'
      and not exists (select 1 from public.user_preferences p where p.user_id = u.id)
  ),
  ins as (
    insert into public.user_preferences (user_id, favorite_categories, updated_at)
    select c.id, d.cats, now()
    from candidates c
    join demo d on d.n = ((c.rn - 1) % 10) + 1
    where c.rn <= missing
    on conflict (user_id) do nothing
    returning 1
  )
  select count(*) into inserted from ins;

  raise notice '[user_preferences] tenía % filas; se insertaron %.', current_count, inserted;
  if current_count + inserted < 10 then
    raise warning '[user_preferences] Solo hay % filas: faltan usuarios demo sin preferencias.',
      current_count + inserted;
  end if;
end;
$$;


-- -------------------------------------------------------------------------------------
-- 2.5 offer_votes — Votos comunitarios (+ ajuste de contadores en offers)
-- -------------------------------------------------------------------------------------
-- Reglas que se respetan:
--   * Votan SOLO los usuarios de demostración (2.3), nunca cuentas reales.
--   * Se prefieren las ofertas sin autor (seed.sql y este script) antes que las de usuarios.
--   * Un voto por (oferta, usuario): se omiten los pares que ya existen.
--   * Sin autovoto: el usuario nunca es el autor (created_by) de la oferta.
--   * Solo ofertas visibles y vigentes (no ocultas, < 7 días).
--   * Los contadores confirmations / reports se incrementan por delta, igual que
--     set_offer_vote, para que coincidan con los votos insertados.
--   * Después se recalcula la visibilidad con public.offer_should_hide (misma regla que la
--     app). Los votos se reparten en diagonal entre usuarios y ofertas y solo 1 de cada 4
--     es «report», por lo que en la práctica ninguna oferta queda oculta.
do $$
declare
  current_count integer;
  missing integer;
  inserted integer;
begin
  select count(*) into current_count from public.offer_votes;

  if current_count >= 10 then
    raise notice '[offer_votes] % filas: no se insertan datos.', current_count;
    return;
  end if;

  missing := 10 - current_count;

  with voters as (
    select u.id, row_number() over (order by u.id) as ur
    from auth.users u
    where u.raw_user_meta_data ->> 'demo_seed' = 'true'
  ),
  visible_offers as (
    select
      o.id,
      o.created_by,
      row_number() over (order by (o.created_by is null) desc, o.created_at desc, o.id) as orank
    from public.offers o
    where o.hidden_at is null
      and o.created_at > now() - interval '7 days'
  ),
  pairs as (
    select
      vo.id as offer_id,
      v.id as user_id,
      row_number() over (order by vo.orank + v.ur, vo.orank) as pr
    from visible_offers vo
    cross join voters v
    where v.id is distinct from vo.created_by                     -- sin autovoto
      and not exists (                                            -- un voto por usuario
        select 1 from public.offer_votes ov
        where ov.offer_id = vo.id and ov.user_id = v.id
      )
  ),
  ins as (
    insert into public.offer_votes (offer_id, user_id, vote, created_at, updated_at)
    select
      p.offer_id,
      p.user_id,
      case when p.pr % 4 = 0 then 'report' else 'confirm' end,
      now() - make_interval(mins => (p.pr * 7)::integer),
      now() - make_interval(mins => (p.pr * 7)::integer)
    from pairs p
    where p.pr <= missing
    order by p.pr
    on conflict (offer_id, user_id) do nothing
    returning offer_id, vote
  ),
  deltas as (
    select
      offer_id,
      count(*) filter (where vote = 'confirm')::integer as c,
      count(*) filter (where vote = 'report')::integer as r
    from ins
    group by offer_id
  ),
  upd as (
    update public.offers o
    set confirmations = o.confirmations + d.c,
        reports       = o.reports + d.r
    from deltas d
    where o.id = d.offer_id
    returning 1
  )
  select (select count(*) from ins) into inserted;

  -- Recalcular la visibilidad con la misma regla que set_offer_vote.
  update public.offers o
  set
    hidden_at = case
      when public.offer_should_hide(o.confirmations, o.reports) then coalesce(o.hidden_at, now())
      when o.hidden_reason = 'community_reports' then null
      else o.hidden_at
    end,
    hidden_reason = case
      when public.offer_should_hide(o.confirmations, o.reports) then 'community_reports'
      when o.hidden_reason = 'community_reports' then null
      else o.hidden_reason
    end
  where o.id in (select ov.offer_id from public.offer_votes ov);

  raise notice '[offer_votes] tenía % filas; se insertaron %.', current_count, inserted;
  if current_count + inserted < 10 then
    raise warning '[offer_votes] Solo hay % filas: faltan ofertas visibles o usuarios para votar.',
      current_count + inserted;
  end if;
end;
$$;

commit;


-- =====================================================================================
-- PARTE 3 — Verificación posterior
-- =====================================================================================

-- 3.1 Conteo final de todas las tablas de `public` (todas deberían tener ≥ 10 filas).
select
  t.table_name as tabla,
  (xpath(
     '/row/filas/text()',
     query_to_xml(format('select count(*) as filas from %I.%I', t.table_schema, t.table_name),
                  false, true, '')
   ))[1]::text::bigint as filas,
  case
    when (xpath(
            '/row/filas/text()',
            query_to_xml(format('select count(*) as filas from %I.%I', t.table_schema, t.table_name),
                         false, true, '')
          ))[1]::text::bigint >= 10
    then 'OK'
    else 'MENOS DE 10'
  end as estado
from information_schema.tables t
where t.table_schema = 'public'
  and t.table_type = 'BASE TABLE'
order by t.table_name;

-- 3.2 Consistencia: los contadores de offers coinciden con offer_votes.
--     Las diferencias solo pueden venir de seed.sql, que carga contadores sin votos;
--     set_offer_vote y este script ajustan siempre por delta.
select
  o.product,
  o.store_name,
  o.confirmations,
  o.reports,
  count(v.*) filter (where v.vote = 'confirm') as votos_confirm,
  count(v.*) filter (where v.vote = 'report')  as votos_report,
  o.hidden_at is not null                      as oculta
from public.offers o
left join public.offer_votes v on v.offer_id = o.id
group by o.id
order by o.created_at desc
limit 25;

-- 3.3 Lo que verá la aplicación: locales con ofertas vigentes (misma RPC que el mapa).
select name, address, round(distance_meters) as distancia_m, active_offers_count, categories
from public.nearby_stores(-36.8201, -73.0444, 40000)
order by distance_meters
limit 20;


-- =====================================================================================
-- LIMPIEZA (opcional) — Borrar los usuarios de demostración y sus datos asociados
-- =====================================================================================
-- Descomente y ejecute solo si desea eliminar los usuarios demo. Por ON DELETE CASCADE se
-- borran sus votos y preferencias. Los contadores de las ofertas NO se descuentan
-- automáticamente; el primer UPDATE los corrige antes del borrado.
--
-- begin;
-- update public.offers o
-- set confirmations = greatest(0, o.confirmations - d.c),
--     reports       = greatest(0, o.reports - d.r)
-- from (
--   select v.offer_id,
--          count(*) filter (where v.vote = 'confirm')::integer as c,
--          count(*) filter (where v.vote = 'report')::integer  as r
--   from public.offer_votes v
--   join auth.users u on u.id = v.user_id
--   where u.raw_user_meta_data ->> 'demo_seed' = 'true'
--   group by v.offer_id
-- ) d
-- where o.id = d.offer_id;
--
-- delete from auth.users where raw_user_meta_data ->> 'demo_seed' = 'true';
-- commit;
