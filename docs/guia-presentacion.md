# MarketMaps — Guía rápida para la presentación

Rutas exactas y números de línea para mostrar el código en VS Code.
Tip: **`Ctrl+G`** salta a un número de línea, y **`Ctrl+P`** abre un archivo por su nombre.
Para ver esta guía con formato, presiona **`Ctrl+Shift+V`**.

> ⚠️ **No abrir:** `app.json` (línea 23 tiene la clave de Google Maps) ni `.env.local` (claves reales de Supabase).
> Si preguntan por las variables de entorno, mostrar [.env.example](<../.env.example>).

---

## 1. FRONTEND (lo que corre en el celular)

### Pantallas principales

Cada archivo de `src/app/` es una ruta (Expo Router) que "apunta" a la pantalla real en `src/features/`.

| Pantalla | Ruta (Expo Router) | Código real |
|---|---|---|
| Mapa | [src/app/(tabs)/index.tsx](<../src/app/(tabs)/index.tsx>) | [MapScreen.tsx:26](<../src/features/map/screens/MapScreen.tsx#L26>) |
| Ofertas | [src/app/(tabs)/offers.tsx](<../src/app/(tabs)/offers.tsx>) | [OffersScreen.tsx:49](<../src/features/offers/screens/OffersScreen.tsx#L49>) |
| Reportar | [src/app/(tabs)/report.tsx](<../src/app/(tabs)/report.tsx>) | [ReportScreen.tsx:59](<../src/features/reports/screens/ReportScreen.tsx#L59>) |
| Perfil | [src/app/(tabs)/profile.tsx](<../src/app/(tabs)/profile.tsx>) | [ProfileScreen.tsx:35](<../src/features/profile/screens/ProfileScreen.tsx#L35>) |
| Ficha de local | [src/app/store/[id].tsx](<../src/app/store/[id].tsx>) | [StoreScreen.tsx:30](<../src/features/stores/screens/StoreScreen.tsx#L30>) |

### Navegación
- [src/app/_layout.tsx:14](<../src/app/_layout.tsx#L14>): raíz de la app. Envuelve todo con los proveedores de datos. En la línea 27, la ficha de local se configura como hoja que sube desde abajo.
- [src/components/app-tabs.tsx:6](<../src/components/app-tabs.tsx#L6>): las 4 pestañas de abajo.

### Componentes visuales principales
- Mapa: [PriceMap.tsx:16](<../src/features/map/components/PriceMap.tsx#L16>), [StorePin.tsx](<../src/features/map/components/StorePin.tsx>) (pin de cada local) y [ClusterPin.tsx](<../src/features/map/components/ClusterPin.tsx>) (agrupa pines cercanos).
- Ofertas: [OfferCard.tsx:26](<../src/features/offers/components/OfferCard.tsx#L26>), [OffersToolbar.tsx](<../src/features/offers/components/OffersToolbar.tsx>) (buscador y orden), [VoteBar.tsx](<../src/features/offers/components/VoteBar.tsx>) (confirmar/reportar) y [TrustBadge.tsx](<../src/features/offers/components/TrustBadge.tsx>) (sello "verificada").
- Categorías: [category-chips.tsx](<../src/components/category-chips.tsx>).

### Lógica local
- **Validación del formulario:** [offerValidation.ts](<../src/features/reports/offerValidation.ts>). Límites en la línea 8 (nombre de 2 a 80 caracteres, precio de $50 a $500.000), `validateProduct` en la [23](<../src/features/reports/offerValidation.ts#L23>) y `validatePrice` en la [39](<../src/features/reports/offerValidation.ts#L39>). Se usan en [ReportScreen.tsx:105](<../src/features/reports/screens/ReportScreen.tsx#L105>).
- **Recomendación "Para ti":** [recommendOffers.ts](<../src/features/offers/recommendOffers.ts>). `scoreOfferForUser` ([línea 57](<../src/features/offers/recommendOffers.ts#L57>)) da un puntaje según 4 señales: categoría favorita, cercanía, frescura y confianza de la comunidad. `sortOffersForUser` ([línea 91](<../src/features/offers/recommendOffers.ts#L91>)) ordena por ese puntaje.
- **Caché offline:** [kv-storage.ts](<../src/lib/kv-storage.ts>) guarda datos en el teléfono con SQLite. Ejemplos de uso: [offersApi.ts:53](<../src/features/offers/offersApi.ts#L53>) y [storesApi.ts:149](<../src/features/stores/storesApi.ts#L149>).

---

## 2. BACKEND (Supabase, en `supabase/migrations/`)

### Tablas

| Tabla | Archivo |
|---|---|
| `offers` | [20261002000000_create_offers.sql:5](<../supabase/migrations/20261002000000_create_offers.sql#L5>) |
| `offer_votes` | [20261004000000_offer_votes.sql:5](<../supabase/migrations/20261004000000_offer_votes.sql#L5>) |
| `stores` | [20261005000000_stores.sql:7](<../supabase/migrations/20261005000000_stores.sql#L7>) |
| `user_preferences` | [20261007000000_user_preferences.sql:8](<../supabase/migrations/20261007000000_user_preferences.sql#L8>) |

### Políticas RLS (quién puede leer o escribir)
- Ofertas, lectura pública: [create_offers.sql:25-27](<../supabase/migrations/20261002000000_create_offers.sql#L25>). No hay política de inserción: **la app no puede escribir directamente**, todo pasa por `submit_offer`.
- Votos, cada usuario ve solo los suyos: [offer_votes.sql:20](<../supabase/migrations/20261004000000_offer_votes.sql#L20>).
- Preferencias, cada usuario lee y edita solo las suyas: [user_preferences.sql:24-34](<../supabase/migrations/20261007000000_user_preferences.sql#L24>).
- Fotos, cada usuario sube solo a su propia carpeta: [submit_offer.sql:104-108](<../supabase/migrations/20261003000000_submit_offer.sql#L104>).

### Funciones RPC clave (versión final)
Cada migración nueva reemplaza la función anterior, así que se muestra la **última versión**:
- `submit_offer` → [20261009000000_submit_offer_store_reuse.sql:19](<../supabase/migrations/20261009000000_submit_offer_store_reuse.sql#L19>). La primera versión, más simple de explicar, está en [20261003000000_submit_offer.sql:14](<../supabase/migrations/20261003000000_submit_offer.sql#L14>).
- `offer_should_hide` → [offer_moderation.sql:49](<../supabase/migrations/20261008000000_offer_moderation.sql#L49>). La explicación con ejemplos empieza en la [42](<../supabase/migrations/20261008000000_offer_moderation.sql#L42>). Regla: se oculta con **3 o más reportes** y **2 o más reportes que confirmaciones**.
- `set_offer_vote` → [offer_moderation.sql:80](<../supabase/migrations/20261008000000_offer_moderation.sql#L80>). Los pasos están explicados desde la [69](<../supabase/migrations/20261008000000_offer_moderation.sql#L69>).
- `nearby_offers` → [offer_moderation.sql:177](<../supabase/migrations/20261008000000_offer_moderation.sql#L177>)
- `nearby_stores` → [offer_moderation.sql:232](<../supabase/migrations/20261008000000_offer_moderation.sql#L232>)

---

## 3. CONEXIÓN FRONTEND ↔ BACKEND / APIs

- **Cliente de Supabase:** [src/lib/supabase.ts:12](<../src/lib/supabase.ts#L12>). Lee la URL y la clave pública desde las variables de entorno.
- **Usuario anónimo:** [src/lib/auth.ts:7](<../src/lib/auth.ts#L7>) (`ensureUserId`). Cada celular entra solo, sin crear cuenta.
- **Variables de entorno:** mostrar [.env.example](<../.env.example>). ❌ **No abrir `.env.local`.**

### Llamadas a las funciones RPC
- `nearby_offers` → [offersApi.ts:31](<../src/features/offers/offersApi.ts#L31>)
- `nearby_stores` → [storesApi.ts:64](<../src/features/stores/storesApi.ts#L64>)
- `submit_offer` → [reportsApi.ts:72](<../src/features/reports/reportsApi.ts#L72>)
- `set_offer_vote` → [votesApi.ts:22](<../src/features/offers/votesApi.ts#L22>)
- `get_my_preferences` / `set_favorite_categories` → [preferencesApi.ts:20 y 38](<../src/features/preferences/preferencesApi.ts#L20>)

### Otras conexiones
- **Subida de fotos:** [reportsApi.ts:111](<../src/features/reports/reportsApi.ts#L111>) (`uploadPhoto`), al bucket `offer-photos`.
- **Google Maps:** [PriceMap.tsx](<../src/features/map/components/PriceMap.tsx>) (mapa) y [directions.ts:22](<../src/lib/directions.ts#L22>) (botón "cómo llegar").
- **Vincular con Google (OAuth):** [googleAuth.ts:26](<../src/features/auth/googleAuth.ts#L26>) (`linkGoogleAccount`). La app vuelve por [auth-callback.tsx](<../src/app/auth-callback.tsx>) y el usuario mantiene el mismo id, así no pierde sus ofertas ni sus votos.

---

## 4. MAPA POR FUNCIONALIDAD

| Si preguntan por… | Abrir |
|---|---|
| **Mapa y locales cercanos** | [MapScreen.tsx:26](<../src/features/map/screens/MapScreen.tsx#L26>), [useStoreClusters.ts](<../src/features/map/hooks/useStoreClusters.ts>), [storesApi.ts:61](<../src/features/stores/storesApi.ts#L61>) y `nearby_stores` en [offer_moderation.sql:232](<../supabase/migrations/20261008000000_offer_moderation.sql#L232>) |
| **Buscar, filtrar y ordenar ("Para ti")** | [OffersScreen.tsx:69-93](<../src/features/offers/screens/OffersScreen.tsx#L69>) (sección "3. Buscar, filtrar y ordenar") y [recommendOffers.ts:57](<../src/features/offers/recommendOffers.ts#L57>) |
| **Publicar una oferta y subir foto** | [ReportScreen.tsx:156](<../src/features/reports/screens/ReportScreen.tsx#L156>) (`onPublish`), [offerValidation.ts](<../src/features/reports/offerValidation.ts>), [reportsApi.ts:59](<../src/features/reports/reportsApi.ts#L59>) y `submit_offer` en [store_reuse.sql:19](<../supabase/migrations/20261009000000_submit_offer_store_reuse.sql#L19>) |
| **Confirmar / reportar y ocultamiento automático** | [VoteBar.tsx](<../src/features/offers/components/VoteBar.tsx>), [OfferVotesProvider.tsx:168](<../src/features/offers/OfferVotesProvider.tsx#L168>), [offerTrust.ts:14](<../src/features/offers/offerTrust.ts#L14>) y [offer_moderation.sql:42-80](<../supabase/migrations/20261008000000_offer_moderation.sql#L42>) |
| **Guardar intereses y vincular Google** | [InterestsCard.tsx](<../src/features/profile/components/InterestsCard.tsx>), [PreferencesProvider.tsx](<../src/features/preferences/PreferencesProvider.tsx>), [ProfileScreen.tsx:44](<../src/features/profile/screens/ProfileScreen.tsx#L44>) (`onLinkGoogle`) y [googleAuth.ts:26](<../src/features/auth/googleAuth.ts#L26>) |

---

## Las 5 pestañas para dejar abiertas

1. [OffersScreen.tsx](<../src/features/offers/screens/OffersScreen.tsx#L69>): **línea 69**, sección "3. Buscar, filtrar y ordenar".
2. [recommendOffers.ts](<../src/features/offers/recommendOffers.ts#L15>): **línea 15** (pesos) y **57** (cálculo del puntaje).
3. [reportsApi.ts](<../src/features/reports/reportsApi.ts#L50>): **línea 50**, sección "3. Publicar la oferta" (pasos 1, 2 y 3).
4. [offer_moderation.sql](<../supabase/migrations/20261008000000_offer_moderation.sql#L42>): **línea 42**, "2. Regla de ocultamiento" (con ejemplos).
5. [supabase.ts](<../src/lib/supabase.ts#L12>): **línea 12**, la conexión.

Para ver todos los archivos del proyecto, abrir [rutas-proyecto.md](<rutas-proyecto.md>).
