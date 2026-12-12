# Matriz de Casos de Prueba — MarketApp

> **Proyecto:** MarketApp, prototipo de aplicación móvil colaborativa para geolocalizar y comparar ofertas de supermercados y almacenes de barrio del Gran Concepción.
> **Equipo:** Pablo Pillado, Cristian Gallegos, Nicolás Andrades.
> **Versión del documento:** 1.0, 12-12-2026.

## Índice

1. [Objetivo y alcance](#1-objetivo-y-alcance)
2. [Tipos de prueba y cómo se ejecutan](#2-tipos-de-prueba-y-cómo-se-ejecutan)
3. [Pruebas unitarias automatizadas](#3-pruebas-unitarias-automatizadas)
4. [Pruebas de integración: validaciones del servidor](#4-pruebas-de-integración-validaciones-del-servidor)
5. [Pruebas de seguridad y autorización](#5-pruebas-de-seguridad-y-autorización)
6. [Pruebas de conexión, permisos y persistencia](#6-pruebas-de-conexión-permisos-y-persistencia)
7. [Resumen de cobertura](#7-resumen-de-cobertura)

---

## 1. Objetivo y alcance

Este documento registra las pruebas que demuestran que MarketApp:

- valida las **entradas incorrectas** tanto en la app como en el servidor;
- rechaza las **operaciones no autorizadas**, como escribir directo en la base de datos, leer datos de otro usuario o votar la oferta propia;
- maneja **errores de conexión, datos inexistentes y permisos denegados** sin cerrarse;
- **persiste los datos en la base de datos remota**: siguen ahí después de cerrar y volver a abrir la app.

Los casos se derivan del *Catálogo consolidado de excepciones* del documento [03 — Flujo de recorrido y rutas alternativas](03_flujo_de_recorrido_y_rutas_alternativas.md#6-catálogo-consolidado-de-excepciones). Los requerimientos (RF-xx) corresponden a la [04 — Especificación de requerimientos funcionales](04_especificacion_requerimientos_funcionales.md).

## 2. Tipos de prueba y cómo se ejecutan

| Tipo | Qué verifica | Cómo se ejecuta |
|---|---|---|
| **Unitaria automatizada** | Las reglas puras del cliente: validación del formulario y reglas de confianza | `npm test` (Jest con el preset `jest-expo`) |
| **Integración** | La app contra Supabase real: funciones RPC, RLS y Storage | Manual en el APK, o llamando a la API con `curl` |
| **Seguridad** | Que las operaciones no autorizadas se rechacen | Llamadas directas a la API REST de Supabase con la clave pública |
| **Funcional de dispositivo** | Permisos, falta de conexión y persistencia | Manual en un celular Android con el APK |

**Convenciones de la columna «Resultado»:**

- ✅ **Pasa:** se ejecutó y el resultado coincide con el esperado (se indica la fecha).
- ☐ **Pendiente:** el caso está definido pero falta registrar su ejecución. Al ejecutarlo, cambiar por ✅ o ❌, anotar la fecha y guardar la captura en la columna *Evidencia*.

**Variables usadas en los comandos `curl`** (no son secretos de administración: la clave publicable va incluida en la app):

```bash
SUPABASE_URL="https://<proyecto>.supabase.co"   # EXPO_PUBLIC_SUPABASE_URL
ANON_KEY="<clave publicable>"                    # EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY
```

> ⚠️ Nunca usar la clave `service_role` o `secret` para estas pruebas: esa clave se salta RLS y no prueba nada.

---

## 3. Pruebas unitarias automatizadas

**Archivos:**

- [src/features/reports/\_\_tests\_\_/offerValidation.test.ts](../../src/features/reports/__tests__/offerValidation.test.ts) prueba [offerValidation.ts](../../src/features/reports/offerValidation.ts).
- [src/features/offers/\_\_tests\_\_/offerTrust.test.ts](../../src/features/offers/__tests__/offerTrust.test.ts) prueba [offerTrust.ts](../../src/features/offers/offerTrust.ts).

**Última ejecución:** 12-12-2026: **2 suites, 31 pruebas, 31 pasan, 0 fallan.**

```text
PASS src/features/offers/__tests__/offerTrust.test.ts
PASS src/features/reports/__tests__/offerValidation.test.ts

Test Suites: 2 passed, 2 total
Tests:       31 passed, 31 total
```

| ID | Caso | Entrada | Resultado esperado | RF | Resultado |
|---|---|---|---|---|---|
| CP-01 | Producto vacío | `""`, `"     "` | «Escribe el nombre del producto.» | RF-10 | ✅ Pasa (12-12-2026) |
| CP-02 | Producto muy corto | `"a"` | «El nombre debe tener entre 2 y 80 caracteres.» | RF-10 | ✅ Pasa (12-12-2026) |
| CP-03 | Producto muy largo | 83 caracteres | «El nombre debe tener entre 2 y 80 caracteres.» | RF-10 | ✅ Pasa (12-12-2026) |
| CP-04 | Producto sin letras | `"12345"`, `"$$$ !!!"`, `"1 L"` | «El nombre debe incluir al menos 2 letras…» | RF-13 | ✅ Pasa (12-12-2026) |
| CP-05 | Spam de letras repetidas | `"Lecheeee"`, `"AAAA"` | «El nombre tiene demasiadas letras repetidas seguidas.» | RF-13 | ✅ Pasa (12-12-2026) |
| CP-06 | Precio vacío o inválido | `0`, `-100`, `NaN`, `Infinity` | «Escribe el precio.» | RF-10 | ✅ Pasa (12-12-2026) |
| CP-07 | Precio bajo el mínimo | `49` | «El precio debe estar entre $50 y $500.000.» | RF-10 | ✅ Pasa (12-12-2026) |
| CP-08 | Precio sobre el máximo | `500001` | «El precio debe estar entre $50 y $500.000.» | RF-10 | ✅ Pasa (12-12-2026) |
| CP-08b | Casos válidos y bordes | `"Té"`, `"Pack 10000 servilletas"`, 80 caracteres exactos, `$50`, `$500.000` | Se aceptan (sin error) | RF-10 | ✅ Pasa (12-12-2026) |
| CP-20 | Auto-ocultamiento | 0 confirmaciones, 3 reportes | Oferta oculta | RF-16 | ✅ Pasa (12-12-2026) |
| CP-21 | Resistencia a trolls | 2 confirmaciones, 3 reportes | Oferta sigue visible | RF-16 | ✅ Pasa (12-12-2026) |
| CP-21b | Sellos de confianza | Tabla de combinaciones de votos | «Verificada» con ≥ 2 confirmaciones y más confirmaciones que reportes; «En revisión» si hay más reportes, sin llegar a ocultarse | RF-15 | ✅ Pasa (12-12-2026) |

> Las reglas del cliente son **copias** de las del servidor (`submit_offer` y `offer_should_hide`). Sirven para dar retroalimentación inmediata. El servidor vuelve a validar todo (sección 4).

---

## 4. Pruebas de integración: validaciones del servidor

Se ejecutan contra la base de datos real en Supabase. La función `submit_offer` responde con un código `hint` y un mensaje en español, que la app muestra al usuario.

| ID | Caso | Pasos | Resultado esperado (`hint`) | RF | Resultado | Evidencia |
|---|---|---|---|---|---|---|
| CP-09 | El servidor valida aunque se salte la app | Llamar a `submit_offer` por la API con `p_product = "aaaa"` | Rechazo `invalid_product_name`; no se guarda nada | RF-13 | ☐ Pendiente | |
| CP-10 | Precio atípico | Publicar un producto con al menos 3 reportes en la zona a más de 3 veces su mediana (ej.: leche a $15.000) | «Ese precio se aleja mucho de lo que reportan tus vecinos…» (`price_outlier`) | RF-13 | ☐ Pendiente | |
| CP-11 | Oferta duplicada | Publicar dos veces el mismo producto, precio y local en menos de 15 min | «Esta oferta ya fue publicada hace poco…» (`duplicate_offer`) | RF-13 | ☐ Pendiente | |
| CP-12 | Límite de publicaciones | Publicar 6 ofertas en menos de 10 min | La 6.ª se rechaza: «Estás publicando muy rápido…» (`rate_limited`) | RF-13 | ☐ Pendiente | |
| CP-13 | Fuera de cobertura | Crear un local nuevo con coordenadas de Santiago (-33.45, -70.66) | «Por ahora MarketApp solo funciona en el Gran Concepción.» (`out_of_area`) | RF-13 | ☐ Pendiente | |
| CP-14 | Local inexistente | Llamar a `submit_offer` con un `p_store_id` UUID que no existe | «Ese local ya no existe…» (`store_not_found`) | RF-11 | ☐ Pendiente | |
| CP-15 | Categoría inválida | Llamar a `submit_offer` con `p_category = "armas"` | «La categoría no es válida.» (`invalid_category`) | RF-10 | ☐ Pendiente | |
| CP-16 | Reutilización de local | Crear un local con el mismo nombre que uno existente a menos de 150 m | No se duplica: la oferta queda en el local existente | RF-11 | ☐ Pendiente | |

---

## 5. Pruebas de seguridad y autorización

Referencia: OWASP API Security Top 10, en particular la autorización a nivel de objeto (API1), la autenticación (API2), el consumo de recursos (API4) y la autorización a nivel de función (API5).

| ID | Caso | Pasos | Resultado esperado | Control que lo impide | Resultado | Evidencia |
|---|---|---|---|---|---|---|
| CP-17 | Escritura directa en la tabla | `curl` de inserción directa en `offers` (abajo) | Error `42501` (*permission denied* o *violates row-level security policy*). No se guarda nada | RLS sin política de `INSERT` | ☐ Pendiente | |
| CP-18 | Modificar o borrar ofertas ajenas | `PATCH` o `DELETE` sobre `offers` con la clave pública | 0 filas afectadas | RLS sin políticas de `UPDATE` ni `DELETE` | ☐ Pendiente | |
| CP-19 | Leer datos privados de otro usuario | `GET /rest/v1/offer_votes` y `/rest/v1/user_preferences` | Solo devuelve las filas del usuario autenticado (o ninguna sin sesión) | RLS `auth.uid() = user_id` | ☐ Pendiente | |
| CP-22 | Publicar sin sesión | Llamar a `submit_offer` solo con la clave pública, sin token de usuario | Error *permission denied for function* | `revoke execute … from anon` | ☐ Pendiente | |
| CP-23 | Votar la oferta propia | En la app, confirmar o reportar una oferta que uno mismo publicó | «No puedes votar tu propia oferta.» (`cannot_vote_own_offer`) | Validación en `set_offer_vote` | ☐ Pendiente | |
| CP-24 | Votar una oferta inexistente | Llamar a `set_offer_vote` con un UUID que no existe | «Esta oferta ya no existe.» (`not_found`) | Validación en `set_offer_vote` | ☐ Pendiente | |
| CP-25 | Foto en la carpeta de otro usuario | Subir a `offer-photos/<otro-uuid>/x.jpg` | Rechazo de Storage; `submit_offer` responde `invalid_photo` | Política de Storage por carpeta | ☐ Pendiente | |
| CP-26 | Comunicación cifrada | Revisar la URL de Supabase | Todas las llamadas usan `https://` (TLS) | Supabase solo acepta HTTPS | ☐ Pendiente | |
| CP-27 | Secretos fuera del repositorio | `git grep` de claves en el repositorio | Sin `service_role`, sin claves de Supabase ni de Google Maps en el código | `.env.local` en `.gitignore`; `app.config.ts` lee variables de entorno | ☐ Pendiente | |

**Comandos de referencia:**

```bash
# CP-17: inserción directa (debe fallar con código 42501)
curl -i -X POST "$SUPABASE_URL/rest/v1/offers" \
  -H "apikey: $ANON_KEY" -H "Authorization: Bearer $ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{"product":"Hackeo","price":1,"store_name":"X","location":"POINT(-73.05 -36.82)"}'

# CP-19: lectura de votos ajenos sin sesión (debe devolver [])
curl -s "$SUPABASE_URL/rest/v1/offer_votes?select=*" \
  -H "apikey: $ANON_KEY" -H "Authorization: Bearer $ANON_KEY"

# CP-22: publicar sin sesión de usuario (debe fallar: permission denied)
curl -i -X POST "$SUPABASE_URL/rest/v1/rpc/submit_offer" \
  -H "apikey: $ANON_KEY" -H "Authorization: Bearer $ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{"p_product":"Leche","p_price":1000,"p_photo_url":null,"p_category":"lacteos","p_store_id":null,"p_store_name":"Test","p_store_address":null,"p_lat":-36.82,"p_lng":-73.05}'

# CP-27: buscar secretos en el repositorio (no debe mostrar claves)
git grep -nE "service_role.*=|eyJ[a-zA-Z0-9]{20,}|AIza[0-9A-Za-z_-]{30,}"
```

---

## 6. Pruebas de conexión, permisos y persistencia

Se ejecutan en un celular Android con el APK instalado.

| ID | Caso | Pasos | Resultado esperado | RF | Resultado | Evidencia |
|---|---|---|---|---|---|---|
| CP-28 | **Persistencia real** | Publicar una oferta → cerrar la app por completo → volver a abrirla (o abrirla en otro celular) | La oferta sigue en el mapa y en el listado; también se ve en la tabla `offers` del panel de Supabase | RF-10 | ☐ Pendiente | |
| CP-29 | Publicar sin conexión | Activar el modo avión → completar el formulario → Publicar | «No pudimos publicar la oferta. Revisa tu conexión.» La app no se cierra | RF-10 | ☐ Pendiente | |
| CP-30 | Abrir sin conexión | Con datos ya cargados, activar el modo avión y abrir la app | Se muestran las ofertas guardadas en caché | RF-19 | ☐ Pendiente | |
| CP-31 | Permiso de ubicación denegado | Rechazar el permiso de ubicación | Aparece un aviso para activarlo; el mapa sigue usable | RF-18 | ☐ Pendiente | |
| CP-32 | Permiso de cámara denegado | Rechazar el permiso al adjuntar una foto | Mensaje explicativo; se puede publicar sin foto | RF-12 | ☐ Pendiente | |
| CP-33 | Validación en el formulario | Escribir `"aaaa"` y precio `10` en Reportar | Mensajes en rojo bajo cada campo; no se envía nada al servidor | RF-10 | ☐ Pendiente | |
| CP-34 | Ocultamiento en vivo | Con 3 usuarios distintos, reportar la misma oferta | La oferta desaparece del mapa y del listado | RF-16 | ☐ Pendiente | |

---

## 7. Resumen de cobertura

| Escenario exigido por la rúbrica (criterio 8) | Casos |
|---|---|
| Entradas incorrectas | CP-01 a CP-09, CP-13, CP-15, CP-33 |
| Errores de conexión | CP-29, CP-30 |
| Datos inexistentes | CP-14, CP-24 |
| Operaciones no autorizadas | CP-17 a CP-19, CP-22, CP-23, CP-25 |
| Abuso y spam | CP-05, CP-10 a CP-12, CP-20, CP-21, CP-34 |
| Persistencia remota | CP-28 |
| Errores tratados sin cerrar la app | CP-29, CP-31, CP-32 |

**Estado al 12-12-2026:** 12 casos automatizados pasan (31 pruebas de Jest). 23 casos de integración, seguridad y dispositivo están definidos y pendientes de registrar.
