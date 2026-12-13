# Manual de Usuario — MarketMaps

**Versión de la aplicación:** 1.0.0
**Plataforma:** Android (APK)
**Cobertura geográfica:** Gran Concepción (Región del Biobío, Chile)

---

## Índice

1. [Introducción](#1-introducción)
2. [Objetivo de MarketMaps](#2-objetivo-de-marketmaps)
3. [Requisitos de instalación](#3-requisitos-de-instalación)
4. [Permisos requeridos](#4-permisos-requeridos)
5. [Estructura general de la aplicación](#5-estructura-general-de-la-aplicación)
6. [Guía paso a paso por pantalla](#6-guía-paso-a-paso-por-pantalla)
   - 6.1 [Ingreso a la aplicación (sesión de invitado y vinculación con Google)](#61-ingreso-a-la-aplicación-sesión-de-invitado-y-vinculación-con-google)
   - 6.2 [Pantalla Mapa](#62-pantalla-mapa)
   - 6.3 [Ficha de local](#63-ficha-de-local)
   - 6.4 [Pantalla Ofertas: búsqueda, orden y filtros](#64-pantalla-ofertas-búsqueda-orden-y-filtros)
   - 6.5 [Sección «Para ti»](#65-sección-para-ti)
   - 6.6 [Pantalla Reportar: publicación de ofertas](#66-pantalla-reportar-publicación-de-ofertas)
   - 6.7 [Votación comunitaria y sellos de confianza](#67-votación-comunitaria-y-sellos-de-confianza)
   - 6.8 [Pantalla Perfil](#68-pantalla-perfil)
7. [Solución de problemas frecuentes](#7-solución-de-problemas-frecuentes)
8. [Glosario](#8-glosario)

---

## 1. Introducción

MarketMaps es una aplicación móvil colaborativa en la que los habitantes del Gran Concepción reportan y consultan precios de productos en supermercados, almacenes y locales de barrio. La información la genera la propia comunidad. Cada oferta publicada se sitúa en un mapa y puede ser confirmada o reportada por otros usuarios, lo que permite estimar su vigencia y confiabilidad.

Este manual describe el uso de la aplicación desde la perspectiva del usuario final. Abarca la instalación, los permisos necesarios, el funcionamiento de cada pantalla y la resolución de los problemas más habituales.

## 2. Objetivo de MarketMaps

El objetivo de MarketMaps es **ayudar a los vecinos a comprar más barato** mediante el intercambio comunitario de precios. Para ello, la aplicación permite:

- Visualizar en un mapa los locales cercanos con ofertas vigentes.
- Buscar productos, filtrarlos por categoría y ordenarlos por recencia, precio o distancia.
- Recibir una lista personalizada de ofertas («Para ti») según las categorías de interés del usuario.
- Publicar nuevas ofertas, asociándolas a un local existente o creando uno nuevo.
- Validar colectivamente la información mediante votos de confirmación o reporte.
- Obtener indicaciones de navegación hacia el local de una oferta (Google Maps o Waze).

> **Nota sobre la vigencia:** la aplicación solo muestra ofertas publicadas durante los **últimos 7 días**. Las ofertas más antiguas dejan de aparecer automáticamente.

## 3. Requisitos de instalación

### 3.1 Requisitos del dispositivo

| Requisito | Detalle |
|---|---|
| Sistema operativo | Android (la distribución se realiza mediante archivo APK) |
| Servicios de Google | Google Play Services, necesario para el mapa (Google Maps) |
| Conectividad | Conexión a Internet (datos móviles o Wi-Fi) para publicar, votar y actualizar ofertas |
| GPS | Recomendado, para ver distancias y ubicar locales |
| Cámara | Opcional, solo para fotografiar etiquetas de precio |

### 3.2 Instalación del APK

1. Descargue en el teléfono el archivo `.apk` de MarketMaps desde el enlace de distribución que entregó el equipo de desarrollo (compilación generada con EAS Build, perfil *preview*).
2. Abra el archivo descargado desde la notificación de descarga o desde la aplicación **Archivos**.
3. Si Android muestra el aviso *«Por tu seguridad, el teléfono no puede instalar apps desconocidas de esta fuente»*, presione **Configuración** y active **Permitir de esta fuente** para la aplicación con la que abrió el archivo (por ejemplo, el navegador o el gestor de archivos).
4. Vuelva atrás y presione **Instalar**.
5. Al terminar, presione **Abrir** o busque el ícono **MarketMaps** en el cajón de aplicaciones.

> Si ya tenía una versión anterior instalada, el nuevo APK la reemplaza. Mientras no desinstale la aplicación, se conservan su sesión, sus ofertas y sus votos.

## 4. Permisos requeridos

MarketMaps solicita los permisos en el momento en que los necesita, no todos al iniciar.

| Permiso | Cuándo se solicita | Finalidad | ¿Es obligatorio? |
|---|---|---|---|
| **Ubicación** (aproximada y precisa) | Al abrir la aplicación (mapa) y al adjuntar la ubicación de un local nuevo | Centrar el mapa en el usuario, calcular distancias, buscar locales cercanos y situar los locales nuevos. Texto mostrado por el sistema: *«MarketMaps usa tu ubicación para mostrarte precios en almacenes cercanos.»* | No, pero sin él no se muestran distancias, no se puede ordenar por cercanía y no se pueden crear locales nuevos |
| **Cámara** | Al elegir **Tomar foto** en el formulario de reporte | Fotografiar la etiqueta de precio. Texto del sistema: *«MarketMaps usa la cámara para fotografiar la etiqueta de precio de tu reporte.»* | No; la foto es opcional |
| **Fotos / Galería** | Al elegir **Elegir de la galería** | Adjuntar una foto existente de la etiqueta de precio | No; la foto es opcional |

La aplicación **no** solicita acceso al micrófono.

### 4.1 Cómo conceder un permiso denegado

Si rechazó un permiso y Android ya no vuelve a preguntar, la aplicación muestra un botón **Abrir Ajustes**. También puede hacerlo manualmente:

1. Abra **Ajustes** del teléfono → **Aplicaciones** → **MarketMaps** → **Permisos**.
2. Seleccione **Ubicación** y elija **Permitir solo mientras se usa la app**.
3. Si corresponde, seleccione **Cámara** y elija **Permitir solo mientras se usa la app**.

## 5. Estructura general de la aplicación

La navegación principal consta de una **barra de pestañas inferior** con cuatro secciones:

| Pestaña | Función principal |
|---|---|
| **Mapa** | Muestra los locales con ofertas vigentes como marcadores en el mapa |
| **Ofertas** | Listado de ofertas con buscador, orden («Para ti», recientes, precio, cercanía) y filtro por categoría |
| **Reportar** | Formulario para publicar una nueva oferta |
| **Perfil** | Datos de la cuenta, estadísticas personales, intereses y vinculación con Google |

Además de las pestañas existe la **Ficha de local**. Es una hoja que se abre sobre el mapa al tocar el marcador de un local.

### 5.1 Categorías de productos

Todas las ofertas pertenecen a una de las siguientes ocho categorías, que se usan en filtros, intereses y publicación:

| Ícono | Categoría |
|---|---|
| 🥫 | Abarrotes |
| 🥛 | Lácteos |
| 🥖 | Panadería |
| 🥤 | Bebidas |
| 🍅 | Frutas y Verduras |
| 🍗 | Carnes |
| 🧴 | Aseo |
| 🛒 | Otros (categoría por defecto) |

---

## 6. Guía paso a paso por pantalla

### 6.1 Ingreso a la aplicación (sesión de invitado y vinculación con Google)

MarketMaps **no requiere un formulario de registro con correo y contraseña**. El acceso funciona así:

#### a) Ingreso automático como invitado

1. Abra la aplicación por primera vez.
2. La primera vez que realice una acción que lo requiera (por ejemplo, publicar o votar), MarketMaps crea automáticamente una **cuenta anónima** asociada a ese teléfono.
3. La sesión queda guardada en el dispositivo, de modo que cada vez que abra la aplicación seguirá siendo el mismo usuario.

En la pantalla **Perfil**, esta cuenta aparece como **«Invitado»**, con la etiqueta **«Cuenta anónima»**.

> **Importante:** mientras use la aplicación como invitado, sus ofertas y votos quedan **ligados solo a ese teléfono**. Si desinstala la aplicación o cambia de teléfono, los perderá.

#### b) Vinculación con una cuenta de Google (recomendado)

Para conservar sus aportes entre dispositivos y reinstalaciones:

1. Vaya a la pestaña **Perfil**.
2. En el recuadro **«Estás usando la app como invitado»**, revise los beneficios indicados:
   - Recuperar ofertas y votos al cambiar de teléfono o reinstalar.
   - Mayor confianza en los reportes, por provenir de una cuenta verificada.
   - Solo se usan el nombre y el correo; la aplicación nunca publica en nombre del usuario.
3. Presione el botón de **vinculación con Google**.
4. Se abrirá el navegador con la pantalla de inicio de sesión de Google. Seleccione su cuenta y autorice el acceso.
5. Al finalizar, la aplicación vuelve automáticamente a la pestaña **Perfil** y muestra el mensaje **«¡Cuenta vinculada!»**.
6. Desde ese momento, el recuadro cambia a **«Tus aportes están protegidos»** y la tarjeta de cuenta muestra su nombre con la etiqueta **«Cuenta Google»**.

La vinculación conserva la misma identidad del invitado. Todas las ofertas y votos realizados antes de vincular la cuenta siguen siendo suyos.

### 6.2 Pantalla Mapa

Es la pantalla inicial de la aplicación.

**Elementos de la pantalla:**

- **Mapa** del Gran Concepción con un **marcador por cada local** que tiene al menos una oferta vigente (publicada en los últimos 7 días). Cada marcador indica la cantidad de ofertas del local.
- **Agrupaciones (clusters):** cuando hay varios locales cercanos entre sí y el mapa está alejado, los marcadores se agrupan en un círculo con el número total. Al tocarlo, el mapa se acerca para mostrarlos por separado.
- **Barra de categorías** flotante en la parte superior (chips **Todas**, 🥫 Abarrotes, 🥛 Lácteos, etc.).
- **Botón «Centrar en mi ubicación»** (ícono de ubicación, esquina inferior derecha), visible solo si se concedió el permiso de ubicación.
- **Punto azul** con la posición del usuario, si hay permiso de ubicación.

**Uso paso a paso:**

1. Al abrir la aplicación, el sistema solicita el permiso de ubicación. Si lo concede, el mapa se centra automáticamente en su posición la primera vez que se obtiene.
2. Desplace y acerque el mapa con los gestos habituales (arrastrar y pellizcar).
3. **Filtrar por categoría:** toque un chip de la barra superior (por ejemplo, **🥛 Lácteos**). En el mapa quedarán solo los locales con ofertas vigentes de esa categoría. Toque **Todas** para quitar el filtro.
   - Si ningún local tiene ofertas de la categoría elegida, aparece el aviso: *«No hay locales con ofertas vigentes de [categoría].»*
4. Toque el botón de ubicación para volver a centrar el mapa en su posición actual.
5. Toque el **marcador de un local** para abrir su **Ficha de local** (ver 6.3). Si había una categoría seleccionada, la ficha se abre filtrada por esa misma categoría.

**Si no concedió el permiso de ubicación**, aparece el recuadro **«Activa tu ubicación»**. Este explica que la ubicación se usa solo para mostrar precios cercanos y que, mientras tanto, se verá el mapa del Gran Concepción. El botón del recuadro dice **Permitir ubicación** o **Abrir Ajustes**, según si Android puede volver a preguntar.

> La búsqueda de productos por nombre se realiza en la pestaña **Ofertas** (sección 6.4).

### 6.3 Ficha de local

La ficha se abre como una hoja sobre el mapa al tocar el marcador de un local.

**Contenido:**

- **Nombre del local** y, si se registró, su **dirección**.
- **Distancia** desde su posición (si hay ubicación disponible).
- **Cantidad de ofertas vigentes** del local.
- Botón **«+ Agregar oferta aquí»**.
- Botón **«Ir»** (ícono de automóvil).
- **Filtro de categorías** propio del local. Solo aparece si el local tiene ofertas de más de una categoría, y muestra únicamente las categorías que el local tiene.
- **Listado de ofertas** del local, desde la más reciente. Cada una muestra producto, precio, antigüedad («hace 10 min», «hace 3 h», «hace 2 d»), categoría, foto (si existe), sello de confianza y botones de votación.

**Acciones disponibles:**

1. **Agregar una oferta en este local:** presione **«+ Agregar oferta aquí»**. La ficha se cierra y se abre la pestaña **Reportar** con el local ya seleccionado (ver 6.6).
2. **Cómo llegar:** presione **«Ir»**. Se mostrará el diálogo *«Ir a [local] — ¿Con qué app quieres navegar?»* con las opciones **Google Maps**, **Waze** o **Cancelar**.
3. **Filtrar ofertas del local:** toque una categoría del filtro. Si el local no tiene ofertas de esa categoría, aparece el botón **«Ver todas las ofertas»**.
4. **Votar** una oferta (ver 6.7).

**Mensajes posibles:**

- *«Este local no tiene ofertas vigentes. ¡Sé el primero en reportar una!»*
- *«No pudimos cargar las ofertas. Revisa tu conexión.»*, con el botón **Reintentar**.
- *«Este local ya no está disponible. Puede que ya no tenga ofertas vigentes.»*

### 6.4 Pantalla Ofertas: búsqueda, orden y filtros

Muestra en formato de lista todas las ofertas vigentes del Gran Concepción (radio de 30 km alrededor del centro de Concepción). Si hay ubicación disponible, cada oferta indica además su distancia al usuario.

**Elementos de la pantalla:**

- **Encabezado:** «Ofertas», con el texto *«Precios reportados por tus vecinos en el Gran Concepción.»* Si no hay ubicación, el texto es *«Activa tu ubicación para ver a qué distancia está cada oferta.»*
- **Buscador «Buscar producto».**
- **Opciones de orden:** **★ Para ti**, **Más recientes** (por defecto), **Menor precio**, **Más cercano**.
- **Filtro por categoría** (chips).
- **Tarjetas de oferta.**

**Contenido de cada tarjeta de oferta:**

| Elemento | Descripción |
|---|---|
| Producto | Nombre del producto reportado |
| Antigüedad | Tiempo transcurrido desde la publicación |
| Categoría | Etiqueta con ícono y nombre |
| «★ Para ti» | Etiqueta presente solo en el orden «Para ti» cuando la oferta es de una categoría de interés |
| Sello de confianza | «✓ Verificada» o «⚠ En revisión» (ver 6.7) |
| Precio | Precio en pesos chilenos (formato `$1.990`) |
| Foto | Miniatura de la etiqueta, si se adjuntó |
| Local | Nombre del local |
| Distancia | Distancia al local, si hay ubicación |
| Botón «Ir» | Abre la navegación en Google Maps o Waze |
| Votación | Botones «👍 Confirmar» y «👎 Agotado/Error» |

**Uso paso a paso:**

1. **Buscar un producto:** escriba en **«Buscar producto»** (por ejemplo, «leche»). La lista se filtra mientras escribe. La búsqueda no distingue mayúsculas ni tildes. Para borrar el texto, toque el ícono **✕**.
2. **Ordenar:** toque una de las opciones de orden.
   - **Más recientes:** primero las publicadas más recientemente.
   - **Menor precio:** de menor a mayor precio.
   - **Más cercano:** de menor a mayor distancia. *Esta opción aparece deshabilitada si no hay ubicación disponible.*
   - **★ Para ti:** orden personalizado (ver 6.5).
3. **Filtrar por categoría:** toque un chip de categoría. Búsqueda, orden y categoría se pueden combinar.
4. **Actualizar la lista:** deslice la lista hacia abajo (*pull to refresh*).
5. **Ir al local:** presione **«Ir»** en la tarjeta y elija Google Maps o Waze.

**Mensajes cuando no hay resultados:**

- Sin filtros: *«Aún no hay ofertas cerca — Sé el primero en reportar un precio desde la pestaña Reportar.»*
- Con búsqueda: *«Sin resultados — No hay ofertas para "[texto]". Prueba con otro producto.»*
- Con categoría: *«Aún no hay ofertas en [categoría]. Prueba con otra categoría.»*

### 6.5 Sección «Para ti»

«Para ti» es un **orden personalizado** de la lista de ofertas. Se calcula en el propio teléfono a partir de varios criterios.

**Criterios de relevancia (de mayor a menor peso):**

1. **Categorías de interés:** las ofertas de sus categorías favoritas aparecen casi siempre por encima de las demás. Las categorías marcadas primero reciben una pequeña prioridad adicional.
2. **Cercanía:** los locales más cercanos suben en la lista.
3. **Frescura:** las ofertas más recientes, dentro de la ventana de 7 días, suben en la lista.
4. **Confianza comunitaria:** las confirmaciones suman y los reportes de «Agotado/Error» restan.

**Uso paso a paso:**

1. En la pestaña **Ofertas**, toque **★ Para ti**.
2. Si aún no ha elegido intereses, aparece el aviso *«Elige tus intereses para personalizar "Para ti"»* con el botón **Elegir intereses**, que lleva a la pestaña **Perfil**.
3. En **Perfil**, en la tarjeta **«Tus intereses»**, toque las categorías que prefiera (ver 6.8). Los cambios se guardan automáticamente.
4. Vuelva a **Ofertas**. Las ofertas de sus categorías favoritas aparecerán primero, marcadas con la etiqueta **«★ Para ti»**.

> Aunque no haya elegido intereses, el orden «Para ti» funciona igualmente: en ese caso combina cercanía, frescura y votos.

### 6.6 Pantalla Reportar: publicación de ofertas

Permite publicar el precio de un producto en un local. El encabezado dice **«Reportar precio — Ayuda a tu barrio a comprar más barato.»**

#### 6.6.1 Campos del formulario

| Campo | Obligatorio | Reglas |
|---|---|---|
| **Producto** | Sí | Entre 2 y 80 caracteres; al menos 2 letras; sin 4 o más letras iguales seguidas. Ejemplo: «Pan amasado 1 kg» |
| **Categoría** | Sí (por defecto «Otros») | Una de las 8 categorías |
| **Precio** | Sí | Solo números; entre **$50** y **$500.000** CLP. Se formatea automáticamente con separador de miles |
| **Local o supermercado** | Sí | Un local existente cercano, o un local nuevo |
| **Nombre del nuevo local** | Solo si crea un local | Hasta 80 caracteres. Ejemplo: «Almacén Don Pedro» |
| **Dirección** | No | Hasta 160 caracteres. Ejemplo: «O'Higgins 1234, Concepción» |
| **Foto** | No | Foto de la etiqueta de precio (cámara o galería) |

El botón **«Publicar Oferta»** aparece atenuado y deshabilitado hasta que estén completos el producto, el precio y el local.

#### 6.6.2 Procedimiento: publicar en un local existente (reutilización de locales)

1. Abra la pestaña **Reportar**.
2. Escriba el **Producto**.
3. Seleccione la **Categoría**.
4. Escriba el **Precio**.
5. En **«Local o supermercado»**, la aplicación busca automáticamente los locales ya registrados a **menos de 200 metros** de su ubicación y muestra el texto **«¿Estás en alguno de estos locales?»**. Cada opción indica nombre, distancia, cantidad de ofertas y dirección.
6. Toque el local donde se encuentra. Quedará destacado con su nombre y un botón **Cambiar** para elegir otro.
7. (Opcional) Adjunte una foto (ver 6.6.4).
8. Presione **«Publicar Oferta»**.

> **Acceso rápido:** desde la Ficha de local (6.3), el botón **«+ Agregar oferta aquí»** abre este formulario con el local ya seleccionado.

Reutilizar un local existente evita duplicados en el mapa. La nueva oferta se suma al marcador ya existente.

#### 6.6.3 Procedimiento: crear un local nuevo

1. Complete **Producto**, **Categoría** y **Precio**.
2. En **«Local o supermercado»**, toque **«+ Crear nuevo local»** (indica *«No está en la lista»* cuando hay locales cercanos). Si no hay locales registrados cerca, aparece el mensaje *«No encontramos locales registrados a menos de 200 m.»* y la creación de un local nuevo queda seleccionada automáticamente.
3. Escriba el **Nombre del nuevo local**.
4. Toque el **ícono de ubicación** junto al nombre para adjuntar su posición actual. Mientras se obtiene, se muestra *«Obteniendo tu ubicación…»*. Al terminar, el ícono se resalta y aparece *«Ubicación adjunta: [calle]»*. Si el campo **Dirección** está vacío, se completa automáticamente con la calle detectada.
5. (Opcional) Revise o modifique la **Dirección**.
6. (Opcional) Adjunte una foto.
7. Presione **«Publicar Oferta»**.

> El local nuevo debe estar dentro del área de cobertura (aproximadamente 40 km alrededor del centro de Concepción). Fuera de ella, la publicación se rechaza.

#### 6.6.4 Adjuntar una foto de la etiqueta

1. Toque el recuadro **«Tomar o seleccionar foto — Una foto de la etiqueta da más confianza a tu reporte»**.
2. En el diálogo **«Foto de la etiqueta»**, elija **Tomar foto** o **Elegir de la galería**.
3. Conceda el permiso correspondiente si se solicita.
4. Una vez adjunta, la foto se muestra como vista previa con los botones **Cambiar** y **Quitar**.

#### 6.6.5 Resultado de la publicación

- **Publicación exitosa:** aparece el mensaje **«¡Oferta publicada! Gracias por ayudar a tus vecinos a comprar más barato.»** con las opciones:
  - **Ver en el mapa:** lleva a la pestaña Mapa, donde la oferta aparece en el marcador del local.
  - **Reportar otra:** deja el formulario limpio para un nuevo reporte.
- **Publicación rechazada:** aparece **«No se pudo publicar»** con la explicación del motivo. Los datos escritos se conservan para que pueda corregirlos. Si el error corresponde a un campo, el mensaje también aparece en rojo bajo ese campo (ver sección 7).

#### 6.6.6 Validaciones durante la escritura

Los errores de **Producto** y **Precio** se muestran en rojo bajo el campo cuando este pierde el foco o al intentar publicar, no mientras se escribe:

| Situación | Mensaje mostrado |
|---|---|
| Producto vacío | «Escribe el nombre del producto.» |
| Producto muy corto o muy largo | «El nombre debe tener entre 2 y 80 caracteres.» |
| Producto con menos de 2 letras (p. ej. «12345») | «El nombre debe incluir al menos 2 letras (ej: "Leche 1 L").» |
| Letras repetidas (p. ej. «Lecheeee») | «El nombre tiene demasiadas letras repetidas seguidas.» |
| Precio vacío o cero | «Escribe el precio.» |
| Precio fuera de rango | «El precio debe estar entre $50 y $500.000.» |

### 6.7 Votación comunitaria y sellos de confianza

Cada oferta, tanto en la pestaña **Ofertas** como en la **Ficha de local**, incluye dos botones de votación:

| Botón | Significado |
|---|---|
| **👍 Confirmar** | El precio sigue vigente y es correcto |
| **👎 Agotado/Error** | El producto está agotado, el precio cambió o la información es incorrecta |

Junto a cada botón se muestra el número de votos recibidos, cuando es mayor que cero.

#### 6.7.1 Cómo votar

1. Toque **👍 Confirmar** o **👎 Agotado/Error**. El botón queda resaltado y el contador se actualiza de inmediato.
2. **Cambiar el voto:** toque el otro botón. Su voto anterior se reemplaza.
3. **Retirar el voto:** toque de nuevo el botón resaltado.

Reglas de la votación:

- Cada usuario tiene **un solo voto por oferta**.
- **No es posible votar las ofertas propias.** Si lo intenta, el voto se revierte y aparece el mensaje *«No se registró tu voto — No puedes votar tu propia oferta.»*
- Si el voto no puede registrarse (por ejemplo, sin conexión), el botón vuelve a su estado anterior y se informa con el mensaje **«No se registró tu voto»**.

#### 6.7.2 Sellos de confianza

| Sello | Condición | Interpretación |
|---|---|---|
| **✓ Verificada** | Al menos 2 confirmaciones y más confirmaciones que reportes | La comunidad respalda la oferta |
| **⚠ En revisión** | Al menos 1 reporte y más reportes que confirmaciones (sin llegar a ocultarse) | Precaución: otros usuarios indican posibles problemas |
| *(sin sello)* | Ninguna de las anteriores | Aún sin suficiente validación |

#### 6.7.3 Ocultamiento automático por la comunidad

Una oferta se **oculta automáticamente** del mapa, de la lista y de las fichas de local cuando cumple **ambas** condiciones:

- Tiene **3 o más reportes** de «Agotado/Error», **y**
- Los reportes superan a las confirmaciones **por 2 o más**.

Si su voto provoca el ocultamiento, verá el mensaje **«Oferta ocultada — Oferta ocultada por reportes de la comunidad. Gracias por avisar a tus vecinos.»**

El ocultamiento es reversible. Si los votos cambian (por ejemplo, se retiran reportes o llegan nuevas confirmaciones) y la oferta deja de cumplir la regla, vuelve a mostrarse.

### 6.8 Pantalla Perfil

**Elementos de la pantalla:**

1. **Tarjeta de cuenta:** muestra «Invitado» / «Cuenta anónima», o el nombre del usuario / «Cuenta Google» si está vinculada.
2. **Estadísticas personales:**
   - **Ofertas publicadas:** cantidad de ofertas que ha publicado.
   - **Votos:** cantidad de ofertas que ha votado.
3. **Tus intereses:** selección de categorías favoritas para «Para ti».
4. **Estado de la cuenta:** recuadro de invitado con el botón de vinculación con Google, o recuadro «Tus aportes están protegidos» si ya está vinculada (ver 6.1).
5. **Pie de página:** versión de la aplicación y la leyenda «Gran Concepción».

**Gestionar intereses paso a paso:**

1. En la tarjeta **«Tus intereses — Elige tus categorías preferidas para priorizarlas en "Para ti"»**, toque una o más categorías. Las seleccionadas quedan resaltadas.
2. Cada cambio se guarda automáticamente. Mientras tanto se muestra **«Guardando…»** y luego, por ejemplo, **«2 seleccionadas»**.
3. Para quitar una categoría, tóquela nuevamente.
4. Para borrar todas, presione **Limpiar**.

---

## 7. Solución de problemas frecuentes

### 7.1 Problemas de ubicación (sin GPS o permiso denegado)

| Síntoma | Causa probable | Solución |
|---|---|---|
| Aparece el recuadro **«Activa tu ubicación»** en el mapa | Se denegó el permiso de ubicación | Presione **Permitir ubicación**. Si el botón dice **Abrir Ajustes**, conceda el permiso desde los ajustes del teléfono (sección 4.1) |
| Mensaje *«No pudimos obtener tu ubicación. Revisa que el GPS esté activado.»* | El GPS del teléfono está apagado o sin señal | Active la **Ubicación** en el panel rápido de Android, salga a un espacio abierto y presione el botón de centrar ubicación |
| No aparecen distancias y «Más cercano» está deshabilitado | No hay posición disponible | Conceda el permiso y active el GPS |
| En Reportar aparece *«Activa tu ubicación para ver los locales que ya existen cerca de ti.»* | Sin ubicación no se pueden buscar locales cercanos | Active la ubicación; mientras tanto solo podrá crear un local nuevo |
| Al publicar aparece **«Falta la ubicación — Toca el ícono de ubicación junto al local para indicar dónde está la oferta.»** | Intenta crear un local nuevo sin coordenadas | Toque el ícono de ubicación junto al campo «Nombre del nuevo local» |
| Bajo el campo del local aparece *«Necesitamos tu permiso de ubicación para ubicar el local.»* o *«Activa la ubicación para MarketMaps en Ajustes.»* | Permiso denegado al adjuntar la ubicación | Conceda el permiso (sección 4.1) y vuelva a tocar el ícono |
| *«Por ahora MarketMaps solo funciona en el Gran Concepción.»* | La ubicación está fuera del área de cobertura (≈40 km del centro de Concepción) | Publique solo ofertas de locales ubicados dentro del Gran Concepción |

### 7.2 Oferta duplicada

| Síntoma | Causa | Solución |
|---|---|---|
| *«Esta oferta ya fue publicada hace poco en este local. Confírmala en vez de repetirla.»* | Alguien (usted u otro usuario) publicó el **mismo producto con el mismo precio en el mismo local** durante los últimos 15 minutos | No vuelva a publicarla. Busque la oferta existente (en la Ficha del local o en la pestaña Ofertas) y presione **👍 Confirmar** |

### 7.3 Validaciones de nombre de producto

| Mensaje | Ejemplo de entrada rechazada | Corrección sugerida |
|---|---|---|
| «Escribe el nombre del producto.» | *(vacío)* | Escriba el nombre del producto |
| «El nombre debe tener entre 2 y 80 caracteres.» | «A» | «Arroz 1 kg» |
| «El nombre debe incluir al menos 2 letras (ej: "Leche 1 L").» | «12345», «!!!» | «Leche 1 L» |
| «El nombre tiene demasiadas letras repetidas seguidas.» | «Paaaaan» | «Pan» |
| *«Escribe un nombre de producto real (entre 2 y 80 caracteres, con letras).»* (mensaje del servidor) | Cualquier nombre que no cumpla las reglas anteriores | Aplique las mismas correcciones |

> Los espacios múltiples se reducen automáticamente a uno solo. Los números no se consideran repeticiones, por lo que «Pack 10000» es válido.

### 7.4 Validaciones de precio

| Mensaje | Causa | Corrección |
|---|---|---|
| «Escribe el precio.» | Precio vacío o igual a 0 | Ingrese el precio |
| «El precio debe estar entre $50 y $500.000.» | Precio menor que $50 o mayor que $500.000 | Revise que no falten ni sobren dígitos |
| *«Ese precio se aleja mucho de lo que reportan tus vecinos (cerca de $X). Revisa que esté bien escrito.»* | El precio es más de 3 veces mayor, o menos de un tercio, que la mediana de productos similares reportados cerca en los últimos 30 días (solo se aplica si existen al menos 3 reportes comparables) | Verifique la etiqueta; probablemente se agregó o se omitió un dígito |

> El campo de precio solo admite dígitos. Los ceros a la izquierda se eliminan y el valor se formatea automáticamente (por ejemplo, `1990` → `$1.990`).

### 7.5 Límite de publicaciones

| Mensaje | Causa | Solución |
|---|---|---|
| *«Estás publicando muy rápido. Espera unos minutos antes de publicar otra oferta.»* | Más de 5 ofertas en 10 minutos | Espere algunos minutos |
| *«Llegaste al límite de 10 ofertas por hora. Intenta más tarde.»* | Más de 10 ofertas en una hora | Espere hasta que se cumpla la hora |

### 7.6 Otros problemas

| Síntoma | Causa | Solución |
|---|---|---|
| *«Sin conexión. Mostrando las últimas ofertas guardadas.»* / *«…los últimos locales guardados.»* | No hay conexión a Internet | La aplicación muestra la información guardada en el teléfono. Recupere la conexión y deslice hacia abajo para actualizar |
| *«No pudimos publicar la oferta. Revisa tu conexión.»* | Fallo de red al publicar | Verifique la conexión y vuelva a presionar **Publicar Oferta**; los datos del formulario se conservan |
| *«No pudimos subir la foto. Inténtalo de nuevo o publícala sin foto.»* | Fallo al subir la imagen | Reintente, o presione **Quitar** en la foto y publique sin ella |
| *«Ese local ya no existe. Elige otro o créalo de nuevo.»* | El local seleccionado fue eliminado | La selección se borra automáticamente; elija otro local o cree uno nuevo |
| *«No pudimos identificar tu dispositivo. Revisa tu conexión e inténtalo de nuevo.»* | No se pudo crear la sesión de invitado | Verifique la conexión a Internet y reintente |
| **Permiso de cámara:** *«Activa la cámara para MarketMaps en Ajustes para fotografiar la etiqueta.»* | Se denegó el permiso de cámara | Presione **Abrir Ajustes** y conceda el permiso, o adjunte la foto desde la galería |
| *«No se pudo abrir la navegación. Inténtalo de nuevo en unos segundos.»* | No fue posible abrir Google Maps o Waze | Reintente; si la aplicación de navegación no está instalada, el enlace se abre en el navegador |
| **«No se pudo vincular»** — *«Esa cuenta de Google ya está vinculada a otro usuario de MarketMaps.»* | La cuenta de Google ya está asociada a otro usuario | Use otra cuenta de Google |
| **«No se pudo vincular»** — *«No pudimos vincular tu cuenta de Google. Inténtalo de nuevo.»* | Error temporal o proceso cancelado | Vuelva a intentarlo desde **Perfil** |
| Una oferta desapareció de la lista | Fue ocultada por reportes de la comunidad, o tiene más de 7 días de antigüedad | Comportamiento esperado (ver 6.7.3) |
| Perdí mis ofertas y votos tras reinstalar | Usaba la aplicación como invitado, sin vincular Google | La cuenta anónima no se puede recuperar. Vincule su cuenta con Google para evitarlo en el futuro (sección 6.1) |

---

## 8. Glosario

| Término | Definición |
|---|---|
| **Oferta** | Reporte de precio de un producto en un local, publicado por un usuario |
| **Oferta vigente** | Oferta publicada en los últimos 7 días que no ha sido ocultada |
| **Local** | Supermercado, almacén o comercio donde se registra una oferta; se representa con un marcador en el mapa |
| **Confirmación (👍)** | Voto que indica que el precio sigue vigente y es correcto |
| **Reporte (👎 Agotado/Error)** | Voto que indica que el producto está agotado o la información es incorrecta |
| **Sello «Verificada»** | Indicador de respaldo comunitario de una oferta |
| **Sello «En revisión»** | Indicador de que una oferta tiene más reportes que confirmaciones |
| **Ocultamiento automático** | Retiro de una oferta de la vista pública por acumulación de reportes |
| **«Para ti»** | Orden personalizado de ofertas según intereses, cercanía, frescura y votos |
| **Cuenta anónima / Invitado** | Identidad creada automáticamente y ligada al teléfono, sin registro |
| **Cuenta vinculada** | Cuenta anónima asociada a una cuenta de Google, recuperable desde otro dispositivo |
| **Cluster** | Agrupación de varios marcadores cercanos en el mapa |
