# Manual del Programador — MarketMaps

**Versión:** 1.0.0
**Repositorio:** `MarketAppV3`
**Paquete Android:** `com.ppillado19.MarketAppV3`
**Esquema de *deep link*:** `marketappv3://`

---

## Índice

1. [Propósito del documento](#1-propósito-del-documento)
2. [Arquitectura general](#2-arquitectura-general)
3. [Stack tecnológico y dependencias](#3-stack-tecnológico-y-dependencias)
4. [Estructura de carpetas y módulos](#4-estructura-de-carpetas-y-módulos)
5. [Navegación y rutas](#5-navegación-y-rutas)
6. [Gestión de estado, caché y modo sin conexión](#6-gestión-de-estado-caché-y-modo-sin-conexión)
7. [Modelo de datos (Supabase/PostgreSQL)](#7-modelo-de-datos-supabasepostgresql)
8. [Seguridad: Row Level Security y permisos](#8-seguridad-row-level-security-y-permisos)
9. [Funciones RPC](#9-funciones-rpc)
10. [Autenticación](#10-autenticación)
11. [Variables de entorno y configuración](#11-variables-de-entorno-y-configuración)
12. [Instalación y ejecución local](#12-instalación-y-ejecución-local)
13. [Configuración del backend Supabase](#13-configuración-del-backend-supabase)
14. [Generación del APK con EAS Build](#14-generación-del-apk-con-eas-build)
15. [Convenciones y calidad de código](#15-convenciones-y-calidad-de-código)
16. [Limitaciones conocidas y trabajo futuro](#16-limitaciones-conocidas-y-trabajo-futuro)

---

## 1. Propósito del documento

Este manual describe la arquitectura técnica, el modelo de datos y los procedimientos de instalación, ejecución y distribución de MarketMaps. Está dirigido a desarrolladores que deban mantener, extender o desplegar el sistema. Toda la información proviene del código fuente del repositorio (`src/`, `supabase/migrations/`, `app.json`, `eas.json` y `package.json`).

## 2. Arquitectura general

MarketMaps sigue una arquitectura **cliente–servidor *serverless***. La aplicación móvil se comunica directamente con Supabase mediante su SDK, y **toda la lógica de escritura y validación reside en funciones PostgreSQL (RPC)** protegidas por *Row Level Security* (RLS). No existe un servidor de aplicación intermedio.

```mermaid
flowchart LR
    subgraph Dispositivo["Dispositivo Android"]
        UI["UI React Native<br/>(Expo Router)"]
        Providers["Providers de estado<br/>(Context API)"]
        Cache[("Caché local<br/>expo-sqlite/kv-store")]
        UI --> Providers
        Providers <--> Cache
    end

    subgraph Supabase["Supabase (BaaS)"]
        Auth["Auth<br/>(anónimo + Google OAuth/PKCE)"]
        API["PostgREST<br/>(RPC)"]
        DB[("PostgreSQL + PostGIS + pg_trgm<br/>RLS habilitado")]
        Storage["Storage<br/>bucket offer-photos"]
        API --> DB
    end

    Providers -- "supabase-js<br/>(rpc / select)" --> API
    Providers -- "signInAnonymously / linkIdentity" --> Auth
    Providers -- "upload foto" --> Storage
    UI -- "Google Maps SDK" --> GMaps["Google Maps"]
    UI -- "Linking (https)" --> Nav["Google Maps / Waze"]

    EAS["EAS Build<br/>(nube Expo)"] -. "genera APK" .-> Dispositivo
```

### 2.1 Capas

| Capa | Responsabilidad | Ubicación |
|---|---|---|
| **Presentación** | Pantallas y componentes visuales | `src/app/`, `src/features/*/screens`, `src/features/*/components`, `src/components/` |
| **Estado de la aplicación** | Providers React que comparten datos entre pantallas y aplican actualizaciones optimistas | `src/features/*/*Provider.tsx` |
| **Acceso a datos** | Llamadas a Supabase (RPC, Storage) y lectura/escritura del caché local | `src/features/*/*Api.ts` |
| **Dominio (cliente)** | Reglas puras: validación, confianza, ranking «Para ti» | `offerValidation.ts`, `offerTrust.ts`, `recommendOffers.ts` |
| **Infraestructura** | Cliente Supabase, almacenamiento clave-valor, geografía y formato | `src/lib/` |
| **Persistencia y reglas de negocio** | Tablas, RLS, validaciones antitroll, moderación | `supabase/migrations/` |

### 2.2 Principios de diseño

1. **El servidor es la fuente de verdad.** Las validaciones del cliente (`offerValidation.ts`, `offerTrust.ts`) son copias de las reglas SQL. Sirven para dar retroalimentación inmediata, pero el servidor vuelve a validar todo.
2. **Sin escrituras directas a tablas.** `offers` y `stores` no tienen políticas de `INSERT` o `UPDATE` para el cliente: solo se escriben mediante funciones `SECURITY DEFINER`.
3. ***Offline-first.*** Las ofertas, los locales, los votos y las preferencias se guardan en caché local y se muestran al instante. La red solo se consulta cuando el caché tiene más de 5 minutos.
4. **Modo *mock*.** Si no hay variables de entorno de Supabase, `supabase` es `null` y la aplicación funciona con datos locales de demostración (`mockOffers.ts`).

## 3. Stack tecnológico y dependencias

### 3.1 Tecnologías principales

| Tecnología | Versión | Uso |
|---|---|---|
| Expo SDK | `~57.0.26` | Plataforma de desarrollo y *build* |
| React Native | `0.86.3` | Framework de UI nativa |
| React | `19.2.3` | Librería de UI (con **React Compiler** habilitado) |
| TypeScript | `~6.0.3` | Tipado estático (modo `strict`) |
| Expo Router | `~57.0.24` | Navegación basada en archivos (rutas tipadas habilitadas) |
| Supabase JS | `^2.117.2` | Cliente de base de datos, autenticación y almacenamiento |
| PostgreSQL + PostGIS + pg_trgm | — (Supabase) | Base de datos geoespacial y similitud de texto |
| EAS Build | CLI `>= 24.8.0` | Compilación en la nube del APK |

### 3.2 Dependencias relevantes

| Paquete | Propósito en MarketMaps |
|---|---|
| `react-native-maps` (`1.27.2`) | Mapa con Google Maps en Android |
| `supercluster` (`^9.1.0`) | Agrupación (*clustering*) de marcadores de locales |
| `expo-location` | Permiso y obtención de la posición GPS; geocodificación inversa |
| `expo-image-picker` | Cámara y galería para la foto de la etiqueta |
| `expo-image` | Visualización eficiente de imágenes |
| `expo-sqlite` (`kv-store`) | Almacenamiento persistente clave-valor (sesión y caché) |
| `expo-web-browser`, `expo-linking` | Flujo OAuth de Google (PKCE) y *deep links* |
| `expo-symbols` | Íconos (SF Symbols en iOS, Material en Android) |
| `expo-router` (`unstable-native-tabs`) | Barra de pestañas nativa |
| `react-native-reanimated`, `react-native-worklets` | Animaciones |
| `expo-dev-client` | *Development builds* |
| `expo-constants` | Lectura de la versión de la aplicación |

## 4. Estructura de carpetas y módulos

```text
MarketAppV3/
├── app.json                 # Configuración Expo (nombre, permisos, plugins, Google Maps)
├── eas.json                 # Perfiles de EAS Build (development, preview, production)
├── package.json             # Dependencias y scripts
├── tsconfig.json            # TypeScript estricto, alias @/* → src/*
├── .env.example             # Plantilla de variables de entorno
├── assets/                  # Íconos, splash e imágenes
├── supabase/
│   ├── migrations/          # Esquema SQL versionado (ver sección 7)
│   └── seed.sql             # Datos de demostración (8 ofertas y sus locales)
└── src/
    ├── app/                 # RUTAS (Expo Router): cada archivo es una pantalla
    ├── components/          # Componentes de UI reutilizables y genéricos
    ├── constants/           # Categorías y tema visual
    ├── features/            # Módulos por funcionalidad (feature-first)
    ├── hooks/               # Hooks globales (tema, esquema de color)
    ├── lib/                 # Infraestructura (Supabase, almacenamiento, utilidades)
    └── types/               # Tipos de dominio compartidos
```

### 4.1 `src/app/` — Rutas

| Archivo | Ruta | Descripción |
|---|---|---|
| `_layout.tsx` | — | Layout raíz: `ThemeProvider`, árbol de Providers y `Stack` |
| `(tabs)/_layout.tsx` | — | Monta la barra de pestañas (`AppTabs`) |
| `(tabs)/index.tsx` | `/` | Pestaña **Mapa** → `MapScreen` |
| `(tabs)/offers.tsx` | `/offers` | Pestaña **Ofertas** → `OffersScreen` |
| `(tabs)/report.tsx` | `/report` | Pestaña **Reportar** → `ReportScreen` (acepta `storeId`, `storeName`) |
| `(tabs)/profile.tsx` | `/profile` | Pestaña **Perfil** → `ProfileScreen` |
| `store/[id].tsx` | `/store/:id` | **Ficha de local** (`formSheet` nativo; acepta `category`) |
| `auth-callback.tsx` | `/auth-callback` | Destino del *deep link* OAuth; redirige a `/profile` |

### 4.2 `src/features/` — Módulos funcionales

| Módulo | Archivos principales | Responsabilidad |
|---|---|---|
| `auth/` | `googleAuth.ts`, `useAuthUser.ts` | Vinculación con Google (`linkIdentity` + PKCE) y estado del usuario actual |
| `location/` | `LocationProvider.tsx` | Permiso de ubicación, posición GPS en vivo, apertura de Ajustes |
| `map/` | `screens/MapScreen.tsx`, `components/PriceMap(.web).tsx`, `StorePin.tsx`, `ClusterPin.tsx`, `LocationPermissionBanner.tsx`, `hooks/useStoreClusters.ts`, `constants.ts` | Mapa, marcadores por local, *clustering*, filtro por categoría |
| `offers/` | `OffersProvider.tsx`, `OfferVotesProvider.tsx`, `offersApi.ts`, `votesApi.ts`, `offerTrust.ts`, `recommendOffers.ts`, `mockOffers.ts`, `hooks/useOffers.ts`, `screens/OffersScreen.tsx`, `components/OfferCard.tsx`, `OffersToolbar.tsx`, `TrustBadge.tsx`, `VoteBar.tsx` | Feed de ofertas, búsqueda, orden, votos optimistas, sellos de confianza y ranking «Para ti» |
| `preferences/` | `PreferencesProvider.tsx`, `preferencesApi.ts` | Categorías favoritas del usuario |
| `profile/` | `screens/ProfileScreen.tsx`, `components/AccountCard.tsx`, `GoogleLinkButton.tsx`, `InterestsCard.tsx`, `hooks/useMyOfferCount.ts` | Perfil, estadísticas, intereses y vinculación |
| `reports/` | `screens/ReportScreen.tsx`, `reportsApi.ts`, `offerValidation.ts`, `components/FormField.tsx`, `NearbyStorePicker.tsx`, `hooks/useCurrentLocation.ts`, `usePhotoPicker.ts` | Formulario de publicación, validación, subida de foto, selección o creación de local |
| `stores/` | `StoresProvider.tsx`, `storesApi.ts`, `screens/StoreScreen.tsx`, `components/StoreOfferCard.tsx`, `hooks/useNearbyStoreSearch.ts`, `useStoreOffers.ts` | Locales (marcadores), ficha de local y búsqueda de locales cercanos (200 m) |

### 4.3 Otras carpetas

| Carpeta / archivo | Contenido |
|---|---|
| `src/components/` | `app-tabs.tsx` (pestañas nativas) y su versión `.web.tsx`, `category-chips.tsx` (selección simple y múltiple), `category-pill.tsx`, `themed-text.tsx`, `themed-view.tsx`, `animated-icon.tsx` (overlay de splash), `external-link.tsx` |
| `src/constants/categories.ts` | Las 8 categorías (`abarrotes`, `lacteos`, `panaderia`, `bebidas`, `frutas_verduras`, `carnes`, `aseo`, `otros`), sus etiquetas y emojis |
| `src/constants/theme.ts` | Colores claro/oscuro, espaciados y constantes de layout |
| `src/lib/supabase.ts` | Creación del cliente Supabase (o `null` en modo *mock*) |
| `src/lib/auth.ts` | `ensureUserId()`: devuelve la sesión actual o inicia sesión anónima |
| `src/lib/kv-storage.ts` (`.web.ts`) | Adaptador clave-valor sobre `expo-sqlite/kv-store` |
| `src/lib/geo.ts` | `distanceInMeters` (distancia geodésica) |
| `src/lib/format.ts` | `formatPrice`, `formatDistance`, `formatTimeAgo` |
| `src/lib/text.ts` | `normalizeText` (búsqueda sin tildes ni mayúsculas) |
| `src/lib/directions.ts` | `openDirections`: diálogo Google Maps / Waze con URLs universales |
| `src/types/` | `geo.ts` (`Coords`), `offer.ts` (`Offer`), `store.ts` (`Store`, `NearbyStore`) |

> **Archivos `.web.tsx`:** algunas piezas tienen una variante web (`PriceMap.web.tsx`, `app-tabs.web.tsx`, `kv-storage.web.ts`, etc.). El objetivo de la entrega es Android; la web solo se usa como apoyo durante el desarrollo.

## 5. Navegación y rutas

- La navegación usa **Expo Router**. El layout raíz define un `Stack` sin encabezado que contiene el grupo `(tabs)` y la ruta modal `store/[id]`.
- `store/[id]` se presenta como **`formSheet`** nativo, con *detents* `[0.6, 1]`: se abre a media altura y puede arrastrarse a pantalla completa.
- La pestaña **Reportar** recibe parámetros desde la Ficha de local:

  ```ts
  router.navigate({ pathname: '/report', params: { storeId: store.id, storeName: store.name } });
  ```

- El mapa abre la ficha propagando el filtro de categoría activo:

  ```ts
  router.push({ pathname: '/store/[id]', params: { id: store.id, category } });
  ```

- `experiments.typedRoutes: true` en `app.json` genera tipos para las rutas, de modo que una ruta inexistente produce un error de compilación.

## 6. Gestión de estado, caché y modo sin conexión

### 6.1 Árbol de Providers

```text
ThemeProvider
└── LocationProvider          (permiso + coords del usuario)
    └── OffersProvider        (ofertas cercanas, caché 'offers-cache-v2')
        └── StoresProvider    (locales/marcadores, caché 'stores-cache-v1')
            └── OfferVotesProvider   (votos propios, caché 'my-votes-v1')
                └── PreferencesProvider  (favoritos, caché 'favorite-categories-v1')
                    └── Stack (rutas)
```

### 6.2 Estrategia *offline-first*

| Provider | RPC | Clave de caché | TTL | Mensaje sin conexión |
|---|---|---|---|---|
| `OffersProvider` | `nearby_offers` | `offers-cache-v2` | 5 min | «Sin conexión. Mostrando las últimas ofertas guardadas.» |
| `StoresProvider` | `nearby_stores` | `stores-cache-v1` | 5 min | «Sin conexión. Mostrando los últimos locales guardados.» |
| `OfferVotesProvider` | `offer_votes` (select) / `set_offer_vote` | `my-votes-v1` | — (se sincroniza al montar) | Revierte el voto y muestra una alerta |
| `PreferencesProvider` | `get_my_preferences` / `set_favorite_categories` | `favorite-categories-v1` | — | Muestra el error en la tarjeta de intereses |

1. Al iniciar, cada Provider lee su caché de forma **síncrona** (`kvStorage.getItemSync`) y renderiza de inmediato.
2. Si el caché no existe o tiene más de 5 minutos, consulta Supabase y reescribe el caché.
3. Si la red falla, se mantienen los datos del caché y se muestra el mensaje de error.

### 6.3 Votos optimistas

`OfferVotesProvider.toggleVote` aplica el voto localmente **antes** de llamar a `set_offer_vote`:

- Tocar el mismo voto lo retira (`p_vote = null`); tocar el otro lo reemplaza.
- Si el servidor responde con éxito, los contadores se sustituyen por los oficiales (`confirmed: true`).
- Si el servidor rechaza el voto (por ejemplo, `cannot_vote_own_offer` o un error de red), se restauran el voto y los contadores anteriores.
- Si los contadores devueltos cumplen `shouldHideOffer`, la oferta desaparece de inmediato de las listas (`useIsOfferHidden`) y se refrescan ofertas y locales.

### 6.4 Ranking «Para ti» (`recommendOffers.ts`)

Es una función pura que se calcula en el cliente sobre las ofertas en caché:

```text
score = afinidad + 0.25·proximidad + 0.15·frescura + 0.10·confianza

afinidad   = 0.45 + 0.05·(1 − índice/nFavoritos)   si la categoría es favorita; 0 en otro caso
proximidad = 1 / (1 + distancia/2000 m)             (0.5 si no hay ubicación)
frescura   = clamp(1 − edad/7 días, 0, 1)
confianza  = (confirmaciones − reportes) / (confirmaciones + reportes + 2)
```

Los empates se resuelven por la oferta más reciente.

## 7. Modelo de datos (Supabase/PostgreSQL)

### 7.1 Migraciones

Las migraciones están en `supabase/migrations/` y deben aplicarse **en orden cronológico**:

| # | Archivo | Cambios |
|---|---|---|
| 1 | `20261002000000_create_offers.sql` | Extensión **PostGIS**; tabla `offers`; índices GiST y por fecha; RLS de lectura; RPC `nearby_offers` |
| 2 | `20261003000000_submit_offer.sql` | Extensión **pg_trgm**; columna `offers.created_by`; RPC `submit_offer` (v1); bucket `offer-photos` y su política de subida |
| 3 | `20261004000000_offer_votes.sql` | Tabla `offer_votes`; RLS de lectura propia; RPC `set_offer_vote` |
| 4 | `20261005000000_stores.sql` | Tabla `stores`; `offers.store_id` (NOT NULL tras el *backfill*); RPC `nearby_stores`, `get_store_offers`, `find_nearby_stores`; `submit_offer` con `p_store_id` y `p_store_address` |
| 5 | `20261006000000_offer_categories.sql` | `offers.category` con *check* y *backfill* por palabras clave; RPC de lectura con categoría; `submit_offer` con `p_category` |
| 6 | `20261007000000_user_preferences.sql` | Tabla `user_preferences` con RLS completa; RPC `get_my_preferences`, `set_favorite_categories` |
| 7 | `20261008000000_offer_moderation.sql` | `offers.hidden_at` / `hidden_reason`; función `offer_should_hide`; auto-ocultamiento en `set_offer_vote`; bloqueo de autovoto; validaciones antitroll, *rate limit* y duplicados en `submit_offer` |
| 8 | `20261009000000_submit_offer_store_reuse.sql` | `submit_offer`: reutilización de locales por nombre dentro de 150 m, detección de duplicados en todos los caminos y *lock* por usuario |

### 7.2 Diagrama entidad–relación

```mermaid
erDiagram
    AUTH_USERS ||--o{ STORES : "created_by (SET NULL)"
    AUTH_USERS ||--o{ OFFERS : "created_by (SET NULL)"
    AUTH_USERS ||--o{ OFFER_VOTES : "user_id (CASCADE)"
    AUTH_USERS ||--o| USER_PREFERENCES : "user_id (CASCADE)"
    STORES ||--o{ OFFERS : "store_id (CASCADE)"
    OFFERS ||--o{ OFFER_VOTES : "offer_id (CASCADE)"

    STORES {
        uuid id PK
        text name "1-80, trimmed"
        text address "nullable, 1-160"
        geography location "point 4326"
        uuid created_by FK
        timestamptz created_at
    }
    OFFERS {
        uuid id PK
        text product "1-80"
        integer price "CLP, >0 y <10.000.000"
        text store_name "copia de stores.name"
        geography location "copia de stores.location"
        text photo_url "nullable"
        integer confirmations ">=0"
        integer reports ">=0"
        timestamptz created_at
        uuid created_by FK
        uuid store_id FK "NOT NULL"
        text category "check 8 slugs"
        timestamptz hidden_at "nullable"
        text hidden_reason "null | community_reports"
    }
    OFFER_VOTES {
        uuid offer_id PK,FK
        uuid user_id PK,FK
        text vote "confirm | report"
        timestamptz created_at
        timestamptz updated_at
    }
    USER_PREFERENCES {
        uuid user_id PK,FK
        text_array favorite_categories "subconjunto de 8 slugs"
        timestamptz updated_at
    }
```

### 7.3 Diccionario de datos

#### Tabla `public.stores`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id` | `uuid` | PK, `gen_random_uuid()` | Identificador del local |
| `name` | `text` | NOT NULL, sin espacios extremos, 1–80 | Nombre del local |
| `address` | `text` | NULL o 1–160, sin espacios extremos | Dirección opcional |
| `location` | `geography(point,4326)` | NOT NULL, índice GiST | Posición del local |
| `created_by` | `uuid` | FK `auth.users` ON DELETE SET NULL, *default* `auth.uid()` | Creador |
| `created_at` | `timestamptz` | NOT NULL, `now()` | Fecha de creación |

#### Tabla `public.offers`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id` | `uuid` | PK | Identificador de la oferta |
| `product` | `text` | NOT NULL, 1–80 (la RPC exige 2–80 y reglas antitroll) | Nombre del producto |
| `price` | `integer` | NOT NULL, `> 0 AND < 10000000` (la RPC exige 50–500.000) | Precio en CLP |
| `store_name` | `text` | NOT NULL, 1–80 | Copia desnormalizada del nombre del local |
| `location` | `geography(point,4326)` | NOT NULL, índice GiST | Copia desnormalizada de la posición del local |
| `photo_url` | `text` | NULL | URL pública de la foto en `offer-photos` |
| `confirmations` | `integer` | NOT NULL, ≥ 0, *default* 0 | Contador de votos `confirm` |
| `reports` | `integer` | NOT NULL, ≥ 0, *default* 0 | Contador de votos `report` |
| `created_at` | `timestamptz` | NOT NULL, `now()` | Fecha de publicación |
| `created_by` | `uuid` | FK `auth.users` ON DELETE SET NULL | Autor |
| `store_id` | `uuid` | NOT NULL, FK `stores` ON DELETE CASCADE | Local al que pertenece |
| `category` | `text` | NOT NULL, *default* `'otros'`, `offers_category_check` | Categoría |
| `hidden_at` | `timestamptz` | NULL; consistente con `hidden_reason` | Momento del ocultamiento |
| `hidden_reason` | `text` | NULL o `'community_reports'` | Motivo del ocultamiento |

**Índices de `offers`:** `offers_location_idx` (GiST), `offers_created_at_idx`, `offers_created_by_idx (created_by, created_at desc)`, `offers_store_id_idx (store_id, created_at desc)`, `offers_category_created_at_idx (category, created_at desc)`, `offers_visible_store_created_at_idx (store_id, created_at desc) WHERE hidden_at IS NULL`.

#### Tabla `public.offer_votes`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `offer_id` | `uuid` | PK compuesta, FK `offers` ON DELETE CASCADE | Oferta votada |
| `user_id` | `uuid` | PK compuesta, FK `auth.users` ON DELETE CASCADE | Votante |
| `vote` | `text` | NOT NULL, `'confirm'` o `'report'` | Tipo de voto |
| `created_at` / `updated_at` | `timestamptz` | NOT NULL, `now()` | Auditoría |

La PK `(offer_id, user_id)` garantiza **un voto por usuario y oferta**. Hay un índice adicional, `offer_votes_user_idx (user_id)`.

#### Tabla `public.user_preferences`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `user_id` | `uuid` | PK, FK `auth.users` ON DELETE CASCADE | Usuario |
| `favorite_categories` | `text[]` | NOT NULL, *default* `'{}'`, subconjunto de los 8 slugs | Categorías favoritas (en orden de prioridad) |
| `updated_at` | `timestamptz` | NOT NULL, `now()` | Última modificación |

#### Storage: bucket `offer-photos`

| Propiedad | Valor |
|---|---|
| Público | Sí (lectura pública de las imágenes) |
| Tamaño máximo | 5 MB (`5242880` bytes) |
| Tipos MIME | `image/jpeg`, `image/png`, `image/webp` |
| Estructura | `offer-photos/<auth.uid()>/<archivo>` |

### 7.4 Desnormalización intencional

`offers.store_name` y `offers.location` son copias de los datos del local. Se mantienen para que `nearby_offers` siga funcionando sin *joins* y para conservar la compatibilidad con versiones anteriores de la aplicación. `submit_offer` siempre copia los valores del local resuelto.

## 8. Seguridad: Row Level Security y permisos

Todas las tablas de `public` tienen **RLS habilitado**.

| Tabla | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| `offers` | `anon`, `authenticated` (todas las filas) | — (solo vía `submit_offer`) | — (solo vía `set_offer_vote`) | — |
| `stores` | `anon`, `authenticated` (todas las filas) | — (solo vía `submit_offer`) | — | — |
| `offer_votes` | `authenticated`, solo filas propias (`auth.uid() = user_id`) | — (solo vía `set_offer_vote`) | — | — |
| `user_preferences` | `authenticated`, propias | `authenticated`, propias | `authenticated`, propias | — |
| `storage.objects` (`offer-photos`) | Público (bucket público) | `authenticated`, solo en la carpeta `<auth.uid()>/` | — | — |

**Permisos de ejecución de las RPC:**

| Función | `anon` | `authenticated` | Tipo |
|---|---|---|---|
| `nearby_offers` | ✔ | ✔ | `SECURITY INVOKER` |
| `nearby_stores` | ✔ | ✔ | `SECURITY DEFINER` |
| `get_store_offers` | ✔ | ✔ | `SECURITY DEFINER` |
| `find_nearby_stores` | ✔ | ✔ | `SECURITY DEFINER` |
| `submit_offer` | ✘ | ✔ | `SECURITY DEFINER` |
| `set_offer_vote` | ✘ | ✔ | `SECURITY DEFINER` |
| `get_my_preferences` | ✘ | ✔ | `SECURITY DEFINER` |
| `set_favorite_categories` | ✘ | ✔ | `SECURITY DEFINER` |
| `offer_should_hide` | ✘ | ✘ (interna) | `IMMUTABLE` |

Todas las funciones fijan `search_path = ''` y califican los objetos con su esquema (`public.`, `extensions.`), lo que evita ataques de *search_path hijacking*.

## 9. Funciones RPC

### 9.1 `submit_offer` — Publicación de ofertas

**Firma vigente (9 parámetros):**

```sql
public.submit_offer(
  p_product       text,
  p_price         integer,
  p_store_name    text             default null,
  p_lat           double precision default null,
  p_lng           double precision default null,
  p_photo_url     text             default null,
  p_store_id      uuid             default null,
  p_store_address text             default null,
  p_category      text             default 'otros'
) returns uuid  -- id de la oferta creada
```

**Secuencia de validación** (versión de la migración `20261009000000`):

| # | Verificación | `hint` del error |
|---|---|---|
| 1 | `auth.uid()` no nulo | `not_authenticated` |
| 2 | *Lock* transaccional por usuario (serializa los envíos de un mismo usuario y evita el doble toque) | — |
| 3 | Producto normalizado: 2–80 caracteres, ≥ 2 letras, sin 4 o más letras iguales seguidas | `invalid_product_name` |
| 4 | Precio entre 50 y 500.000 CLP | `invalid_price` |
| 5 | Categoría dentro de los 8 slugs (nulo o vacío → `otros`) | `invalid_category` |
| 6a | Con `p_store_id`: el local existe; se heredan su nombre y su ubicación | `store_not_found` |
| 6b | Sin `p_store_id`: nombre del local 1–80, dirección ≤ 160, coordenadas presentes | `invalid_input`, `out_of_area` |
| 6c | Sin `p_store_id`: **se reutiliza** un local con el mismo nombre (sin distinguir mayúsculas y con espacios normalizados) **a menos de 150 m** | — |
| 7 | Punto a menos de 40 km del centro del Gran Concepción (`-36.8201, -73.0444`) | `out_of_area` |
| 8 | `p_photo_url` dentro de `offer-photos/<uid>/` | `invalid_photo` |
| 9 | Ráfaga: menos de 5 ofertas del usuario en 10 minutos | `rate_limited` |
| 10 | Límite horario: menos de 10 ofertas del usuario en 1 hora | `rate_limited` |
| 11 | Duplicado: mismo producto (sin distinguir mayúsculas) y mismo precio en el mismo local, visible, en los últimos 15 minutos, publicado por cualquier usuario | `duplicate_offer` |
| 12 | *Outlier*: si hay ≥ 3 productos similares (`similarity > 0.5`, pg_trgm) visibles a menos de 30 km en los últimos 30 días, el precio debe estar entre mediana/3 y mediana·3 | `price_outlier` |
| 13 | Crea el local si no se resolvió ninguno e inserta la oferta en la misma transacción | — |

En el cliente (`reportsApi.ts`), `PublishError` expone el `code` (`hint`). `ReportScreen` asocia `invalid_product_name` al campo Producto, `invalid_price` y `price_outlier` al campo Precio, y ante `store_not_found` limpia la selección del local.

### 9.2 `set_offer_vote` — Votación y moderación

```sql
public.set_offer_vote(p_offer_id uuid, p_vote text)  -- p_vote: 'confirm' | 'report' | null
returns table (confirmations integer, reports integer)
```

1. Exige sesión (`not_authenticated`) y un voto válido (`invalid_input`).
2. Bloquea la fila de la oferta (`FOR UPDATE`) para serializar votos concurrentes.
3. Verifica que la oferta exista (`not_found`) y que el votante no sea su autor (`cannot_vote_own_offer`).
4. Inserta, reemplaza (`ON CONFLICT DO UPDATE`) o elimina el voto.
5. Ajusta los contadores **por delta**, lo que preserva los conteos sembrados.
6. Recalcula la visibilidad con `offer_should_hide`:
   - Si la oferta cumple la regla → `hidden_at = coalesce(hidden_at, now())`, `hidden_reason = 'community_reports'`.
   - Si ya no la cumple y estaba oculta por reportes → se vuelve a mostrar.
7. Devuelve los contadores actualizados.

### 9.3 `offer_should_hide` — Regla de auto-ocultamiento

```sql
reports >= 3 AND reports - confirmations >= 2
```

Es la fuente única de la regla en el servidor. El cliente la replica en `offerTrust.ts › shouldHideOffer`.

### 9.4 RPC de lectura

| Función | Parámetros (valores por defecto) | Retorno | Filtros |
|---|---|---|---|
| `nearby_offers` | `lat`, `lng`, `radius_m = 30000`, `max_age_days = 7`, `max_results = 500` (tope 1000) | Ofertas con lat/lng, categoría y contadores | `ST_DWithin`, antigüedad, `hidden_at IS NULL`; orden por fecha descendente |
| `nearby_stores` | `user_lat`, `user_lng`, `radius_meters = 40000` (tope 50000) | Locales con `distance_meters`, `active_offers_count` y `categories[]` | Solo locales con ≥ 1 oferta visible de los últimos 7 días; orden por distancia |
| `get_store_offers` | `p_store_id` | Ofertas del local más `my_vote` del usuario actual | Últimos 7 días, visibles |
| `find_nearby_stores` | `user_lat`, `user_lng`, `radius_meters = 200` (tope 2000) | Hasta 50 locales, **incluidos los que no tienen ofertas** | Usada al publicar, para reutilizar locales |

### 9.5 RPC de preferencias

| Función | Descripción |
|---|---|
| `get_my_preferences()` → `text[]` | Favoritos del usuario actual, o `'{}'` |
| `set_favorite_categories(p_categories text[])` → `text[]` | Normaliza (minúsculas, sin espacios, sin vacíos ni duplicados, conserva el orden), valida los slugs (`invalid_category`) y hace *upsert* |

### 9.6 Correspondencia cliente ↔ RPC

| Archivo del cliente | Llamada |
|---|---|
| `offers/offersApi.ts` | `rpc('nearby_offers')` |
| `offers/votesApi.ts` | `rpc('set_offer_vote')`, `from('offer_votes').select('offer_id, vote')` |
| `stores/storesApi.ts` | `rpc('nearby_stores')`, `rpc('get_store_offers')`, `rpc('find_nearby_stores')` |
| `reports/reportsApi.ts` | `storage.from('offer-photos').upload(...)`, `rpc('submit_offer')` |
| `preferences/preferencesApi.ts` | `rpc('get_my_preferences')`, `rpc('set_favorite_categories')` |

## 10. Autenticación

### 10.1 Usuario anónimo

`src/lib/auth.ts › ensureUserId()` devuelve el `user.id` de la sesión persistida o, si no existe sesión, ejecuta `supabase.auth.signInAnonymously()`. La sesión se guarda en `expo-sqlite/kv-store` mediante el adaptador `storage` configurado en `src/lib/supabase.ts` (`persistSession: true`, `autoRefreshToken: true`).

### 10.2 Vinculación con Google (OAuth + PKCE)

```mermaid
sequenceDiagram
    participant U as Usuario
    participant App as MarketMaps
    participant SB as Supabase Auth
    participant G as Google

    U->>App: Toca "Vincular con Google" (Perfil)
    App->>App: ensureUserId() (sesión anónima)
    App->>SB: auth.linkIdentity({provider:'google', redirectTo: marketappv3://auth-callback, skipBrowserRedirect})
    SB-->>App: URL de consentimiento
    App->>G: WebBrowser.openAuthSessionAsync(url)
    U->>G: Selecciona la cuenta y autoriza
    G->>SB: Callback OAuth
    SB-->>App: marketappv3://auth-callback?code=...
    App->>SB: auth.exchangeCodeForSession(code)
    SB-->>App: Sesión actualizada (mismo user.id + identidad Google)
    App->>U: "¡Cuenta vinculada!"
```

El `user.id` se conserva, por lo que las ofertas, los votos y las preferencias siguen asociados al usuario. Errores mapeados en `googleAuth.ts`: `identity_already_exists`, `manual_linking_disabled` / `provider_disabled` / `validation_failed`, y un error genérico.

## 11. Variables de entorno y configuración

### 11.1 Variables de entorno

Plantilla en `.env.example`. Copie el archivo a `.env.local` (excluido de git mediante `.env*.local` en `.gitignore`):

| Variable | Obligatoria | Descripción |
|---|---|---|
| `EXPO_PUBLIC_SUPABASE_URL` | Sí (sin ella la app entra en modo *mock*) | URL del proyecto Supabase (*Project Settings → API*) |
| `EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Sí (sin ella la app entra en modo *mock*) | Clave pública (*publishable/anon*) de Supabase |

> **Seguridad:** las variables con prefijo `EXPO_PUBLIC_` quedan **incluidas en el binario**. Por eso estos dos valores son públicos por diseño, y el control de acceso lo hace la RLS. **Nunca** se debe usar la clave `service_role` ni una clave secreta en estas variables.

### 11.2 Configuración en `app.json`

| Clave | Valor / Propósito |
|---|---|
| `expo.name` | `MarketMaps` (nombre visible bajo el ícono) |
| `expo.slug` | `MarketAppV3` (identificador del proyecto en Expo/EAS; no cambiar) |
| `expo.scheme` | `marketappv3` (*deep links*, callback OAuth) |
| `expo.android.package` | `com.ppillado19.MarketAppV3` |
| `expo.android.config.googleMaps.apiKey` | **Clave de la API de Google Maps SDK for Android** (valor omitido en este documento) |
| `expo.android.permissions` | `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` |
| Plugin `expo-location` | Texto del permiso de ubicación «mientras se usa» |
| Plugin `expo-image-picker` | Textos de los permisos de cámara y fotos; `microphonePermission: false` |
| Plugin `expo-splash-screen` | Fondo `#208AEF` e ícono |
| Plugins `expo-router`, `expo-sqlite` | Navegación y almacenamiento |
| `experiments.typedRoutes` / `reactCompiler` | `true` / `true` |
| `extra.eas.projectId` | Identificador del proyecto en EAS |

> **Observación:** hoy la clave de Google Maps está escrita directamente en `app.json`. Se recomienda restringirla en Google Cloud Console al paquete `com.ppillado19.MarketAppV3` y a la huella SHA-1 del certificado de firma. Como mejora, puede moverse a una variable de entorno de EAS leída desde un `app.config.ts`.

### 11.3 Configuración necesaria en el panel de Supabase

| Ajuste | Ubicación | Motivo |
|---|---|---|
| **Allow anonymous sign-ins** | *Authentication → Sign In / Providers* | Sesión anónima automática |
| **Proveedor Google** habilitado (credenciales del cliente *Web* de Google Cloud) | *Authentication → Providers → Google* | Vinculación de cuenta |
| **Allow manual linking** | *Authentication → Sign In / Providers* | Necesario para `linkIdentity` |
| `marketappv3://**` en la lista de *Redirect URLs* | *Authentication → URL Configuration* | Retorno del flujo OAuth a la app |

## 12. Instalación y ejecución local

### 12.1 Prerrequisitos

- **Node.js** LTS y **npm**. El proyecto usa `package-lock.json`, por lo que el gestor de paquetes es npm.
- **Git**.
- Cuenta de **Expo** (para EAS) y acceso al proyecto de **Supabase**.
- Un dispositivo Android físico o un emulador con Google Play Services.

### 12.2 Pasos

```bash
# 1. Clonar e instalar dependencias
git clone <url-del-repositorio> MarketAppV3
cd MarketAppV3
npm install

# 2. Configurar variables de entorno
cp .env.example .env.local
#    Completar EXPO_PUBLIC_SUPABASE_URL y EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY

# 3. Verificar dependencias y configuración
npx expo-doctor
```

### 12.3 Ejecución

La aplicación incluye módulos nativos que **no forman parte de Expo Go** (`expo-dev-client`, la configuración de Google Maps y los plugins de permisos). Por eso se ejecuta sobre una ***development build***:

```bash
# Opción A — development build en la nube (recomendada, no requiere Android Studio)
npx eas-cli@latest build --profile development --platform android
#   Instalar el APK resultante en el dispositivo y luego:
npx expo start

# Opción B — build local (requiere Android SDK / Android Studio)
npx expo run:android
```

Con el servidor de desarrollo en marcha, abra la *development build* en el dispositivo y conéctese al servidor (escaneando el código QR o ingresando la URL).

| Script (`package.json`) | Comando | Uso |
|---|---|---|
| `start` | `expo start` | Servidor de desarrollo |
| `android` | `expo start --android` | Abrir en Android |
| `web` | `expo start --web` | Versión web (apoyo) |
| `lint` | `expo lint` | ESLint (`eslint-config-expo`) |

### 12.4 Instalación de nuevas dependencias

Use siempre `npx expo install <paquete>`, que resuelve versiones compatibles con el SDK 57. Si el paquete agrega código nativo, debe generarse una nueva *development build*.

## 13. Configuración del backend Supabase

1. Cree un proyecto en Supabase.
2. En el **SQL Editor**, ejecute en orden cada archivo de `supabase/migrations/` (sección 7.1). Las migraciones habilitan PostGIS y pg_trgm en el esquema `extensions` y crean el bucket `offer-photos`.
3. (Opcional) Ejecute `supabase/seed.sql` para cargar las 8 ofertas de demostración, con un local por oferta en el Gran Concepción.
4. Aplique los ajustes de autenticación de la sección 11.3.
5. Copie la URL y la clave *publishable* en `.env.local` y en las variables de entorno de EAS (sección 14.2).

> Las migraciones terminan con `notify pgrst, 'reload schema'` cuando corresponde, de modo que PostgREST reconoce de inmediato las nuevas firmas de las RPC.

## 14. Generación del APK con EAS Build

### 14.1 Perfiles definidos en `eas.json`

| Perfil | Configuración | Resultado |
|---|---|---|
| `development` | `developmentClient: true`, `distribution: internal` | *Development build* para desarrollo |
| `preview` | `distribution: internal`, `environment: preview`, `android.buildType: apk` | **APK instalable** para pruebas y entrega |
| `production` | `autoIncrement: true` | AAB para Google Play (versión gestionada en remoto: `appVersionSource: remote`) |

### 14.2 Variables de entorno en EAS

El archivo `.env.local` **no se sube** a EAS Build. Las variables deben registrarse en el entorno `preview` de EAS:

```bash
npx eas-cli@latest env:create --environment preview --name EXPO_PUBLIC_SUPABASE_URL --value "<url>" --visibility plaintext
npx eas-cli@latest env:create --environment preview --name EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY --value "<clave>" --visibility plaintext
```

También pueden configurarse desde el panel web de Expo (*Project → Environment variables*).

### 14.3 Generar el APK

```bash
npx eas-cli@latest login
npx eas-cli@latest build --profile preview --platform android
```

Al terminar, EAS entrega un enlace y un código QR para descargar el `.apk`. La instalación en el dispositivo se describe en el *Manual de Usuario*, sección 3.2.

### 14.4 Lista de verificación previa a la compilación

- [ ] `npx expo lint` sin errores.
- [ ] `npx tsc --noEmit` sin errores.
- [ ] `npx expo-doctor` sin problemas críticos.
- [ ] Variables `EXPO_PUBLIC_*` registradas en el entorno `preview` de EAS.
- [ ] Clave de Google Maps válida y restringida.
- [ ] Migraciones aplicadas en el proyecto Supabase de destino.

## 15. Convenciones y calidad de código

- **TypeScript estricto** (`"strict": true`) y alias `@/*` → `src/*`.
- **Organización por funcionalidad** (*feature-first*) en `src/features/`. Solo las rutas viven en `src/app/`.
- **Separación UI / datos / dominio:** las pantallas no llaman directamente a Supabase; lo hacen a través de los Providers y de los archivos `*Api.ts`.
- **Reglas duplicadas a propósito:** toda regla que existe en SQL y en TypeScript (validación, confianza, ocultamiento, categorías) tiene un comentario `Keep in sync` que indica la otra copia.
- **Textos de UI en español** y comentarios de código en inglés.
- **Accesibilidad:** los controles interactivos declaran `accessibilityRole`, `accessibilityLabel` y `accessibilityState`.
- **Linting:** ESLint 9 con `eslint-config-expo`.
- **Commits:** formato *Conventional Commits* (`feat(moderation): ...`, `feat(stores): ...`).

## 16. Limitaciones conocidas y trabajo futuro

| Aspecto | Estado actual | Posible mejora |
|---|---|---|
| Pruebas automatizadas | No hay pruebas unitarias ni E2E en el repositorio | Jest para `offerValidation`, `offerTrust` y `recommendOffers`; pgTAP para las RPC |
| Moderación manual | Solo existe el motivo `community_reports` | Panel de administración y otros motivos de ocultamiento |
| Edición o eliminación de ofertas | No disponible para el usuario | RPC de edición o retiro por parte del autor |
| Cobertura geográfica | Fija: 40 km alrededor de Concepción (codificada en `submit_offer`) | Tabla de regiones configurables |
| iOS | Configurado en `app.json`, pero sin perfil de distribución ni pruebas | Compilación y publicación para iOS |
| Clave de Google Maps | Escrita directamente en `app.json` | Variable de entorno de EAS y `app.config.ts` |
| Supabase CLI | No hay `supabase/config.toml`; las migraciones se aplican manualmente | `supabase link` + `supabase db push` |
