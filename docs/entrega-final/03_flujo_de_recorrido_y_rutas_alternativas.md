# Flujo de Recorrido y Rutas Alternativas — MarketMaps

**Versión:** 1.0.0
**Alcance:** prototipo funcional para Android (Expo SDK 57 + Supabase)

---

## Índice

1. [Propósito y convenciones](#1-propósito-y-convenciones)
2. [Flujo 1 — Autenticación](#2-flujo-1--autenticación)
3. [Flujo 2 — Exploración y recomendaciones «Para ti»](#3-flujo-2--exploración-y-recomendaciones-para-ti)
4. [Flujo 3 — Publicación de oferta](#4-flujo-3--publicación-de-oferta)
5. [Flujo 4 — Moderación comunitaria](#5-flujo-4--moderación-comunitaria)
6. [Catálogo consolidado de excepciones](#6-catálogo-consolidado-de-excepciones)
7. [Trazabilidad flujo ↔ código](#7-trazabilidad-flujo--código)

---

## 1. Propósito y convenciones

Este documento describe, paso a paso, los recorridos principales de MarketMaps (**Happy Path**) y las **rutas alternativas** que el sistema ejecuta cuando ocurre una excepción. Cada ruta alternativa corresponde a una condición que el código maneja explícitamente, en la aplicación (`src/`) o en las funciones de base de datos (`supabase/migrations/`).

**Convenciones:**

| Notación | Significado |
|---|---|
| **HP-n** | Paso n del camino feliz (*Happy Path*) |
| **RA-x.n** | Ruta alternativa n del flujo x |
| `hint` | Código de error devuelto por una función RPC de Supabase (`raise exception ... using hint = '...'`) |
| *«texto»* | Mensaje que ve el usuario, tal como aparece en la aplicación |
| 🟢 / 🔴 / 🟡 | En los diagramas: inicio o fin exitoso / error o rechazo / decisión o aviso |

**Actores:**

| Actor | Descripción |
|---|---|
| **Usuario invitado** | Persona que usa la aplicación con una cuenta anónima creada automáticamente |
| **Usuario vinculado** | Usuario invitado que vinculó su cuenta con Google |
| **Comunidad** | Conjunto de usuarios que votan las ofertas de otros |
| **Sistema (cliente)** | Aplicación móvil: validaciones locales, caché y Providers |
| **Sistema (servidor)** | Supabase: Auth, Storage y funciones RPC en PostgreSQL |

---

## 2. Flujo 1 — Autenticación

### 2.1 Descripción

MarketMaps no tiene formulario de registro ni de inicio de sesión. La identidad se establece en dos etapas:

1. **Sesión anónima automática** (`ensureUserId` en `src/lib/auth.ts`): se crea la primera vez que una operación de escritura la necesita (publicar, votar, guardar intereses o vincular) y se guarda en el dispositivo.
2. **Vinculación opcional con Google** (`linkGoogleAccount` en `src/features/auth/googleAuth.ts`): convierte la cuenta anónima en una cuenta recuperable y **conserva el mismo identificador de usuario**.

### 2.2 Happy Path

**Precondiciones:** aplicación instalada, conexión a Internet y Supabase configurado.

| Paso | Actor | Acción | Resultado |
|---|---|---|---|
| HP-1 | Usuario | Abre MarketMaps | El sistema carga la sesión guardada en `expo-sqlite/kv-store`, si existe |
| HP-2 | Sistema | Al primer intento de publicar, votar, guardar intereses o vincular, ejecuta `ensureUserId()` | Si no hay sesión, llama a `supabase.auth.signInAnonymously()` y guarda la sesión |
| HP-3 | Usuario | Va a la pestaña **Perfil** | Ve la tarjeta «Invitado / Cuenta anónima» y el recuadro *«Estás usando la app como invitado»* |
| HP-4 | Usuario | Presiona el botón de vinculación con Google | El botón muestra un indicador de carga |
| HP-5 | Sistema | Llama a `supabase.auth.linkIdentity({ provider: 'google', redirectTo: 'marketappv3://auth-callback', skipBrowserRedirect: true })` | Obtiene la URL de consentimiento de Google |
| HP-6 | Sistema | Abre la URL con `WebBrowser.openAuthSessionAsync` | Se muestra la pantalla de Google en el navegador del sistema |
| HP-7 | Usuario | Elige su cuenta de Google y autoriza | Google redirige a Supabase, que redirige a `marketappv3://auth-callback?code=…` |
| HP-8 | Sistema | Extrae `code` y ejecuta `exchangeCodeForSession(code)` (PKCE) | La sesión queda asociada a la identidad de Google; el `user.id` no cambia |
| HP-9 | Sistema | Muestra *«¡Cuenta vinculada! Tus ofertas y votos ahora están protegidos con Google.»* | El Perfil muestra el nombre del usuario, «Cuenta Google» y *«Tus aportes están protegidos»* |

**Postcondición:** el usuario conserva sus ofertas, votos y preferencias. La ruta `/auth-callback` solo redirige a `/profile`, para que el *deep link* no termine en una pantalla «no encontrada».

### 2.3 Rutas alternativas

| ID | Condición (en el paso) | Comportamiento del sistema | Mensaje al usuario |
|---|---|---|---|
| RA-1.1 | Sin conexión al crear la sesión anónima (HP-2) | `signInAnonymously` falla; la operación que la necesitaba se cancela | *«No pudimos identificar tu dispositivo. Revisa tu conexión e inténtalo de nuevo.»* |
| RA-1.2 | Supabase no configurado (faltan variables `EXPO_PUBLIC_*`) | `supabase === null`; la aplicación funciona en modo *mock* | Al vincular: *«La app todavía no está conectada al servidor.»* |
| RA-1.3 | El usuario cierra el navegador o cancela (HP-6/HP-7) | `openAuthSessionAsync` devuelve un resultado distinto de `success`; la función retorna `'cancelled'` | Ninguno; el Perfil queda como estaba |
| RA-1.4 | La cuenta de Google ya está vinculada a otro usuario | Código `identity_already_exists` | **No se pudo vincular** — *«Esa cuenta de Google ya está vinculada a otro usuario de MarketMaps.»* |
| RA-1.5 | El proveedor Google o la vinculación manual están deshabilitados en Supabase | Códigos `manual_linking_disabled`, `provider_disabled` o `validation_failed` | *«El inicio con Google todavía no está habilitado en el servidor.»* |
| RA-1.6 | El *callback* llega sin `code` o falla el intercambio | `GoogleLinkError` genérico | *«No pudimos vincular tu cuenta de Google. Inténtalo de nuevo.»* |
| RA-1.7 | Una operación de escritura se intenta sin sesión válida | Las RPC rechazan con `hint = 'not_authenticated'` | *«Debes iniciar sesión para publicar.»* / *«…para votar.»* / *«…para guardar tus preferencias.»* |

### 2.4 Diagrama de flujo

```mermaid
flowchart TD
    A(["🟢 Usuario abre MarketMaps"]) --> B{"¿Hay sesión guardada?"}
    B -- Sí --> C["Usa la sesión existente"]
    B -- No --> D["Navega sin sesión<br/>(lecturas públicas)"]
    D --> E{"¿Acción que requiere usuario?<br/>publicar / votar / intereses / vincular"}
    E -- No --> D
    E -- Sí --> F["ensureUserId()<br/>signInAnonymously()"]
    F --> G{"¿Éxito?"}
    G -- No --> G1(["🔴 RA-1.1: «No pudimos identificar tu dispositivo…»"])
    G -- Sí --> C
    C --> H["Perfil: «Estás usando la app como invitado»"]
    H --> I{"¿Usuario toca<br/>vincular con Google?"}
    I -- No --> H
    I -- Sí --> J{"¿Supabase configurado?"}
    J -- No --> J1(["🔴 RA-1.2: «La app todavía no está conectada…»"])
    J -- Sí --> K["linkIdentity provider google<br/>redirectTo marketappv3://auth-callback"]
    K --> K1{"¿Error al generar la URL?"}
    K1 -- Sí --> X["Mapear código de error"]
    K1 -- No --> L["openAuthSessionAsync<br/>pantalla de Google"]
    L --> M{"¿Resultado success?"}
    M -- No --> M1(["🟡 RA-1.3: cancelado, sin cambios"])
    M -- Sí --> N{"¿error_code o falta code?"}
    N -- Sí --> X
    N -- No --> O["exchangeCodeForSession code<br/>PKCE"]
    O --> P{"¿Éxito?"}
    P -- No --> X
    P -- Sí --> Q(["🟢 «¡Cuenta vinculada!»<br/>mismo user.id + Google"])
    X --> X1{"Código"}
    X1 -- identity_already_exists --> X2(["🔴 RA-1.4: cuenta ya vinculada a otro usuario"])
    X1 -- "provider_disabled /<br/>manual_linking_disabled /<br/>validation_failed" --> X3(["🔴 RA-1.5: Google no habilitado en el servidor"])
    X1 -- otro --> X4(["🔴 RA-1.6: «No pudimos vincular tu cuenta…»"])
```

---

## 3. Flujo 2 — Exploración y recomendaciones «Para ti»

### 3.1 Descripción

El usuario descubre ofertas de tres formas: el **mapa** (un marcador por local), la **ficha de local** y el **feed de ofertas**, que tiene búsqueda, filtros y el orden personalizado **«Para ti»**. Los datos siguen una estrategia *offline-first*: primero se muestra el caché local y luego se actualiza desde Supabase si el caché tiene más de 5 minutos.

### 3.2 Happy Path — Exploración en el mapa

**Precondiciones:** conexión disponible y permiso de ubicación concedido.

| Paso | Actor | Acción | Resultado |
|---|---|---|---|
| HP-1 | Usuario | Abre la aplicación | `LocationProvider` solicita el permiso de ubicación (solo si el estado es «no determinado») |
| HP-2 | Usuario | Concede el permiso | Se obtiene la última posición conocida y luego se sigue la posición en vivo (`watchPositionAsync`) |
| HP-3 | Sistema | `StoresProvider` lee `stores-cache-v1`; si tiene más de 5 minutos, llama a `nearby_stores` (centro del Gran Concepción, 40 km) | Marcadores de los locales con ≥ 1 oferta visible de los últimos 7 días |
| HP-4 | Sistema | Centra el mapa en el usuario la primera vez que obtiene su posición | Vista de unos 4 km alrededor del usuario |
| HP-5 | Usuario | (Opcional) Toca un chip de categoría | Solo quedan los locales cuyo arreglo `categories` incluye esa categoría (filtro local, también sin conexión) |
| HP-6 | Usuario | Toca un marcador (o un *cluster*, que acerca el mapa) | Se abre la **Ficha de local** (`/store/[id]`) con el filtro de categoría heredado |
| HP-7 | Sistema | Llama a `get_store_offers(p_store_id)` | Ofertas visibles del local, con el voto propio (`my_vote`) |
| HP-8 | Usuario | Toca **«Ir»** y elige Google Maps o Waze | Se abre la navegación hacia el local |

### 3.3 Happy Path — Feed y «Para ti»

| Paso | Actor | Acción | Resultado |
|---|---|---|---|
| HP-9 | Usuario | Abre la pestaña **Ofertas** | `OffersProvider` muestra `offers-cache-v2` y, si corresponde, actualiza con `nearby_offers` (centro del Gran Concepción, 30 km, 7 días) |
| HP-10 | Usuario | (Opcional) Escribe en **Buscar producto** | Filtro local por subcadena, sin tildes ni mayúsculas (`normalizeText`) |
| HP-11 | Usuario | (Opcional) Selecciona una categoría | Filtro local por `offer.category` |
| HP-12 | Usuario | Toca **★ Para ti** | Si no tiene favoritos, ve el aviso *«Elige tus intereses para personalizar "Para ti"»* |
| HP-13 | Usuario | Toca **Elegir intereses** → en Perfil marca categorías en **Tus intereses** | Guardado optimista con `set_favorite_categories`; caché `favorite-categories-v1` |
| HP-14 | Usuario | Vuelve a **Ofertas** con «Para ti» activo | `sortOffersForUser` ordena por afinidad (0,45 + 0,05 según prioridad), proximidad (0,25), frescura (0,15) y confianza (0,10); las ofertas favoritas muestran «★ Para ti» |
| HP-15 | Usuario | Desliza hacia abajo | Actualización forzada desde el servidor |

**Postcondición:** el usuario ve un listado ordenado según sus preferencias, sin ofertas ocultas ni vencidas.

### 3.4 Rutas alternativas

| ID | Condición | Comportamiento del sistema | Mensaje / efecto visible |
|---|---|---|---|
| RA-2.1 | **Permiso de ubicación denegado**, pero Android puede volver a preguntar | `denied = true`, `canAskAgain = true`; el mapa queda en la región por defecto (Gran Concepción) | Recuadro *«Activa tu ubicación — La usamos solo para mostrarte precios en almacenes cercanos…»* con el botón **Permitir ubicación** |
| RA-2.2 | **Permiso denegado permanentemente** | `canAskAgain = false`; el botón abre los Ajustes del sistema. Al volver a la app (`AppState` → `active`) se revisa de nuevo el permiso | Botón **Abrir Ajustes** |
| RA-2.3 | Permiso concedido, pero **GPS apagado o sin señal** | `watchPositionAsync` o `getCurrentPositionAsync` fallan | *«No pudimos obtener tu ubicación. Revisa que el GPS esté activado.»* |
| RA-2.4 | **Sin ubicación** en el feed | `hasLocation = false`; no se calculan distancias; «Más cercano» se deshabilita y, si estaba elegido, se usa «Más recientes» | *«Activa tu ubicación para ver a qué distancia está cada oferta.»* En «Para ti», la proximidad toma un valor neutro de 0,5 |
| RA-2.5 | **Sin conexión** al actualizar ofertas o locales | Se conservan los datos del caché; se registra el error | *«Sin conexión. Mostrando las últimas ofertas guardadas.»* / *«Sin conexión. Mostrando los últimos locales guardados.»* |
| RA-2.6 | Sin conexión al abrir una ficha de local | `get_store_offers` falla | *«No pudimos cargar las ofertas. Revisa tu conexión.»* + **Reintentar** |
| RA-2.7 | El filtro de categoría del mapa no tiene locales | `visibleStores.length === 0` | *«No hay locales con ofertas vigentes de [categoría].»* |
| RA-2.8 | El local abierto no tiene ofertas de la categoría heredada | Filtro activo sin resultados | *«Este local no tiene ofertas vigentes de [categoría].»* + **Ver todas las ofertas** |
| RA-2.9 | El local ya no está en la lista de locales (sin ofertas vigentes) | `store === null` | *«Este local ya no está disponible. Puede que ya no tenga ofertas vigentes.»* |
| RA-2.10 | Búsqueda sin coincidencias | Lista vacía con filtro activo | *«Sin resultados — No hay ofertas para "[texto]"…»* |
| RA-2.11 | No hay ofertas en la zona | Lista vacía sin filtros | *«Aún no hay ofertas cerca — Sé el primero en reportar un precio desde la pestaña Reportar.»* |
| RA-2.12 | «Para ti» **sin intereses elegidos** | El ranking funciona igual, solo con proximidad, frescura y confianza | Aviso con el botón **Elegir intereses** |
| RA-2.13 | Error al guardar intereses (sin conexión o categoría inválida, `invalid_category`) | `PreferencesProvider` expone `error` | El mensaje se muestra en la tarjeta **Tus intereses** |
| RA-2.14 | No se puede abrir Google Maps ni Waze | `Linking.openURL` falla | *«No se pudo abrir la navegación — Inténtalo de nuevo en unos segundos.»* |

### 3.5 Diagrama de flujo — Exploración en el mapa

```mermaid
flowchart TD
    A(["🟢 Abrir app → pestaña Mapa"]) --> P{"Estado del permiso<br/>de ubicación"}
    P -- No determinado --> P1["Solicitar permiso"]
    P1 --> P
    P -- Concedido --> L["Última posición + watchPosition"]
    L --> L1{"¿GPS responde?"}
    L1 -- No --> L2["🟡 RA-2.3: «No pudimos obtener tu ubicación…»"]
    L1 -- Sí --> L3["Centrar mapa en el usuario<br/>(solo la primera vez)"]
    P -- Denegado --> D{"¿canAskAgain?"}
    D -- Sí --> D1["🟡 RA-2.1: banner «Permitir ubicación»"]
    D -- No --> D2["🟡 RA-2.2: banner «Abrir Ajustes»"]
    D1 --> R["Mapa en la región Gran Concepción"]
    D2 --> R
    L2 --> R
    L3 --> S
    R --> S{"¿Caché de locales<br/>con menos de 5 min?"}
    S -- Sí --> M["Mostrar marcadores del caché"]
    S -- No --> N["RPC nearby_stores"]
    N --> N1{"¿Respuesta OK?"}
    N1 -- Sí --> N2["Actualizar caché y marcadores"]
    N1 -- No --> N3["🟡 RA-2.5: «Sin conexión. Mostrando los últimos locales guardados.»"]
    N2 --> M
    N3 --> M
    M --> F{"¿Filtro de categoría?"}
    F -- Sí --> F1{"¿Hay locales con<br/>esa categoría?"}
    F1 -- No --> F2["🟡 RA-2.7: «No hay locales con ofertas vigentes de …»"]
    F1 -- Sí --> T
    F -- No --> T["Usuario toca un marcador"]
    T --> U["Ficha de local → RPC get_store_offers"]
    U --> U1{"¿Respuesta OK?"}
    U1 -- No --> U2(["🔴 RA-2.6: «No pudimos cargar las ofertas…» + Reintentar"])
    U1 -- Sí --> V["Lista de ofertas + votos + «Ir»"]
    V --> W{"¿Toca «Ir»?"}
    W -- Sí --> W1["Elegir Google Maps / Waze"]
    W1 --> W2{"¿Se abrió?"}
    W2 -- Sí --> Z(["🟢 Navegación iniciada"])
    W2 -- No --> W3(["🔴 RA-2.14: «No se pudo abrir la navegación»"])
```

### 3.6 Diagrama de flujo — Feed y «Para ti»

```mermaid
flowchart TD
    A(["🟢 Pestaña Ofertas"]) --> B["Ofertas del caché offers-cache-v2"]
    B --> C{"¿Caché con más de 5 min<br/>o pull-to-refresh?"}
    C -- No --> E
    C -- Sí --> C1["RPC nearby_offers<br/>30 km, 7 días, sin ocultas"]
    C1 --> C2{"¿OK?"}
    C2 -- Sí --> C3["Actualizar caché"]
    C2 -- No --> C4["🟡 RA-2.5: «Sin conexión. Mostrando las últimas ofertas guardadas.»"]
    C3 --> E
    C4 --> E
    E["Quitar ocultas por el voto propio<br/>+ búsqueda + categoría"] --> F{"Orden elegido"}
    F -- "Más recientes" --> G["Ordenar por created_at desc"]
    F -- "Menor precio" --> H["Ordenar por precio asc"]
    F -- "Más cercano" --> I{"¿Hay ubicación?"}
    I -- No --> I1["🟡 RA-2.4: opción deshabilitada → Más recientes"]
    I1 --> G
    I -- Sí --> I2["Ordenar por distancia asc"]
    F -- "★ Para ti" --> J{"¿Tiene intereses?"}
    J -- No --> J1["🟡 RA-2.12: banner «Elige tus intereses…»"]
    J1 --> J2{"¿Toca Elegir intereses?"}
    J2 -- Sí --> J3["Perfil → Tus intereses<br/>set_favorite_categories"]
    J3 --> J4{"¿Guardado OK?"}
    J4 -- No --> J5["🔴 RA-2.13: error en la tarjeta"]
    J4 -- Sí --> K
    J2 -- No --> K
    J -- Sí --> K["sortOffersForUser<br/>afinidad + proximidad + frescura + confianza"]
    G --> L
    H --> L
    I2 --> L
    K --> L{"¿Lista vacía?"}
    L -- No --> M(["🟢 Tarjetas de ofertas<br/>★ Para ti en las favoritas"])
    L -- "Sí, con filtros" --> N(["🟡 RA-2.10: «Sin resultados…»"])
    L -- "Sí, sin filtros" --> O(["🟡 RA-2.11: «Aún no hay ofertas cerca…»"])
```

---

## 4. Flujo 3 — Publicación de oferta

### 4.1 Descripción

El usuario publica el precio de un producto desde la pestaña **Reportar**, asociándolo a un **local existente** (búsqueda en un radio de 200 m) o a un **local nuevo**. La validación ocurre en dos niveles:

1. **Cliente** (`offerValidation.ts`): retroalimentación inmediata bajo cada campo.
2. **Servidor** (`submit_offer`): reglas definitivas, límite de publicaciones, duplicados, precios atípicos y reutilización de locales.

### 4.2 Happy Path

**Precondiciones:** conexión, permiso de ubicación concedido y usuario dentro del Gran Concepción.

| Paso | Actor | Acción | Resultado |
|---|---|---|---|
| HP-1 | Usuario | Abre **Reportar** (o toca **«+ Agregar oferta aquí»** en una ficha, lo que preselecciona el local y salta a HP-6) | Formulario vacío |
| HP-2 | Usuario | Escribe el **Producto** (p. ej., «Leche entera 1 L») | Al salir del campo, `validateProduct` no devuelve errores |
| HP-3 | Usuario | Elige la **Categoría** (por defecto «Otros») | Chip seleccionado |
| HP-4 | Usuario | Escribe el **Precio** | Solo se aceptan dígitos (máximo 6), sin ceros a la izquierda, con formato `$1.090`; `validatePrice` lo acepta (entre 50 y 500.000) |
| HP-5 | Sistema | Ejecuta `find_nearby_stores` (200 m) con la posición actual | *«¿Estás en alguno de estos locales?»* y la lista de locales |
| HP-6 | Usuario | Selecciona un local existente | Tarjeta del local con el botón **Cambiar** |
| HP-7 | Usuario | (Opcional) Adjunta una foto con **Tomar foto** o **Elegir de la galería** | Vista previa con **Cambiar** / **Quitar** |
| HP-8 | Usuario | Presiona **Publicar Oferta** (habilitado cuando producto, precio y local están completos) | Indicador de carga |
| HP-9 | Sistema | `ensureUserId()`; si hay foto, la sube a `offer-photos/<uid>/<timestamp>-<aleatorio>.jpg` | URL pública de la foto |
| HP-10 | Sistema | Llama a `submit_offer` con `p_store_id`, producto, precio, categoría y foto | El servidor valida (sección 4.3) e inserta la oferta |
| HP-11 | Sistema | Reinicia el formulario y refresca locales y ofertas | Mensaje *«¡Oferta publicada! Gracias por ayudar a tus vecinos a comprar más barato.»* |
| HP-12 | Usuario | Elige **Ver en el mapa** o **Reportar otra** | Navega al mapa o queda en el formulario vacío |

**Variante — local nuevo:** en HP-6 el usuario toca **«+ Crear nuevo local»**, escribe el nombre, toca el ícono de ubicación (`useCurrentLocation`: permiso, posición y geocodificación inversa que sugiere la dirección) y, opcionalmente, edita la dirección. En HP-10 se envían `p_store_id = null`, `p_store_name`, `p_store_address`, `p_lat` y `p_lng`. El servidor **reutiliza** un local con el mismo nombre a menos de 150 m o, si no existe, crea uno nuevo en la misma transacción que la oferta.

### 4.3 Orden de validación en el servidor (`submit_offer`)

```text
1. Sesión         → not_authenticated
2. Lock por usuario (pg_advisory_xact_lock: serializa los envíos del mismo usuario)
3. Producto       → invalid_product_name
4. Precio         → invalid_price
5. Categoría      → invalid_category
6. Local          → store_not_found | invalid_input | out_of_area  (+ reutilización a ≤ 150 m)
7. Área           → out_of_area  (≤ 40 km del centro del Gran Concepción)
8. Foto           → invalid_photo
9. Ráfaga         → rate_limited  (5 en 10 min)
10. Límite horario → rate_limited (10 en 1 h)
11. Duplicado     → duplicate_offer (mismo producto y precio en el mismo local, ≤ 15 min)
12. Precio atípico → price_outlier (fuera de [mediana/3, mediana×3], con ≥ 3 muestras)
13. INSERT store (si es nuevo) + INSERT offer
```

### 4.4 Rutas alternativas

#### a) Campos inválidos (validación en el cliente)

Los mensajes aparecen bajo el campo, con el borde en rojo, cuando el campo pierde el foco o al presionar **Publicar Oferta**. En ese caso **no se envía nada al servidor**.

| ID | Condición | Mensaje |
|---|---|---|
| RA-3.1 | Producto vacío | *«Escribe el nombre del producto.»* |
| RA-3.2 | Producto con menos de 2 o más de 80 caracteres (tras normalizar los espacios) | *«El nombre debe tener entre 2 y 80 caracteres.»* |
| RA-3.3 | Producto con menos de 2 letras (p. ej., «12345», «!!!») | *«El nombre debe incluir al menos 2 letras (ej: "Leche 1 L").»* |
| RA-3.4 | **Repetición de caracteres:** 4 o más letras iguales seguidas (p. ej., «Paaaan», «xxxx»). Los dígitos se permiten («Pack 10000») | *«El nombre tiene demasiadas letras repetidas seguidas.»* |
| RA-3.5 | Precio vacío o 0 | *«Escribe el precio.»* |
| RA-3.6 | **Precio fuera de rango** (< $50 o > $500.000) | *«El precio debe estar entre $50 y $500.000.»* |
| RA-3.7 | Campos obligatorios incompletos | El botón **Publicar Oferta** queda atenuado y deshabilitado |

#### b) Ubicación y local

| ID | Condición | Comportamiento | Mensaje |
|---|---|---|---|
| RA-3.8 | **Permiso de ubicación denegado** al tocar el ícono de ubicación | `useCurrentLocation` pasa al estado `error` | *«Necesitamos tu permiso de ubicación para ubicar el local.»* o *«Activa la ubicación para MarketMaps en Ajustes.»* |
| RA-3.9 | GPS sin respuesta | Estado `error` | *«No pudimos obtener tu ubicación. Revisa que el GPS esté activado.»* |
| RA-3.10 | Sin ubicación para buscar locales | `find_nearby_stores` no se ejecuta; se fuerza la creación de un local nuevo | *«Activa tu ubicación para ver los locales que ya existen cerca de ti.»* |
| RA-3.11 | Falla la búsqueda de locales | Se fuerza la creación de un local nuevo | *«No pudimos buscar locales cercanos.»* + **Reintentar** |
| RA-3.12 | No hay locales a menos de 200 m | Se fuerza la creación de un local nuevo | *«No encontramos locales registrados a menos de 200 m.»* |
| RA-3.13 | Local nuevo sin coordenadas al publicar | Se bloquea el envío en el cliente | **Falta la ubicación** — *«Toca el ícono de ubicación junto al local para indicar dónde está la oferta.»* |
| RA-3.14 | Ubicación a más de 40 km del centro del Gran Concepción | `hint = out_of_area` | *«Por ahora MarketMaps solo funciona en el Gran Concepción.»* |
| RA-3.15 | El local elegido fue eliminado | `hint = store_not_found`; el cliente limpia la selección, busca de nuevo y refresca los locales | *«Ese local ya no existe. Elige otro o créalo de nuevo.»* |
| RA-3.16 | Nombre del local con más de 80 caracteres o dirección con más de 160 | `hint = invalid_input` (en la UI, `maxLength` lo impide) | *«El nombre del local es demasiado largo.»* / *«La dirección es demasiado larga.»* |
| RA-3.17 | Local nuevo con el mismo nombre que uno existente a menos de 150 m | **No es un error.** Se reutiliza el local existente y la oferta hereda su nombre y ubicación | Publicación exitosa, sin duplicar el marcador |

#### c) Rechazos antitroll del servidor

En todos los casos se muestra la alerta **«No se pudo publicar»** con el mensaje del servidor, y **el formulario conserva los datos escritos**.

| ID | Condición | `hint` | Mensaje | Efecto adicional en la UI |
|---|---|---|---|---|
| RA-3.18 | Nombre de producto inválido (incluye spam de caracteres) | `invalid_product_name` | *«Escribe un nombre de producto real (entre 2 y 80 caracteres, con letras).»* | Error bajo **Producto** |
| RA-3.19 | Precio fuera de rango | `invalid_price` | *«El precio debe estar entre $50 y $500.000.»* | Error bajo **Precio** |
| RA-3.20 | **Precio atípico** respecto de la mediana de la zona | `price_outlier` | *«Ese precio se aleja mucho de lo que reportan tus vecinos (cerca de $X). Revisa que esté bien escrito.»* | Error bajo **Precio** |
| RA-3.21 | **Oferta duplicada** (mismo producto y precio en el mismo local en los últimos 15 minutos, por cualquier usuario) | `duplicate_offer` | *«Esta oferta ya fue publicada hace poco en este local. Confírmala en vez de repetirla.»* | — |
| RA-3.22 | **Rate limit por ráfaga** (5 o más en 10 minutos) | `rate_limited` | *«Estás publicando muy rápido. Espera unos minutos antes de publicar otra oferta.»* | — |
| RA-3.23 | **Rate limit horario** (10 o más en 1 hora) | `rate_limited` | *«Llegaste al límite de 10 ofertas por hora. Intenta más tarde.»* | — |
| RA-3.24 | Doble toque en **Publicar Oferta** | El botón se deshabilita mientras `publishing = true`, y el *lock* por usuario del servidor serializa los envíos, de modo que el segundo cae en RA-3.21 | — | — |
| RA-3.25 | Categoría inválida | `invalid_category` | *«Elige una categoría válida para el producto.»* | — |
| RA-3.26 | URL de foto fuera de la carpeta del usuario | `invalid_photo` | *«La foto no es válida.»* | — |

#### d) Conexión y foto

| ID | Condición | Mensaje |
|---|---|---|
| RA-3.27 | **Sin conexión** al publicar (error sin `hint`) | *«No pudimos publicar la oferta. Revisa tu conexión.»* |
| RA-3.28 | Falla la subida de la foto | *«No pudimos subir la foto. Inténtalo de nuevo o publícala sin foto.»* |
| RA-3.29 | Permiso de cámara denegado | **Permiso de cámara** — *«Activa la cámara para MarketMaps en Ajustes para fotografiar la etiqueta.»* + **Abrir Ajustes** |
| RA-3.30 | Sin sesión anónima (sin conexión) | *«No pudimos identificar tu dispositivo. Revisa tu conexión e inténtalo de nuevo.»* |

### 4.5 Diagrama de flujo

```mermaid
flowchart TD
    A(["🟢 Pestaña Reportar"]) --> A1{"¿Vino desde<br/>«+ Agregar oferta aquí»?"}
    A1 -- Sí --> S3["Local existente preseleccionado"]
    A1 -- No --> B["Completar Producto, Categoría y Precio"]
    S3 --> B
    B --> S0{"¿Local ya elegido?"}
    S0 -- Sí --> PH
    S0 -- No --> S1{"¿Hay ubicación?"}
    S1 -- No --> S1a["🟡 RA-3.10: se fuerza local nuevo"]
    S1 -- Sí --> S2["RPC find_nearby_stores 200 m"]
    S2 --> S2a{"Resultado"}
    S2a -- Error --> S2b["🟡 RA-3.11: se fuerza local nuevo + Reintentar"]
    S2a -- "0 locales" --> S2c["🟡 RA-3.12: se fuerza local nuevo"]
    S2a -- "≥ 1 local" --> S2d{"¿Elige un existente?"}
    S2d -- Sí --> PH
    S2d -- "No: + Crear nuevo local" --> NL
    S1a --> NL
    S2b --> NL
    S2c --> NL
    NL["Nombre del local + ícono de ubicación<br/>+ dirección opcional"] --> NL1{"¿Ubicación obtenida?"}
    NL1 -- "No: permiso / GPS" --> NL2["🟡 RA-3.8 / RA-3.9: mensaje bajo el campo"]
    NL2 --> NL
    NL1 -- Sí --> PH
    PH["Foto opcional"] --> P["Toca «Publicar Oferta»"]
    P --> V{"¿validateProduct y<br/>validatePrice OK?"}
    V -- No --> V1["🔴 RA-3.1 a RA-3.6: errores bajo los campos<br/>no se envía"]
    V1 --> B
    V -- Sí --> V2{"¿Local nuevo sin coordenadas?"}
    V2 -- Sí --> V3["🔴 RA-3.13: «Falta la ubicación»"]
    V3 --> NL
    V2 -- No --> U["ensureUserId"]
    U --> U1{"¿OK?"}
    U1 -- No --> U2(["🔴 RA-3.30"])
    U1 -- Sí --> F{"¿Hay foto?"}
    F -- Sí --> F1["Subir a offer-photos/uid/"]
    F1 --> F2{"¿OK?"}
    F2 -- No --> F3(["🔴 RA-3.28: «No pudimos subir la foto…»"])
    F2 -- Sí --> R
    F -- No --> R["RPC submit_offer"]
    R --> R1{"Respuesta del servidor"}
    R1 -- "invalid_product_name /<br/>invalid_price / price_outlier" --> E1["🔴 RA-3.18 a RA-3.20: alerta + error bajo el campo"]
    R1 -- duplicate_offer --> E2["🔴 RA-3.21: «Confírmala en vez de repetirla»"]
    R1 -- rate_limited --> E3["🔴 RA-3.22 / RA-3.23"]
    R1 -- store_not_found --> E4["🔴 RA-3.15: limpiar local y buscar de nuevo"]
    R1 -- out_of_area --> E5["🔴 RA-3.14: solo Gran Concepción"]
    R1 -- "Error sin hint" --> E6["🔴 RA-3.27: «Revisa tu conexión»"]
    E1 --> B
    E2 --> B
    E3 --> B
    E4 --> S1
    E5 --> B
    E6 --> P
    R1 -- "OK: uuid" --> OK["Reiniciar formulario<br/>refrescar locales y ofertas"]
    OK --> OK1(["🟢 «¡Oferta publicada!»<br/>Ver en el mapa / Reportar otra"])
```

---

## 5. Flujo 4 — Moderación comunitaria

### 5.1 Descripción

La calidad de la información se mantiene con la votación de la comunidad. Cada usuario puede emitir **un voto por oferta** (**👍 Confirmar** o **👎 Agotado/Error**), cambiarlo o retirarlo. A partir de los contadores, el sistema:

- Asigna **sellos de confianza** en el cliente (`offerTrust.ts`):
  - **✓ Verificada:** `confirmaciones ≥ 2` y `confirmaciones > reportes`.
  - **⚠ En revisión:** `reportes ≥ 1`, `reportes > confirmaciones` y la oferta aún no se oculta.
- **Oculta automáticamente** la oferta en el servidor (`offer_should_hide`) cuando `reportes ≥ 3` y `reportes − confirmaciones ≥ 2`. El ocultamiento es **reversible**.

### 5.2 Happy Path — Confirmar una oferta

**Precondiciones:** la oferta es visible y el usuario **no es su autor**.

| Paso | Actor | Acción | Resultado |
|---|---|---|---|
| HP-1 | Usuario | Toca **👍 Confirmar** en una tarjeta (feed o ficha de local) | Actualización optimista: el botón se resalta, el contador sube y los botones se deshabilitan mientras el voto está pendiente |
| HP-2 | Sistema | Llama a `set_offer_vote(p_offer_id, 'confirm')` | El servidor bloquea la fila, verifica la autoría, hace *upsert* en `offer_votes` y ajusta los contadores por delta |
| HP-3 | Sistema (servidor) | Recalcula `hidden_at` / `hidden_reason` | Sin cambios de visibilidad |
| HP-4 | Sistema | Recibe `{confirmations, reports}` y los marca como confirmados | Si se cumple la regla, el sello cambia a **✓ Verificada** |
| HP-5 | Sistema | Guarda el voto en `my-votes-v1` | El voto se ve al instante incluso sin conexión; en Perfil aumenta el contador **Votos** |

### 5.3 Happy Path — Auto-ocultamiento por reportes

| Paso | Actor | Acción | Resultado |
|---|---|---|---|
| HP-6 | Comunidad | Varios usuarios distintos tocan **👎 Agotado/Error** | Los contadores de reportes aumentan |
| HP-7 | Sistema (cliente) | Cuando `reportes > confirmaciones` | Sello **⚠ En revisión** |
| HP-8 | Usuario | Emite el reporte que hace que `reportes ≥ 3` y `reportes − confirmaciones ≥ 2` | `set_offer_vote` fija `hidden_at = now()` y `hidden_reason = 'community_reports'` |
| HP-9 | Sistema (cliente) | Detecta `shouldHideOffer(result)` | Alerta *«Oferta ocultada — Oferta ocultada por reportes de la comunidad. Gracias por avisar a tus vecinos.»* |
| HP-10 | Sistema (cliente) | `useIsOfferHidden` retira la oferta de las listas; refresca ofertas y locales | La oferta deja de aparecer en el feed, en la ficha y en los conteos y categorías de los marcadores |
| HP-11 | Sistema (servidor) | Las RPC `nearby_offers`, `nearby_stores`, `get_store_offers` y `find_nearby_stores` filtran `hidden_at IS NULL` | Ningún usuario ve la oferta |

### 5.4 Happy Path — Reaparición (reversión)

| Paso | Actor | Acción | Resultado |
|---|---|---|---|
| HP-12 | Usuario | Retira su reporte (toca de nuevo el botón activo) o llega una confirmación | `set_offer_vote` acepta votos sobre ofertas ocultas |
| HP-13 | Sistema (servidor) | La regla deja de cumplirse y `hidden_reason = 'community_reports'` | `hidden_at` y `hidden_reason` vuelven a `NULL` |
| HP-14 | Sistema | En la siguiente actualización | La oferta vuelve a aparecer |

### 5.5 Rutas alternativas

| ID | Condición | Comportamiento | Mensaje |
|---|---|---|---|
| RA-4.1 | **Intento de auto-voto** (el autor vota su propia oferta) | El servidor rechaza con `hint = 'cannot_vote_own_offer'`; el cliente **revierte** el voto y los contadores optimistas | **No se registró tu voto** — *«No puedes votar tu propia oferta.»* |
| RA-4.2 | **Sin conexión** al votar | Falla la llamada RPC; se revierten el voto y los contadores | **No se registró tu voto** — *«Ocurrió un error inesperado.»* o el mensaje del servidor |
| RA-4.3 | La oferta fue eliminada | `hint = 'not_found'`; se revierte el voto | *«Esta oferta ya no existe.»* |
| RA-4.4 | Voto sin sesión | `hint = 'not_authenticated'` | *«Debes iniciar sesión para votar.»* |
| RA-4.5 | Toques repetidos rápidos | Los botones se deshabilitan mientras el voto está pendiente; en el servidor, `SELECT … FOR UPDATE` serializa los votos concurrentes | — |
| RA-4.6 | Tocar el mismo botón activo | Se **retira** el voto (`p_vote = null`) | El contador baja |
| RA-4.7 | Tocar el botón contrario | Se **reemplaza** el voto (`ON CONFLICT DO UPDATE`) | Un contador baja y el otro sube |
| RA-4.8 | Oferta muy confirmada que recibe algunos reportes (p. ej., 5 👍 y 3 👎) | `reportes − confirmaciones < 2`: **no se oculta**; tampoco muestra «En revisión», porque `reportes ≤ confirmaciones` | Conserva el sello «✓ Verificada» |
| RA-4.9 | Modo *mock* (sin Supabase) | Los votos quedan solo en el dispositivo | — |

### 5.6 Diagrama de flujo

```mermaid
flowchart TD
    A(["🟢 Usuario toca 👍 Confirmar o 👎 Agotado/Error"]) --> B{"¿Mismo voto que el actual?"}
    B -- Sí --> B1["next = null<br/>retirar voto"]
    B -- No --> B2["next = confirm / report"]
    B1 --> C["Actualización optimista<br/>botón + contadores, pendiente"]
    B2 --> C
    C --> D{"¿Supabase configurado?"}
    D -- No --> D1(["🟡 RA-4.9: voto solo local"])
    D -- Sí --> E["RPC set_offer_vote"]
    E --> F{"Validación en el servidor"}
    F -- not_authenticated --> X
    F -- not_found --> X
    F -- cannot_vote_own_offer --> X
    F -- "Error de red" --> X["Revertir voto y contadores"]
    X --> X1(["🔴 RA-4.1 a RA-4.4: «No se registró tu voto»"])
    F -- OK --> G["FOR UPDATE → upsert/delete en offer_votes<br/>contadores por delta"]
    G --> H{"offer_should_hide<br/>reports ≥ 3 y reports − confirmations ≥ 2"}
    H -- Sí --> H1["hidden_at = coalesce(hidden_at, now)<br/>hidden_reason = community_reports"]
    H -- "No, y estaba oculta por reportes" --> H2["hidden_at = NULL<br/>reaparece"]
    H -- "No" --> H3["Sin cambios de visibilidad"]
    H1 --> I["Devuelve confirmations y reports"]
    H2 --> I
    H3 --> I
    I --> J{"Cliente: ¿shouldHideOffer?"}
    J -- Sí --> J1["Alerta «Oferta ocultada…»<br/>quitar de las listas + refrescar ofertas y locales"]
    J1 --> Z1(["🟢 Oferta oculta para toda la comunidad"])
    J -- No --> K{"Sello de confianza"}
    K -- "conf ≥ 2 y conf > rep" --> K1(["🟢 ✓ Verificada"])
    K -- "rep ≥ 1 y rep > conf" --> K2(["🟡 ⚠ En revisión"])
    K -- otro --> K3(["Sin sello"])
```

### 5.7 Tabla de decisión — Estado de una oferta según sus votos

| Confirmaciones (C) | Reportes (R) | ¿Oculta? `R ≥ 3 ∧ R − C ≥ 2` | Sello |
|---|---|---|---|
| 0 | 0 | No | Sin sello |
| 2 | 0 | No | ✓ Verificada |
| 2 | 2 | No | Sin sello |
| 0 | 1 | No | ⚠ En revisión |
| 1 | 2 | No | ⚠ En revisión |
| 0 | 2 | No | ⚠ En revisión |
| 1 | 3 | **Sí** | — (no visible) |
| 0 | 3 | **Sí** | — (no visible) |
| 2 | 3 | No (R − C = 1) | ⚠ En revisión |
| 5 | 3 | No | ✓ Verificada |
| 3 | 5 | **Sí** | — (no visible) |

---

## 6. Catálogo consolidado de excepciones

| Excepción | Origen | Detección | Rutas |
|---|---|---|---|
| Campos inválidos (producto o precio vacío, largo incorrecto) | Cliente + servidor | `validateProduct`, `validatePrice` / `invalid_product_name`, `invalid_price` | RA-3.1 a RA-3.7, RA-3.18, RA-3.19 |
| Precio fuera de rango ($50 a $500.000) | Cliente + servidor | `PRICE_MIN`, `PRICE_MAX` / `invalid_price` | RA-3.6, RA-3.19 |
| Precio atípico respecto de la zona | Servidor | Mediana de productos similares (`pg_trgm`, 30 km, 30 días) / `price_outlier` | RA-3.20 |
| Spam de caracteres (menos de 2 letras, 4 o más letras repetidas) | Cliente + servidor | Expresiones regulares en `offerValidation.ts` y `submit_offer` | RA-3.3, RA-3.4, RA-3.18 |
| Oferta duplicada | Servidor | Mismo local, producto y precio en ≤ 15 min / `duplicate_offer` | RA-3.21, RA-3.24 |
| Local duplicado | Servidor | Mismo nombre a ≤ 150 m → reutilización (no es un error) | RA-3.17 |
| *Rate limit* | Servidor | 5 en 10 min, 10 en 1 h / `rate_limited` | RA-3.22, RA-3.23 |
| Fuera del área de cobertura | Servidor | > 40 km del centro / `out_of_area` | RA-3.14 |
| Intento de auto-voto | Servidor | `offer_owner = auth.uid()` / `cannot_vote_own_offer` | RA-4.1 |
| Auto-ocultamiento por reportes | Servidor + cliente | `offer_should_hide` / `shouldHideOffer` | HP-8 a HP-14 (Flujo 4) |
| Permiso de ubicación denegado | Cliente | `PermissionStatus.DENIED`, `canAskAgain` | RA-2.1, RA-2.2, RA-2.4, RA-3.8, RA-3.10 |
| GPS sin señal | Cliente | Error de `watchPositionAsync` / `getCurrentPositionAsync` | RA-2.3, RA-3.9 |
| Permiso de cámara denegado | Cliente | `expo-image-picker` | RA-3.29 |
| Sin conexión | Cliente | Error de red en RPC o Storage | RA-1.1, RA-2.5, RA-2.6, RA-3.27, RA-3.28, RA-4.2 |
| Local o oferta inexistente | Servidor | `store_not_found` / `not_found` | RA-3.15, RA-4.3 |
| Sin sesión | Servidor | `not_authenticated` | RA-1.7, RA-4.4 |
| Errores de vinculación con Google | Supabase Auth | `identity_already_exists`, `provider_disabled`, etc. | RA-1.3 a RA-1.6 |

---

## 7. Trazabilidad flujo ↔ código

| Flujo | Cliente (`src/`) | Servidor (`supabase/migrations/`) |
|---|---|---|
| Autenticación | `lib/auth.ts`, `lib/supabase.ts`, `features/auth/googleAuth.ts`, `features/auth/useAuthUser.ts`, `app/auth-callback.tsx`, `features/profile/screens/ProfileScreen.tsx` | Supabase Auth (anónimo + Google); `not_authenticated` en todas las RPC de escritura |
| Exploración | `features/location/LocationProvider.tsx`, `features/map/screens/MapScreen.tsx`, `features/stores/StoresProvider.tsx`, `features/stores/screens/StoreScreen.tsx`, `features/offers/OffersProvider.tsx`, `features/offers/screens/OffersScreen.tsx`, `lib/directions.ts` | `nearby_offers`, `nearby_stores`, `get_store_offers` (`20261008000000_offer_moderation.sql`) |
| «Para ti» | `features/offers/recommendOffers.ts`, `features/preferences/PreferencesProvider.tsx`, `features/profile/components/InterestsCard.tsx` | `user_preferences`, `get_my_preferences`, `set_favorite_categories` (`20261007000000_user_preferences.sql`) |
| Publicación | `features/reports/screens/ReportScreen.tsx`, `features/reports/offerValidation.ts`, `features/reports/reportsApi.ts`, `features/reports/components/NearbyStorePicker.tsx`, `features/reports/hooks/useCurrentLocation.ts`, `features/reports/hooks/usePhotoPicker.ts`, `features/stores/hooks/useNearbyStoreSearch.ts` | `submit_offer` (`20261009000000_submit_offer_store_reuse.sql`), `find_nearby_stores`, bucket `offer-photos` |
| Moderación | `features/offers/OfferVotesProvider.tsx`, `features/offers/votesApi.ts`, `features/offers/offerTrust.ts`, `features/offers/components/VoteBar.tsx`, `features/offers/components/TrustBadge.tsx` | `offer_votes`, `set_offer_vote`, `offer_should_hide` (`20261008000000_offer_moderation.sql`) |
