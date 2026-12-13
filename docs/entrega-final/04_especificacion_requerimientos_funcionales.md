# Especificación de Requerimientos Funcionales — MarketMaps

**Versión del documento:** 1.0
**Versión del prototipo:** 1.0.0 (Android, Expo SDK 57 + Supabase)
**Criterio de inclusión:** se especifican **solo** las funcionalidades implementadas y verificables en el código fuente del prototipo (`src/` y `supabase/migrations/`).

---

## Índice

1. [Introducción](#1-introducción)
2. [Actores del sistema](#2-actores-del-sistema)
3. [Tabla resumen de requerimientos](#3-tabla-resumen-de-requerimientos)
4. [Fichas detalladas](#4-fichas-detalladas)
5. [Matriz de trazabilidad](#5-matriz-de-trazabilidad)
6. [Funcionalidades fuera del alcance del prototipo](#6-funcionalidades-fuera-del-alcance-del-prototipo)

---

## 1. Introducción

### 1.1 Propósito

Este documento especifica los requerimientos funcionales (RF) de MarketMaps, una aplicación móvil colaborativa de reporte y consulta de precios para el Gran Concepción. Cada requerimiento indica su descripción, actor, entradas y salidas, reglas de negocio y un **alcance** explícito, que distingue lo que el prototipo incluye de lo que no incluye.

### 1.2 Convenciones

| Elemento | Convención |
|---|---|
| Identificador | `RF-NN`, correlativo |
| Prioridad | **Alta** (núcleo del producto), **Media** (complementa el núcleo), **Baja** (conveniencia) |
| Regla de negocio | `RN-NN.x`, numerada dentro de cada requerimiento |
| Mensajes | Entre comillas angulares y en cursiva: *«texto»*, tal como aparecen en la aplicación |
| Moneda | Pesos chilenos (CLP), números enteros |

### 1.3 Definiciones

| Término | Definición |
|---|---|
| **Oferta** | Registro de precio de un producto en un local, publicado por un usuario |
| **Oferta vigente** | Oferta con menos de 7 días de antigüedad y no oculta (`hidden_at IS NULL`) |
| **Local** | Comercio (supermercado, almacén, feria) con posición geográfica, que agrupa ofertas |
| **Categoría** | Una de 8 clasificaciones fijas: Abarrotes, Lácteos, Panadería, Bebidas, Frutas y Verduras, Carnes, Aseo, Otros |
| **Área de cobertura** | Círculo de 40 km de radio con centro en (-36.8201, -73.0444), Concepción |

---

## 2. Actores del sistema

| Actor | Descripción | Requerimientos en que participa |
|---|---|---|
| **Usuario invitado** | Persona que usa la aplicación con una cuenta anónima creada automáticamente | Todos excepto los exclusivos de cuenta vinculada |
| **Usuario vinculado** | Usuario invitado que asoció su cuenta a Google | Los mismos que el invitado; además, conserva sus datos entre dispositivos |
| **Comunidad** | Conjunto de usuarios que valida las ofertas de otros mediante votos | RF-14, RF-15, RF-16 |
| **Sistema** | Aplicación móvil y backend Supabase (Auth, PostgreSQL, Storage) | Todos (procesos automáticos) |
| **Servicios externos** | Google (OAuth), Google Maps / Waze (navegación), GPS del dispositivo | RF-02, RF-03, RF-17, RF-18 |

---

## 3. Tabla resumen de requerimientos

| ID | Nombre | Módulo | Actor principal | Prioridad |
|---|---|---|---|---|
| RF-01 | Creación automática de sesión anónima | Autenticación | Sistema | Alta |
| RF-02 | Vinculación de cuenta con Google | Autenticación | Usuario invitado | Media |
| RF-03 | Visualización de locales en el mapa | Mapa | Usuario | Alta |
| RF-04 | Filtro de locales por categoría en el mapa | Mapa | Usuario | Media |
| RF-05 | Consulta de la ficha de local | Locales | Usuario | Alta |
| RF-06 | Listado y búsqueda de ofertas | Ofertas | Usuario | Alta |
| RF-07 | Ordenamiento y filtro por categoría del listado | Ofertas | Usuario | Media |
| RF-08 | Recomendaciones personalizadas «Para ti» | Recomendaciones | Usuario / Sistema | Media |
| RF-09 | Gestión de categorías de interés | Perfil | Usuario | Media |
| RF-10 | Publicación de oferta | Reportes | Usuario | Alta |
| RF-11 | Selección, reutilización o creación de local | Reportes / Locales | Usuario / Sistema | Alta |
| RF-12 | Adjuntar foto de la etiqueta de precio | Reportes | Usuario | Baja |
| RF-13 | Controles antiabuso en la publicación | Moderación | Sistema | Alta |
| RF-14 | Votación comunitaria de ofertas | Moderación | Usuario / Comunidad | Alta |
| RF-15 | Sellos de confianza | Moderación | Sistema | Media |
| RF-16 | Ocultamiento automático por reportes | Moderación | Sistema | Alta |
| RF-17 | Navegación hacia el local | Navegación | Usuario | Baja |
| RF-18 | Gestión del permiso de ubicación | Ubicación | Usuario / Sistema | Alta |
| RF-19 | Funcionamiento sin conexión (caché local) | Transversal | Sistema | Media |
| RF-20 | Perfil y estadísticas personales | Perfil | Usuario | Baja |

---

## 4. Fichas detalladas

### RF-01 — Creación automática de sesión anónima

| Campo | Detalle |
|---|---|
| **Módulo** | Autenticación |
| **Prioridad** | Alta |
| **Actor** | Sistema (en nombre del Usuario invitado) |
| **Descripción** | El sistema identifica a cada dispositivo con una cuenta anónima de Supabase, creada automáticamente la primera vez que el usuario realiza una operación de escritura, sin pedir datos personales ni registro. |
| **Precondiciones** | Supabase configurado; «Allow anonymous sign-ins» habilitado en el proyecto |
| **Disparador** | Primera publicación, voto, guardado de intereses o vinculación con Google |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Ninguna del usuario. Sesión persistida (si existe) | `user.id` (UUID) de la sesión; sesión guardada en `expo-sqlite/kv-store` |

**Reglas de negocio**

- **RN-01.1** Si existe una sesión guardada, se reutiliza; si no, se ejecuta `signInAnonymously()`.
- **RN-01.2** La sesión se persiste y se renueva automáticamente (`persistSession`, `autoRefreshToken`).
- **RN-01.3** Las lecturas públicas (mapa, ofertas, locales) no requieren sesión.
- **RN-01.4** Si no puede crearse la sesión, la operación se cancela con *«No pudimos identificar tu dispositivo. Revisa tu conexión e inténtalo de nuevo.»*
- **RN-01.5** Las RPC de escritura rechazan las llamadas sin sesión (`not_authenticated`).

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Cuenta anónima por dispositivo, transparente para el usuario | Registro con correo y contraseña |
| Persistencia de la sesión entre aperturas de la aplicación | Pantalla de inicio o cierre de sesión |
| Identificación del autor de ofertas y votos | Recuperación de la cuenta anónima tras desinstalar (sin RF-02) |
| | Gestión de perfil público, *nickname* o avatar |

---

### RF-02 — Vinculación de cuenta con Google

| Campo | Detalle |
|---|---|
| **Módulo** | Autenticación |
| **Prioridad** | Media |
| **Actor** | Usuario invitado; Servicio externo (Google) |
| **Descripción** | El usuario puede asociar su cuenta anónima a una cuenta de Google desde Perfil, conservando el mismo identificador y, por lo tanto, sus ofertas, votos y preferencias. |
| **Precondiciones** | Proveedor Google habilitado en Supabase, «Allow manual linking» activo y `marketappv3://**` en las URLs de redirección permitidas |
| **Disparador** | El usuario toca el botón de vinculación en Perfil |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Selección y autorización de la cuenta en la pantalla de Google | Sesión actualizada con la identidad de Google; mensaje *«¡Cuenta vinculada!…»*; Perfil con nombre y «Cuenta Google» |

**Reglas de negocio**

- **RN-02.1** Se usa `linkIdentity` con flujo **OAuth PKCE** y retorno a `marketappv3://auth-callback`.
- **RN-02.2** El `user.id` no cambia; todos los datos previos se conservan.
- **RN-02.3** Si la cuenta de Google ya pertenece a otro usuario: *«Esa cuenta de Google ya está vinculada a otro usuario de MarketMaps.»*
- **RN-02.4** Si el proveedor no está habilitado: *«El inicio con Google todavía no está habilitado en el servidor.»*
- **RN-02.5** La cancelación por parte del usuario no muestra error ni modifica la cuenta.
- **RN-02.6** Solo se usan el nombre y el correo de la cuenta de Google.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Vinculación de Google a la cuenta anónima existente | Otros proveedores (Apple, Facebook, correo) |
| Indicador visual de cuenta protegida | Desvinculación de la cuenta de Google |
| Manejo de cancelación y de errores conocidos | Inicio de sesión con Google en un dispositivo nuevo desde la UI (no hay pantalla de login) |
| | Fusión de dos cuentas existentes |

---

### RF-03 — Visualización de locales en el mapa

| Campo | Detalle |
|---|---|
| **Módulo** | Mapa |
| **Prioridad** | Alta |
| **Actor** | Usuario |
| **Descripción** | La pantalla principal muestra un mapa (Google Maps) con un marcador por cada local que tiene ofertas vigentes, indicando la cantidad de ofertas. Los marcadores cercanos se agrupan (*clusters*) según el nivel de zoom. |
| **Precondiciones** | Ninguna (sin ubicación se muestra la región por defecto) |
| **Disparador** | Apertura de la aplicación o de la pestaña **Mapa** |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Región visible del mapa; posición del usuario (opcional); locales de `nearby_stores` (o del caché) | Marcadores de locales con su conteo de ofertas; *clusters* con el total; punto de posición del usuario |

**Reglas de negocio**

- **RN-03.1** Solo se muestran locales con **al menos una oferta vigente** (< 7 días, no oculta).
- **RN-03.2** La consulta abarca 40 km alrededor del centro del Gran Concepción (tope del servidor: 50 km; máximo 1.000 locales).
- **RN-03.3** Región inicial: Gran Concepción (-36.8201, -73.0444). La primera vez que se obtiene la posición del usuario, el mapa se centra en ella (≈ 4 km de ancho); después, el usuario controla la cámara.
- **RN-03.4** El botón «Centrar en mi ubicación» solo se muestra con el permiso concedido.
- **RN-03.5** Tocar un *cluster* acerca el mapa; tocar un local abre su ficha (RF-05).

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Un marcador por local con su conteo de ofertas | Marcadores individuales por oferta |
| Agrupación de marcadores (*supercluster*) | Búsqueda de texto sobre el mapa |
| Centrado en el usuario y botón de recentrar | Mapas sin conexión (las teselas requieren red) |
| | Rutas dibujadas dentro del mapa |
| | Cobertura fuera del Gran Concepción |

---

### RF-04 — Filtro de locales por categoría en el mapa

| Campo | Detalle |
|---|---|
| **Módulo** | Mapa |
| **Prioridad** | Media |
| **Actor** | Usuario |
| **Descripción** | El usuario puede limitar los marcadores del mapa a los locales que tienen ofertas vigentes de una categoría, mediante una barra de chips flotante. |
| **Precondiciones** | Locales cargados (de la red o del caché) |
| **Disparador** | El usuario toca un chip de categoría |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Categoría seleccionada o «Todas» | Subconjunto de marcadores; aviso si no hay resultados |

**Reglas de negocio**

- **RN-04.1** Un local se muestra si su arreglo `categories` (categorías distintas de sus ofertas vigentes) contiene la categoría elegida.
- **RN-04.2** El filtro se aplica en el dispositivo, sin consultar al servidor; funciona también sin conexión.
- **RN-04.3** La ficha de local se abre con el mismo filtro activo (RF-05).
- **RN-04.4** Sin coincidencias: *«No hay locales con ofertas vigentes de [categoría].»*

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Selección de una categoría o «Todas» | Selección simultánea de varias categorías |
| Propagación del filtro a la ficha de local | Filtros por rango de precio o por distancia |

---

### RF-05 — Consulta de la ficha de local

| Campo | Detalle |
|---|---|
| **Módulo** | Locales |
| **Prioridad** | Alta |
| **Actor** | Usuario |
| **Descripción** | Al seleccionar un local, se presenta una hoja inferior con su nombre, dirección, distancia, cantidad de ofertas vigentes, las acciones «+ Agregar oferta aquí» e «Ir», un filtro por categoría y el listado de sus ofertas con votación. |
| **Precondiciones** | El local está en la lista de locales cargados |
| **Disparador** | El usuario toca el marcador del local |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| `id` del local; categoría heredada (opcional) | Datos del local y ofertas de `get_store_offers` (producto, precio, foto, categoría, antigüedad, contadores, voto propio) |

**Reglas de negocio**

- **RN-05.1** Se listan solo las ofertas vigentes del local, de la más reciente a la más antigua (máximo 500).
- **RN-05.2** El filtro de categorías solo muestra las categorías que el local tiene, y aparece solo si hay más de una o si hay un filtro heredado.
- **RN-05.3** «+ Agregar oferta aquí» cierra la hoja y abre **Reportar** con el local preseleccionado (RF-11).
- **RN-05.4** Las ofertas ocultadas por el voto del usuario desaparecen de inmediato (RF-16).
- **RN-05.5** Si el local ya no está en la lista: *«Este local ya no está disponible…»*. Si hay error de red: *«No pudimos cargar las ofertas…»* con **Reintentar**.
- **RN-05.6** La distancia se muestra solo si se conoce la posición del usuario.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Hoja nativa con dos alturas (60 % y pantalla completa) | Edición de los datos del local (nombre, dirección, posición) |
| Ofertas del local con votación y sello de confianza | Horarios, teléfono o fotos del local |
| Acceso directo a publicar en ese local | Historial de precios del local |
| Navegación hacia el local | Reseñas o calificaciones del local |

---

### RF-06 — Listado y búsqueda de ofertas

| Campo | Detalle |
|---|---|
| **Módulo** | Ofertas |
| **Prioridad** | Alta |
| **Actor** | Usuario |
| **Descripción** | La pestaña **Ofertas** presenta las ofertas vigentes del Gran Concepción como tarjetas y permite buscarlas por nombre de producto. |
| **Precondiciones** | Ninguna |
| **Disparador** | Apertura de la pestaña **Ofertas**; escritura en «Buscar producto» |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Texto de búsqueda; ofertas de `nearby_offers` (o del caché); posición del usuario (opcional) | Tarjetas con producto, antigüedad, categoría, sello, precio, foto, local, distancia, botón «Ir» y votación |

**Reglas de negocio**

- **RN-06.1** Se consultan las ofertas a menos de 30 km del centro del Gran Concepción, con menos de 7 días y no ocultas (máximo 500).
- **RN-06.2** La búsqueda es por subcadena e ignora mayúsculas y tildes (`normalizeText`).
- **RN-06.3** El precio se muestra con separador de miles (`$1.990`); la antigüedad, como «hace N min / h / d».
- **RN-06.4** Deslizar hacia abajo fuerza la actualización desde el servidor.
- **RN-06.5** Lista vacía: *«Aún no hay ofertas cerca…»* sin filtros, o *«Sin resultados…»* con filtros.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Búsqueda local, instantánea, sin tildes ni mayúsculas | Búsqueda en el servidor o por código de barras |
| Actualización manual (*pull-to-refresh*) | Paginación o *scroll* infinito |
| Distancia a cada oferta | Comparador de precios entre locales |
| | Detalle individual de la oferta en otra pantalla |
| | Ofertas con más de 7 días (historial) |

---

### RF-07 — Ordenamiento y filtro por categoría del listado

| Campo | Detalle |
|---|---|
| **Módulo** | Ofertas |
| **Prioridad** | Media |
| **Actor** | Usuario |
| **Descripción** | El usuario puede ordenar el listado por **Más recientes**, **Menor precio**, **Más cercano** o **★ Para ti**, y filtrarlo por una categoría. Ambas opciones se combinan con la búsqueda. |
| **Precondiciones** | Listado cargado |
| **Disparador** | Selección de una opción de orden o de un chip de categoría |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Criterio de orden; categoría o «Todas» | Listado filtrado y reordenado |

**Reglas de negocio**

- **RN-07.1** Orden por defecto: **Más recientes** (`created_at` descendente).
- **RN-07.2** **Menor precio**: precio ascendente; en caso de empate, la más reciente.
- **RN-07.3** **Más cercano**: distancia ascendente; **deshabilitado sin ubicación**. Si estaba elegido y se pierde la ubicación, se usa «Más recientes».
- **RN-07.4** **★ Para ti**: según RF-08.
- **RN-07.5** El filtro de categoría compara exactamente con `offer.category`.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Cuatro criterios de orden excluyentes | Orden por cantidad de votos de forma independiente |
| Una categoría a la vez | Filtros por local, rango de precio o fecha |
| | Recordar el orden elegido entre sesiones |

---

### RF-08 — Recomendaciones personalizadas «Para ti»

| Campo | Detalle |
|---|---|
| **Módulo** | Recomendaciones |
| **Prioridad** | Media |
| **Actor** | Usuario; Sistema |
| **Descripción** | El orden **★ Para ti** calcula en el dispositivo un puntaje de relevancia por oferta, que combina las categorías de interés del usuario, la cercanía, la frescura y la confianza comunitaria. Las ofertas de categorías favoritas se marcan con «★ Para ti». |
| **Precondiciones** | Listado cargado. Las categorías de interés son opcionales (RF-09) |
| **Disparador** | El usuario selecciona **★ Para ti** |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Ofertas (con distancia), categorías favoritas en orden de prioridad y hora actual | Listado ordenado por puntaje descendente; etiqueta «★ Para ti»; aviso para elegir intereses si no hay |

**Reglas de negocio**

- **RN-08.1** Puntaje = afinidad + 0,25·proximidad + 0,15·frescura + 0,10·confianza.
- **RN-08.2** Afinidad = 0,45 + 0,05·(1 − índice/nº de favoritos) si la categoría es favorita; 0 en otro caso.
- **RN-08.3** Proximidad = 1 / (1 + distancia/2.000 m); vale 0,5 si no hay ubicación.
- **RN-08.4** Frescura = 1 − antigüedad/7 días, acotada entre 0 y 1.
- **RN-08.5** Confianza = (confirmaciones − reportes) / (confirmaciones + reportes + 2).
- **RN-08.6** Empates: la oferta más reciente primero.
- **RN-08.7** Sin intereses, el orden sigue funcionando con proximidad, frescura y confianza, y se muestra *«Elige tus intereses para personalizar "Para ti"»* con el botón **Elegir intereses**.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Ranking determinista, calculado en el dispositivo y explicable | Aprendizaje automático o historial de navegación |
| Uso de intereses explícitos del usuario | Notificaciones *push* de ofertas recomendadas |
| Funcionamiento sin conexión sobre el caché | Recomendaciones de locales o de productos específicos |
| | Ajuste de pesos por parte del usuario |

---

### RF-09 — Gestión de categorías de interés

| Campo | Detalle |
|---|---|
| **Módulo** | Perfil |
| **Prioridad** | Media |
| **Actor** | Usuario |
| **Descripción** | En **Perfil → Tus intereses**, el usuario marca o desmarca categorías favoritas, que se guardan automáticamente en su cuenta y alimentan RF-08. |
| **Precondiciones** | Sesión (se crea automáticamente, RF-01) |
| **Disparador** | Toque en una categoría o en **Limpiar** |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Categoría tocada / limpiar todo | Lista de favoritos guardada; estado «Guardando…», «N seleccionadas» o «Ninguna seleccionada»; error si corresponde |

**Reglas de negocio**

- **RN-09.1** Las nuevas selecciones se agregan al final; el orden de selección define la prioridad.
- **RN-09.2** El guardado es optimista; si falla, se restaura el último valor confirmado y se muestra el error.
- **RN-09.3** El servidor (`set_favorite_categories`) normaliza los valores (minúsculas, sin espacios ni duplicados), valida los slugs (`invalid_category`) y hace *upsert* en `user_preferences`.
- **RN-09.4** Cada usuario solo puede leer y modificar sus propias preferencias (RLS).
- **RN-09.5** Las preferencias se guardan en caché local y se sincronizan con el servidor al iniciar sesión.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Selección múltiple de las 8 categorías | Categorías personalizadas creadas por el usuario |
| Guardado automático y sincronización entre dispositivos (con RF-02) | Preferencias de productos o locales específicos |
| Botón para limpiar todo | Otras preferencias (radio, notificaciones, idioma) |

---

### RF-10 — Publicación de oferta

| Campo | Detalle |
|---|---|
| **Módulo** | Reportes |
| **Prioridad** | Alta |
| **Actor** | Usuario |
| **Descripción** | El usuario publica el precio de un producto completando producto, categoría, precio y local (y una foto opcional). El sistema valida los datos en el dispositivo y en el servidor antes de registrar la oferta. |
| **Precondiciones** | Conexión; sesión (RF-01); ubicación dentro del área de cobertura |
| **Disparador** | El usuario presiona **Publicar Oferta** |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Producto (texto), categoría (una de 8, por defecto «Otros»), precio (entero CLP), local (RF-11), foto (RF-12, opcional) | Oferta registrada (UUID); mensaje *«¡Oferta publicada!…»* con las opciones **Ver en el mapa** / **Reportar otra**; formulario reiniciado; mapa y listado actualizados |

**Reglas de negocio**

- **RN-10.1** **Producto:** espacios normalizados; 2 a 80 caracteres; al menos 2 letras (incluidas las acentuadas y la ñ); sin 4 o más letras iguales consecutivas (los dígitos se permiten).
- **RN-10.2** **Precio:** solo dígitos (máximo 6 en la entrada); entre **$50** y **$500.000**.
- **RN-10.3** **Categoría:** una de `abarrotes`, `lacteos`, `panaderia`, `bebidas`, `frutas_verduras`, `carnes`, `aseo`, `otros`; si viene vacía, se usa `otros`.
- **RN-10.4** El botón se habilita solo cuando producto, precio (> 0) y local están completos, y se deshabilita mientras se publica.
- **RN-10.5** Los errores del cliente se muestran bajo el campo al salir de él o al intentar publicar; en ese caso no se envía nada.
- **RN-10.6** Los errores del servidor se muestran en una alerta («No se pudo publicar») y, si corresponden a un campo, también bajo ese campo. Los datos ingresados se conservan.
- **RN-10.7** La inserción ocurre exclusivamente mediante la RPC `submit_offer` (sin acceso directo a la tabla).

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Publicación con validación en dos niveles | Edición o eliminación de una oferta publicada |
| Asociación obligatoria a un local | Ofertas con fecha de vencimiento o precio promocional «antes/ahora» |
| Mensajes de error específicos por campo | Unidades de medida estructuradas (se incluyen en el texto del producto) |
| | Publicación sin conexión con envío diferido |
| | Escaneo de código de barras u OCR de la etiqueta |

---

### RF-11 — Selección, reutilización o creación de local

| Campo | Detalle |
|---|---|
| **Módulo** | Reportes / Locales |
| **Prioridad** | Alta |
| **Actor** | Usuario; Sistema |
| **Descripción** | Al publicar, el sistema propone los locales registrados a menos de 200 m. El usuario elige uno o crea un local nuevo con nombre, ubicación GPS y dirección opcional. El servidor evita duplicados reutilizando un local con el mismo nombre a menos de 150 m. |
| **Precondiciones** | Para proponer locales y crear uno nuevo: ubicación disponible |
| **Disparador** | Apertura del formulario **Reportar**, o «+ Agregar oferta aquí» (RF-05) |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Posición actual; local elegido, o nombre, coordenadas y dirección del local nuevo | Lista de locales cercanos (nombre, distancia, nº de ofertas, dirección); local asociado a la oferta; local nuevo creado si corresponde |

**Reglas de negocio**

- **RN-11.1** `find_nearby_stores` devuelve hasta 50 locales a menos de 200 m (tope de 2.000 m), **incluidos los que no tienen ofertas vigentes**, ordenados por distancia.
- **RN-11.2** Si no hay ubicación, la búsqueda falla o no hay resultados, se selecciona automáticamente **«+ Crear nuevo local»**.
- **RN-11.3** Con un local existente, la oferta **hereda su nombre y su ubicación** (se ignoran los datos de local enviados).
- **RN-11.4** El local nuevo requiere nombre (1 a 80 caracteres) y coordenadas (*«Falta la ubicación…»*); la dirección es opcional (hasta 160 caracteres) y se sugiere mediante geocodificación inversa.
- **RN-11.5** Si ya existe un local con el **mismo nombre** (sin distinguir mayúsculas y con espacios normalizados) **a menos de 150 m**, se reutiliza en lugar de crear otro.
- **RN-11.6** El local nuevo se crea en la misma transacción que la oferta y solo si todas las validaciones pasan.
- **RN-11.7** Si el local elegido ya no existe (`store_not_found`), se limpia la selección y se vuelve a buscar.
- **RN-11.8** El local debe estar dentro del área de cobertura (`out_of_area`).

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Sugerencia de locales cercanos (200 m) | Búsqueda de locales por nombre o dirección |
| Creación de local con GPS y dirección sugerida | Selección de la posición moviendo un pin en el mapa |
| Deduplicación por nombre y proximidad (150 m) | Fusión manual de locales duplicados |
| | Catálogo precargado de cadenas de supermercados |

---

### RF-12 — Adjuntar foto de la etiqueta de precio

| Campo | Detalle |
|---|---|
| **Módulo** | Reportes |
| **Prioridad** | Baja |
| **Actor** | Usuario |
| **Descripción** | El usuario puede adjuntar opcionalmente una foto de la etiqueta, tomada con la cámara o elegida de la galería, que se muestra en las tarjetas de la oferta. |
| **Precondiciones** | Permiso de cámara o de fotos (solo si se usa) |
| **Disparador** | Toque en «Tomar o seleccionar foto» |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Imagen de la cámara o la galería | Vista previa con **Cambiar** / **Quitar**; imagen subida a `offer-photos/<uid>/…jpg`; URL pública en `offers.photo_url` |

**Reglas de negocio**

- **RN-12.1** Solo imágenes; se permite recortar (`allowsEditing`) y se comprimen con calidad 0,6.
- **RN-12.2** Bucket `offer-photos`: lectura pública; máximo 5 MB; tipos JPEG, PNG o WebP.
- **RN-12.3** El usuario solo puede subir archivos a su propia carpeta (`<auth.uid()>/`); el servidor rechaza URLs de otra carpeta (`invalid_photo`).
- **RN-12.4** La foto se sube antes de llamar a `submit_offer`. Si la subida falla: *«No pudimos subir la foto. Inténtalo de nuevo o publícala sin foto.»*
- **RN-12.5** Con el permiso de cámara denegado se ofrece **Abrir Ajustes**.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Una foto por oferta, desde la cámara o la galería | Varias fotos por oferta |
| Recorte y compresión | Reconocimiento automático del precio (OCR) |
| Visualización en miniatura en las tarjetas | Moderación automática del contenido de la imagen |
| | Eliminación de fotos huérfanas si la publicación falla después de subirlas |

---

### RF-13 — Controles antiabuso en la publicación

| Campo | Detalle |
|---|---|
| **Módulo** | Moderación |
| **Prioridad** | Alta |
| **Actor** | Sistema |
| **Descripción** | La función `submit_offer` aplica controles automáticos contra contenido basura, abuso de volumen, duplicados y precios atípicos antes de registrar una oferta. |
| **Precondiciones** | Se invocó `submit_offer` (RF-10) |
| **Disparador** | Cada intento de publicación |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Datos de la oferta; historial de ofertas del usuario, del local y de la zona | Aceptación, o rechazo con código (`hint`) y mensaje en español |

**Reglas de negocio**

| ID | Control | Condición de rechazo | `hint` | Mensaje |
|---|---|---|---|---|
| RN-13.1 | Spam de caracteres | Menos de 2 letras o una letra repetida 4 o más veces seguidas | `invalid_product_name` | *«Escribe un nombre de producto real…»* |
| RN-13.2 | Rango de precio | < 50 o > 500.000 | `invalid_price` | *«El precio debe estar entre $50 y $500.000.»* |
| RN-13.3 | Área de cobertura | > 40 km del centro de Concepción | `out_of_area` | *«Por ahora MarketMaps solo funciona en el Gran Concepción.»* |
| RN-13.4 | Ráfaga | ≥ 5 ofertas propias en 10 minutos | `rate_limited` | *«Estás publicando muy rápido…»* |
| RN-13.5 | Límite horario | ≥ 10 ofertas propias en 1 hora | `rate_limited` | *«Llegaste al límite de 10 ofertas por hora…»* |
| RN-13.6 | Duplicado | Mismo producto (sin distinguir mayúsculas) y mismo precio en el mismo local, visible, en los últimos 15 minutos, publicado por **cualquier** usuario | `duplicate_offer` | *«…Confírmala en vez de repetirla.»* |
| RN-13.7 | Precio atípico | Con ≥ 3 ofertas similares (similitud trigram > 0,5) visibles a menos de 30 km en 30 días: precio > 3× la mediana o < mediana/3 | `price_outlier` | *«Ese precio se aleja mucho de lo que reportan tus vecinos (cerca de $X)…»* |
| RN-13.8 | Concurrencia | Los envíos simultáneos de un mismo usuario se serializan con un *lock* transaccional (`pg_advisory_xact_lock`) | — | — (evita que un doble toque eluda RN-13.4 a RN-13.6) |

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Validaciones automáticas en el servidor, imposibles de eludir desde el cliente | Lista negra de palabras ofensivas |
| Límite de publicaciones por usuario | Bloqueo o suspensión de usuarios |
| Detección de duplicados y de precios atípicos | Moderación humana previa a la publicación |
| | Límite por dispositivo o por IP (el límite es por usuario) |

---

### RF-14 — Votación comunitaria de ofertas

| Campo | Detalle |
|---|---|
| **Módulo** | Moderación |
| **Prioridad** | Alta |
| **Actor** | Usuario; Comunidad |
| **Descripción** | Cada oferta presenta los botones **👍 Confirmar** (precio vigente) y **👎 Agotado/Error**. El usuario emite un voto por oferta, que puede cambiar o retirar. Los contadores se actualizan de inmediato. |
| **Precondiciones** | Sesión (RF-01); el usuario no es el autor de la oferta |
| **Disparador** | Toque en uno de los botones de voto |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Oferta; voto (`confirm`, `report` o retiro) | Contadores actualizados; botón resaltado; voto guardado en `offer_votes` y en el caché local |

**Reglas de negocio**

- **RN-14.1** **Un voto por usuario y oferta** (PK `offer_id, user_id`).
- **RN-14.2** Tocar el voto activo lo retira; tocar el otro botón lo reemplaza.
- **RN-14.3** **Prohibido el auto-voto:** el autor no puede votar su oferta (`cannot_vote_own_offer`, *«No puedes votar tu propia oferta.»*).
- **RN-14.4** La actualización es optimista; si el servidor rechaza el voto o falla la red, se revierte y se muestra *«No se registró tu voto»*.
- **RN-14.5** Los botones se deshabilitan mientras el voto está pendiente; el servidor bloquea la fila (`FOR UPDATE`) para procesar los votos concurrentes de uno en uno.
- **RN-14.6** Los contadores `confirmations` y `reports` se ajustan por delta y nunca bajan de 0.
- **RN-14.7** Las escrituras solo pasan por `set_offer_vote`; el usuario solo puede leer sus propios votos (RLS).
- **RN-14.8** Se aceptan votos sobre ofertas ocultas, lo que permite revertir el ocultamiento (RF-16).

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Confirmar, reportar, cambiar y retirar el voto | Comentarios o motivo detallado del reporte |
| Bloqueo del auto-voto | Votos ponderados por reputación del usuario |
| Sincronización del voto propio entre dispositivos (con RF-02) | Ver quién votó |
| | Proponer un precio corregido al reportar |

---

### RF-15 — Sellos de confianza

| Campo | Detalle |
|---|---|
| **Módulo** | Moderación |
| **Prioridad** | Media |
| **Actor** | Sistema |
| **Descripción** | Cada oferta muestra un sello según el balance de sus votos: **✓ Verificada** o **⚠ En revisión**. El sello se actualiza en cuanto el usuario vota. |
| **Precondiciones** | Oferta visible |
| **Disparador** | Renderizado de la tarjeta; cambio en los contadores |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Confirmaciones (C) y reportes (R) vigentes, incluido el voto propio | Sello «✓ Verificada», «⚠ En revisión» o ningún sello |

**Reglas de negocio**

- **RN-15.1** **✓ Verificada** ⇔ C ≥ 2 ∧ C > R.
- **RN-15.2** **⚠ En revisión** ⇔ R ≥ 1 ∧ R > C ∧ la oferta no cumple la regla de ocultamiento (RF-16).
- **RN-15.3** En cualquier otro caso no se muestra sello.
- **RN-15.4** Se calcula en el cliente con los contadores más recientes (respuesta del voto o lista del servidor, la que sea más nueva).
- **RN-15.5** Ambos sellos tienen una etiqueta de accesibilidad descriptiva.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Dos sellos calculados a partir de los votos | Sello por cuenta verificada (Google) del autor |
| Actualización inmediata tras votar | Reputación acumulada del autor |
| Sello en el feed y en la ficha de local | Filtro u orden «solo verificadas» |

---

### RF-16 — Ocultamiento automático por reportes

| Campo | Detalle |
|---|---|
| **Módulo** | Moderación |
| **Prioridad** | Alta |
| **Actor** | Sistema (a partir de los votos de la Comunidad) |
| **Descripción** | Cuando una oferta acumula suficientes reportes frente a sus confirmaciones, el servidor la oculta automáticamente de todas las consultas. El ocultamiento se revierte si los votos cambian y la condición deja de cumplirse. |
| **Precondiciones** | Voto registrado mediante `set_offer_vote` (RF-14) |
| **Disparador** | Cada cambio de voto sobre la oferta |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Contadores C y R tras el voto | `offers.hidden_at` / `hidden_reason` actualizados; alerta *«Oferta ocultada por reportes de la comunidad…»* al votante; oferta retirada de las listas y de los conteos de los marcadores |

**Reglas de negocio**

- **RN-16.1** **Regla de ocultamiento** (`offer_should_hide`): R ≥ 3 ∧ R − C ≥ 2.
- **RN-16.2** Al cumplirse: `hidden_at = now()` (se conserva el valor original si ya estaba oculta) y `hidden_reason = 'community_reports'`.
- **RN-16.3** Al dejar de cumplirse, y solo si el motivo es `community_reports`, ambos campos vuelven a `NULL`.
- **RN-16.4** `nearby_offers`, `nearby_stores`, `get_store_offers` y `find_nearby_stores` excluyen las ofertas ocultas, por lo que los conteos y las categorías de los locales siempre coinciden con las ofertas visibles.
- **RN-16.5** El cliente replica la regla (`shouldHideOffer`) para retirar la oferta de inmediato y luego refresca ofertas y locales.
- **RN-16.6** Consistencia: `hidden_at` y `hidden_reason` son ambos nulos o ambos no nulos (*check constraint*).

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Ocultamiento automático y reversible por votos | Eliminación física de la oferta |
| Exclusión en todas las consultas de lectura | Panel de administración o moderación manual |
| Aviso al usuario cuyo voto produjo el ocultamiento | Notificación al autor de la oferta |
| | Otros motivos de ocultamiento (la columna admite solo `community_reports`) |

---

### RF-17 — Navegación hacia el local

| Campo | Detalle |
|---|---|
| **Módulo** | Navegación |
| **Prioridad** | Baja |
| **Actor** | Usuario; Servicios externos (Google Maps, Waze) |
| **Descripción** | El botón **«Ir»** de las tarjetas de oferta y de la ficha de local permite elegir Google Maps o Waze para iniciar la navegación hacia el local. |
| **Precondiciones** | Coordenadas del local |
| **Disparador** | Toque en «Ir» |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Coordenadas y nombre del local; aplicación elegida | Apertura de Google Maps (modo conducción) o Waze con el destino fijado |

**Reglas de negocio**

- **RN-17.1** Diálogo *«Ir a [local] — ¿Con qué app quieres navegar?»* con las opciones **Google Maps**, **Waze** y **Cancelar**.
- **RN-17.2** Se usan enlaces universales `https` que abren la aplicación si está instalada o, si no, el navegador.
- **RN-17.3** Si no se puede abrir el enlace: *«No se pudo abrir la navegación — Inténtalo de nuevo en unos segundos.»*

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Navegación externa con Google Maps o Waze | Navegación paso a paso dentro de la aplicación |
| | Otros modos de transporte (a pie, transporte público) |
| | Estimación de tiempo de viaje |

---

### RF-18 — Gestión del permiso de ubicación

| Campo | Detalle |
|---|---|
| **Módulo** | Ubicación |
| **Prioridad** | Alta |
| **Actor** | Usuario; Sistema; GPS del dispositivo |
| **Descripción** | El sistema solicita el permiso de ubicación en primer plano, sigue la posición del usuario mientras la aplicación está en uso y ofrece rutas de recuperación cuando el permiso se deniega o el GPS no responde. |
| **Precondiciones** | Ninguna |
| **Disparador** | Primera apertura; regreso desde Ajustes; uso de funciones que requieren posición |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Respuesta al permiso; lecturas del GPS | Coordenadas del usuario; banner «Activa tu ubicación»; mensajes de error de GPS |

**Reglas de negocio**

- **RN-18.1** Solo se pide el permiso **mientras se usa la app** (*foreground*), y una sola vez de forma automática (estado «no determinado»).
- **RN-18.2** Primero se usa la última posición conocida (instantánea, funciona sin conexión) y luego se siguen las actualizaciones.
- **RN-18.3** Si el permiso está denegado y Android puede volver a preguntar → botón **Permitir ubicación**; si no → **Abrir Ajustes**.
- **RN-18.4** Al volver a la aplicación (estado `active`) se revisa de nuevo el permiso.
- **RN-18.5** Fallo del GPS: *«No pudimos obtener tu ubicación. Revisa que el GPS esté activado.»*
- **RN-18.6** Sin ubicación: no se muestran distancias, «Más cercano» se deshabilita, no se proponen locales cercanos y no se pueden crear locales nuevos.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Permiso en primer plano (aproximado y preciso) | Ubicación en segundo plano |
| Seguimiento de la posición mientras se usa la app | Alertas por geocerca al pasar cerca de un local |
| Recuperación del permiso desde Ajustes | Ingreso manual de una ubicación o comuna |

---

### RF-19 — Funcionamiento sin conexión (caché local)

| Campo | Detalle |
|---|---|
| **Módulo** | Transversal |
| **Prioridad** | Media |
| **Actor** | Sistema |
| **Descripción** | La aplicación guarda en el dispositivo las ofertas, los locales, los votos propios y las preferencias, y los muestra al instante. Solo consulta el servidor cuando la información tiene más de 5 minutos, y conserva los datos guardados si no hay conexión. |
| **Precondiciones** | Al menos una carga exitosa previa (para tener datos guardados) |
| **Disparador** | Apertura de la aplicación; vuelta al primer plano; actualización manual |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Caché local (`offers-cache-v2`, `stores-cache-v1`, `my-votes-v1`, `favorite-categories-v1`); estado de la red | Datos mostrados de inmediato; aviso *«Sin conexión. Mostrando las últimas ofertas guardadas.»* / *«…los últimos locales guardados.»* |

**Reglas de negocio**

- **RN-19.1** TTL del caché de ofertas y locales: 5 minutos.
- **RN-19.2** Si la red falla, se mantienen los datos del caché y se informa con un aviso, sin vaciar la pantalla.
- **RN-19.3** Los filtros, la búsqueda, los órdenes y «Para ti» funcionan sobre el caché, también sin conexión.
- **RN-19.4** Las escrituras (publicar, votar, guardar intereses) **requieren conexión**; si fallan, se informa al usuario y se revierte el cambio optimista.
- **RN-19.5** Sin Supabase configurado, la aplicación funciona en **modo demostración** con datos locales.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Lectura sin conexión de los últimos datos descargados | Cola de publicaciones o votos para enviar más tarde |
| Indicador de modo sin conexión | Descarga del mapa base para uso sin conexión |
| Persistencia del voto propio y de los intereses | Resolución de conflictos entre dispositivos |

---

### RF-20 — Perfil y estadísticas personales

| Campo | Detalle |
|---|---|
| **Módulo** | Perfil |
| **Prioridad** | Baja |
| **Actor** | Usuario |
| **Descripción** | La pestaña **Perfil** muestra el tipo de cuenta, la cantidad de ofertas publicadas y de votos emitidos, la tarjeta de intereses (RF-09), el estado de la cuenta con la opción de vinculación (RF-02) y la versión de la aplicación. |
| **Precondiciones** | Ninguna |
| **Disparador** | Apertura de la pestaña **Perfil** |

**Entradas / Salidas**

| Entradas | Salidas |
|---|---|
| Usuario actual; conteo de `offers` con `created_by = uid`; votos propios | Tarjeta «Invitado / Cuenta anónima» o «[nombre] / Cuenta Google»; indicadores **Ofertas publicadas** y **Votos**; pie «MarketMaps [versión] · Gran Concepción» |

**Reglas de negocio**

- **RN-20.1** **Ofertas publicadas** = cantidad total de ofertas creadas por el usuario (incluidas las vencidas y las ocultas); se muestra «–» mientras carga o sin conexión, y 0 si aún no hay sesión.
- **RN-20.2** **Votos** = cantidad de ofertas sobre las que el usuario tiene un voto activo.
- **RN-20.3** Sin vinculación, se muestra el aviso de riesgo de pérdida de datos y los beneficios de vincular la cuenta.

**Alcance**

| ✅ Qué incluye | ❌ Qué NO incluye |
|---|---|
| Resumen de la cuenta y dos indicadores | Listado de «mis ofertas» o historial de actividad |
| Acceso a intereses y a vinculación | Edición de nombre o foto de perfil |
| | Cierre de sesión o eliminación de la cuenta |
| | Ranking o gamificación de usuarios |

---

## 5. Matriz de trazabilidad

| RF | Pantalla / componente | Lógica del cliente | Backend (Supabase) |
|---|---|---|---|
| RF-01 | — | `lib/auth.ts`, `lib/supabase.ts` | Auth anónimo |
| RF-02 | `ProfileScreen`, `GoogleLinkButton`, `app/auth-callback.tsx` | `features/auth/googleAuth.ts` | Auth `linkIdentity` (Google) |
| RF-03 | `MapScreen`, `PriceMap`, `StorePin`, `ClusterPin` | `StoresProvider`, `useStoreClusters` | `nearby_stores` |
| RF-04 | `MapScreen`, `CategoryChips` | Filtro por `store.categories` | `nearby_stores.categories` |
| RF-05 | `StoreScreen`, `StoreOfferCard` | `useStoreOffers` | `get_store_offers` |
| RF-06 | `OffersScreen`, `OfferCard`, `OffersToolbar` | `OffersProvider`, `useOffers`, `lib/text.ts` | `nearby_offers` |
| RF-07 | `OffersToolbar` | `COMPARATORS` en `OffersScreen` | — |
| RF-08 | `OffersScreen`, `OfferCard` | `recommendOffers.ts` | — |
| RF-09 | `InterestsCard` | `PreferencesProvider`, `preferencesApi.ts` | `user_preferences`, `get_my_preferences`, `set_favorite_categories` |
| RF-10 | `ReportScreen`, `FormField` | `offerValidation.ts`, `reportsApi.ts` | `submit_offer` |
| RF-11 | `NearbyStorePicker`, `ReportScreen` | `useNearbyStoreSearch`, `useCurrentLocation` | `find_nearby_stores`, `submit_offer`, `stores` |
| RF-12 | `ReportScreen` | `usePhotoPicker`, `reportsApi.uploadPhoto` | Bucket `offer-photos` + política de subida |
| RF-13 | `ReportScreen` (mapeo de errores) | `PublishError` | `submit_offer` |
| RF-14 | `VoteBar` | `OfferVotesProvider`, `votesApi.ts` | `offer_votes`, `set_offer_vote` |
| RF-15 | `TrustBadge` | `offerTrust.ts` | — |
| RF-16 | `OffersScreen`, `StoreScreen` | `offerTrust.shouldHideOffer`, `useIsOfferHidden` | `offer_should_hide`, `offers.hidden_at` / `hidden_reason` |
| RF-17 | `OfferCard`, `StoreScreen` | `lib/directions.ts` | — |
| RF-18 | `LocationPermissionBanner`, `MapScreen` | `LocationProvider`, `useCurrentLocation` | — |
| RF-19 | Avisos en `OffersScreen` | `*Provider.tsx`, `*Api.ts`, `lib/kv-storage.ts` | — |
| RF-20 | `ProfileScreen`, `AccountCard` | `useMyOfferCount`, `useMyVoteCount`, `useAuthUser` | `offers` (conteo por `created_by`) |

---

## 6. Funcionalidades fuera del alcance del prototipo

Las siguientes funcionalidades **no están implementadas** en la versión 1.0.0. Se mencionan para delimitar el alcance y servir de base para trabajo futuro:

| Funcionalidad | Observación |
|---|---|
| Registro e inicio de sesión con correo y contraseña | La identidad es anónima, con vinculación opcional a Google |
| Edición o eliminación de ofertas por su autor | No existe una RPC ni una pantalla para ello |
| Panel de administración o moderación manual | La moderación es solo comunitaria y automática |
| Notificaciones *push* | No se usa `expo-notifications` |
| Historial y evolución de precios | Solo se muestran ofertas de los últimos 7 días |
| Lista de compras o comparador de canasta | — |
| Escaneo de código de barras / OCR | — |
| Cobertura fuera del Gran Concepción | El área está fija en el servidor (40 km) |
| Distribución en iOS / Google Play | La entrega es un APK interno (perfil `preview` de EAS) |
