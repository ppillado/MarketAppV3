# MarketMaps

**Prototipo de aplicación móvil colaborativa para geolocalizar y comparar ofertas de supermercados y almacenes de barrio.**

Proyecto de título del Área Informática, diciembre de 2026.
**Equipo:** Pablo Pillado, Cristian Gallegos y Nicolás Andrades.

---

## El problema

Los vecinos y consumidores del **Gran Concepción** no tienen una forma rápida de saber dónde está más barato un producto. Los precios de los supermercados cambian a diario, y los almacenes de barrio, que muchas veces son más convenientes, no publican sus precios en ninguna parte. Comparar significa recorrer locales o revisar varias aplicaciones: toma tiempo y se termina pagando de más.

## La solución

MarketMaps es una aplicación móvil donde **la comunidad reporta los precios reales** que ve en góndola. Cada oferta queda **geolocalizada en un mapa** y los demás vecinos la **validan con votos**:

- 🗺️ **Mapa de locales** con precios cercanos, agrupados (*clustering*) y filtrables por categoría.
- 🏷️ **Listado de ofertas** con búsqueda, orden por precio, distancia o fecha, y recomendaciones **«Para ti»** según tus intereses.
- ➕ **Reportar un precio** en segundos: producto, precio, categoría, local (existente o nuevo) y foto opcional de la etiqueta.
- 👍 **Moderación comunitaria**: confirmar o reportar ofertas, con sellos de confianza («Verificada», «En revisión») y **ocultamiento automático** de las ofertas falsas.
- 🛡️ **Controles antitroll en el servidor**: precios atípicos, duplicados, límite de publicaciones y área de cobertura.
- 🧭 **Cómo llegar** al local con Google Maps o Waze.
- 📶 **Modo sin conexión**: las últimas ofertas quedan guardadas en el celular.

---

## Arquitectura

Arquitectura **cliente–servidor *serverless***. La app móvil se comunica por HTTPS con **Supabase** (backend como servicio en la nube). Toda escritura pasa por **funciones del servidor (RPC)** que validan los datos antes de guardarlos, protegidas por ***Row Level Security*** (RLS).

```mermaid
flowchart LR
    subgraph Celular["📱 App móvil (Android)"]
        UI["React Native + Expo Router"]
        Cache[("Caché local<br/>expo-sqlite")]
        UI <--> Cache
    end

    subgraph Supabase["☁️ Supabase (nube)"]
        Auth["Auth<br/>anónimo + Google OAuth"]
        API["API REST / RPC<br/>(PostgREST)"]
        DB[("PostgreSQL<br/>+ PostGIS + pg_trgm<br/>RLS")]
        Storage["Storage<br/>fotos de etiquetas"]
        API --> DB
    end

    UI -- "HTTPS (supabase-js)" --> API
    UI -- "HTTPS" --> Auth
    UI -- "HTTPS" --> Storage
    UI -- "Maps SDK" --> GMaps["Google Maps"]
    UI -. "enlace" .-> Nav["Google Maps / Waze"]
    EAS["EAS Build (nube Expo)"] -. "genera el APK" .-> Celular
```

| Componente | Dónde se ejecuta | Responsabilidad |
|---|---|---|
| App móvil | Celular del usuario | Interfaz, validación inmediata de formularios, caché sin conexión |
| Supabase Auth | Nube | Sesión anónima automática y vinculación opcional con Google (OAuth PKCE) |
| API REST / RPC | Nube | Funciones `submit_offer`, `set_offer_vote`, `nearby_stores`, etc. |
| PostgreSQL + PostGIS | Nube | Persistencia, consultas por distancia, reglas de negocio y RLS |
| Storage | Nube | Fotos de las etiquetas de precio, en una carpeta por usuario |
| Google Maps | Nube (Google) | Mapa base en Android |
| EAS Build | Nube (Expo) | Compilación y firma del APK |

El detalle completo, con el diagrama entidad-relación, el diccionario de datos y las funciones RPC, está en el [Manual del programador](docs/entrega-final/02_manual_del_programador.md).

---

## Tecnologías

| Capa | Tecnología |
|---|---|
| App móvil | **Expo SDK 57**, **React Native 0.86**, React 19 (React Compiler), **TypeScript 6** en modo *strict* |
| Navegación | Expo Router (rutas basadas en archivos, tipadas) |
| Mapa | `react-native-maps` (Google Maps) + `supercluster` |
| Dispositivo | `expo-location`, `expo-image-picker`, `expo-sqlite` (caché), `expo-web-browser` (OAuth) |
| Backend | **Supabase**: Auth, PostgREST, Storage |
| Base de datos | **PostgreSQL** + **PostGIS** (geografía) + **pg_trgm** (similitud de texto) |
| Build y distribución | **EAS Build** (APK en la nube) |
| Calidad | Jest (`jest-expo`), ESLint (`eslint-config-expo`), `tsc --noEmit` |
| Control de versiones | Git + GitHub |

---

## Seguridad

| Medida | Implementación |
|---|---|
| Autenticación | Sesión anónima automática de Supabase Auth; vinculación opcional con Google (OAuth 2.0 + PKCE) |
| Autorización (RLS) | RLS en todas las tablas. Las ofertas y los locales son de lectura pública, pero **no tienen políticas de escritura**: la app no puede insertar, modificar ni borrar directamente |
| Datos privados | Votos y preferencias: cada usuario solo lee y modifica sus propias filas (`auth.uid() = user_id`) |
| Validación de entradas | Doble: en la app (retroalimentación inmediata) y en el servidor (`submit_offer`), que es la fuente de verdad |
| Antiabuso | 5 publicaciones cada 10 min y 10 por hora; duplicados en 15 min; precios atípicos (más de 3 veces la mediana de la zona); área de cobertura de 40 km; no se puede votar la oferta propia |
| Funciones del servidor | `SECURITY DEFINER` con `search_path` vacío; `execute` revocado a `anon` en las operaciones de escritura |
| Inyección SQL | Sin SQL construido en el cliente: solo llamadas parametrizadas a RPC |
| Archivos | Bucket con límite de tamaño y tipo MIME; cada usuario solo sube a su carpeta `<user_id>/` |
| Comunicaciones | HTTPS/TLS en todas las llamadas a Supabase |
| Secretos | Ninguna clave en el repositorio: se leen de `.env.local` (ignorado por Git) o de variables de entorno de EAS. Nunca se usa la clave `service_role` en la app |
| Manejo de errores | El servidor responde con códigos (`hint`) que la app traduce a mensajes en español, sin mostrar detalles internos |

---

## Cómo ejecutar el proyecto

### Requisitos

- [Node.js](https://nodejs.org/) LTS y Git.
- Un celular Android con la **build de desarrollo** de MarketMaps. La app usa módulos nativos (mapas), así que **Expo Go no basta**.
- Acceso al proyecto de Supabase (URL y clave publicable).

### 1. Clonar e instalar

```bash
git clone <url-del-repositorio>
cd MarketAppV3
npm install
```

### 2. Variables de entorno

Copia `.env.example` a `.env.local` y completa los valores:

```bash
EXPO_PUBLIC_SUPABASE_URL=https://<proyecto>.supabase.co
EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY=<clave publicable>
GOOGLE_MAPS_API_KEY=<clave de Maps SDK for Android>
```

- Las dos variables de Supabase son públicas por diseño: van dentro de la app, y el acceso lo controla RLS.
- `GOOGLE_MAPS_API_KEY` solo la usa [`app.config.ts`](app.config.ts) para la configuración nativa de Android. Debe estar **restringida** en Google Cloud al paquete `com.ppillado19.MarketAppV3` y a su huella SHA-1.
- Si no defines las variables de Supabase, la app funciona en **modo demostración** con datos locales de prueba.

### 3. Base de datos (solo la primera vez)

Aplica las migraciones de [`supabase/migrations/`](supabase/migrations/) en orden (Supabase CLI: `supabase db push`, o el editor SQL del panel). Para cargar datos de ejemplo, usa [`supabase/seed.sql`](supabase/seed.sql) o [`docs/entrega-final/05_verificar_y_poblar_bd.sql`](docs/entrega-final/05_verificar_y_poblar_bd.sql).

### 4. Iniciar la app

```bash
npx expo start
```

Escanea el código QR con la build de desarrollo instalada en el celular. El celular y el computador deben estar en la misma red; si no, usa `npx expo start --tunnel`.

### 5. Compilar el APK (EAS Build)

En EAS Build, `.env.local` no se sube porque está en `.gitignore`. Por eso las variables se definen una vez en EAS:

```bash
npx eas-cli@latest env:set --name GOOGLE_MAPS_API_KEY --value "<clave>" --environment preview --environment production --visibility sensitive
npx eas-cli@latest env:set --name EXPO_PUBLIC_SUPABASE_URL --value "<url>" --environment preview --environment production --visibility plaintext
npx eas-cli@latest env:set --name EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY --value "<clave>" --environment preview --environment production --visibility plaintext

npx eas-cli@latest build --profile preview --platform android   # APK instalable
```

### Verificación de calidad

```bash
npm test             # pruebas unitarias (Jest)
npx expo lint        # ESLint
npx tsc --noEmit     # chequeo de tipos de TypeScript
```

---

## Usuario de prueba

**No se necesitan credenciales.** Al abrir la app por primera vez, se crea automáticamente una **sesión anónima** en Supabase Auth, y con ella ya se puede publicar, votar y guardar intereses. Cada celular mantiene su propio usuario.

Opcionalmente, desde **Perfil → Vincular con Google** se puede asociar la sesión a una cuenta de Google para conservarla entre dispositivos.

> Para probar la moderación comunitaria (votos y ocultamiento) se necesitan **al menos 2 celulares**, porque nadie puede votar su propia oferta.

---

## Pruebas

- **Automatizadas:** 31 pruebas unitarias de las validaciones del formulario y de las reglas de confianza comunitaria ([`offerValidation.test.ts`](src/features/reports/__tests__/offerValidation.test.ts), [`offerTrust.test.ts`](src/features/offers/__tests__/offerTrust.test.ts)).
- **Integración, seguridad y dispositivo:** [Matriz de casos de prueba](docs/entrega-final/06_matriz_de_pruebas.md), con entradas inválidas, operaciones no autorizadas, errores de conexión, datos inexistentes y persistencia.

---

## Estructura del proyecto

```text
src/
├── app/            # Rutas de Expo Router (cada archivo es una pantalla)
├── features/       # Módulos funcionales: map, offers, reports, stores, profile, auth…
│   └── <módulo>/   #   screens/, components/, hooks/, *Api.ts (acceso a Supabase), *Provider.tsx
├── components/     # Componentes visuales compartidos
├── lib/            # Cliente de Supabase, autenticación, geografía, formato
├── constants/      # Tema y categorías
└── types/          # Tipos de dominio (Offer, Store, Coords)
supabase/
├── migrations/     # Esquema, RLS y funciones RPC (en orden cronológico)
└── seed.sql        # Datos de ejemplo
docs/               # Documentación del proyecto
```

---

## Documentación

| Documento | Contenido |
|---|---|
| [01 — Manual de usuario](docs/entrega-final/01_manual_de_usuario.md) | Uso de la app, pantalla por pantalla |
| [02 — Manual del programador](docs/entrega-final/02_manual_del_programador.md) | Arquitectura, modelo de datos, RLS y funciones RPC |
| [03 — Flujos y rutas alternativas](docs/entrega-final/03_flujo_de_recorrido_y_rutas_alternativas.md) | Caminos felices, errores y catálogo de excepciones |
| [04 — Requerimientos funcionales](docs/entrega-final/04_especificacion_requerimientos_funcionales.md) | 20 requerimientos (RF-01 a RF-20) con reglas de negocio |
| [05 — Verificar y poblar la BD](docs/entrega-final/05_verificar_y_poblar_bd.sql) | Script SQL de verificación y datos de ejemplo |
| [06 — Matriz de pruebas](docs/entrega-final/06_matriz_de_pruebas.md) | Casos de prueba y resultados |
| [Manual de instalación](docs/INSTALACION.md) | Guía paso a paso para colaboradores |

---

## Licencia

Ver [LICENSE](LICENSE).
