# Manual de instalación — MarketMaps

Pasos para descargar el proyecto, abrirlo en VS Code, estudiarlo con Claude y (si quieres) ejecutar la app en tu celular.
Está pensado para Windows. Tiempo aproximado: 20–30 minutos la primera vez.

---

## ⚡ Opción rápida: que Claude lo instale por ti

Si prefieres no hacer los pasos a mano:

1. Acepta la invitación al repositorio (Paso 0).
2. Instala **Visual Studio Code** (https://code.visualstudio.com).
3. En VS Code, ve a **Extensions** (`Ctrl+Shift+X`), instala **Claude Code** e inicia sesión con tu cuenta de Claude.
4. Abre VS Code en tu carpeta **Documentos** (**File → Open Folder…**), abre el panel de Claude y pega este mensaje:

```text
Quiero instalar y estudiar el proyecto MarketMaps de mi compañero Pablo. Estoy en Windows.
Hazlo paso a paso, explicándome en español y en lenguaje simple qué haces en cada paso.

1. REVISAR PROGRAMAS: comprueba si tengo instalados Git y Node.js (versión LTS).
   Si falta alguno, dime cuál y pídeme permiso antes de instalarlo (por ejemplo con winget:
   Git.Git y OpenJS.NodeJS.LTS). Si después de instalarlos no se reconocen, dime que
   reinicie VS Code y que te escriba "sigue".

2. DESCARGAR: clona https://github.com/ppillado/MarketAppV3.git dentro de la carpeta
   en la que estoy. Si me pide iniciar sesión en GitHub, avísame. Luego abre la carpeta
   MarketAppV3 en VS Code (o dime cómo hacerlo) y continúa trabajando dentro de ella.

3. DEPENDENCIAS: el proyecto usa npm (tiene package-lock.json). Ejecuta "npm install".
   No uses "npm add" ni cambies versiones de paquetes. Si hay errores, explícamelos y
   corrígelos sin modificar el código de la app.

4. VERIFICAR: ejecuta "npx tsc --noEmit" y "npx expo lint" y dime el resultado.
   (Es normal 1 error de lint en src/hooks/use-color-scheme.web.ts; ya existía.)

5. CLAVES (al final): pregúntame por las 2 claves de Supabase que me pasó Pablo:
   EXPO_PUBLIC_SUPABASE_URL y EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY.
   Crea el archivo .env.local copiando .env.example y completando esos 2 valores.
   Comprueba con "git check-ignore .env.local" que Git lo ignora.
   Nunca lo subas a GitHub, nunca muestres su contenido completo, y si te paso una
   clave "service_role" o "secret", recházala y avísame.
   Si te digo que todavía no las tengo, sáltate este paso: la app funciona con datos de prueba.

6. RAMA DE TRABAJO: crea una rama para mí con "git switch -c estudio".
   No hagas commits ni push a la rama main.

7. RESUMEN: cuando todo esté listo, lee AGENTS.md, docs/guia-presentacion.md y
   docs/rutas-proyecto.md, y dame un resumen corto de cómo está organizado el proyecto
   (frontend, backend en Supabase y cómo se conectan). Termina diciéndome cómo
   ejecutar la app en mi celular según docs/INSTALACION.md (Paso 6).
```

Claude te irá pidiendo permiso para ejecutar comandos: revisa lo que propone y acepta.
Si prefieres hacerlo a mano, sigue los pasos de abajo.

---

## Paso 0 — Aceptar la invitación

Si todavía no lo hiciste, acepta la invitación al repositorio desde tu correo o en **https://github.com/notifications**.
Sin eso no vas a poder subir cambios.

---

## Paso 1 — Instalar los programas (solo la primera vez)

Instala estos 3 programas con las opciones por defecto ("Siguiente, Siguiente, Instalar"):

| Programa | Para qué sirve | Descarga |
|---|---|---|
| **Git** | Descargar el proyecto y subir cambios | https://git-scm.com/download/win |
| **Node.js (versión LTS)** | Instalar las librerías y ejecutar la app | https://nodejs.org |
| **Visual Studio Code** | Editor para ver y modificar el código | https://code.visualstudio.com |

Después de instalarlos, **cierra y vuelve a abrir** cualquier ventana de terminal para que los reconozca.

Para comprobar que quedaron bien, abre una terminal (tecla Windows → escribe `cmd` → Enter) y escribe:

```bash
git --version
node --version
```

Si ambos muestran un número de versión, todo está bien.

---

## Paso 2 — Descargar el proyecto

1. Abre **VS Code**.
2. Abre la terminal de VS Code: menú **Terminal → New Terminal** (o `` Ctrl+` ``).
3. Ve a la carpeta donde quieras guardarlo, por ejemplo Documentos:
   ```bash
   cd ~/Documents
   ```
4. Descarga el proyecto:
   ```bash
   git clone https://github.com/ppillado/MarketAppV3.git
   ```
   La primera vez puede abrirse una ventana para iniciar sesión en GitHub: inicia sesión con tu cuenta.
5. Abre la carpeta del proyecto en VS Code:
   ```bash
   code MarketAppV3
   ```
   (O en VS Code: **File → Open Folder…** y eliges la carpeta `MarketAppV3`.)
6. Si VS Code pregunta **"Do you trust the authors?"**, responde **Yes, I trust the authors**.

> ⚠️ **No uses el botón "Download ZIP" de GitHub.** Así no podrías subir tus cambios después.

---

## Paso 3 — Instalar las librerías del proyecto

Con la carpeta `MarketAppV3` abierta en VS Code, abre la terminal (`` Ctrl+` ``) y escribe:

```bash
npm install
```

Tarda unos minutos. Es normal que aparezcan avisos amarillos (`warn`); solo preocúpate si termina con un error rojo (`ERR!`).

---

## Paso 4 — Estudiar el proyecto con Claude

1. En VS Code, ve a **Extensions** (`Ctrl+Shift+X`), busca **Claude Code** e instálala.
2. Inicia sesión con tu cuenta de Claude cuando te lo pida.
3. Abre el panel de Claude y pregúntale lo que quieras. Ejemplos:
   - *"Explícame cómo funciona el algoritmo 'Para ti' en recommendOffers.ts"*
   - *"¿Qué pasa desde que el usuario aprieta Publicar hasta que la oferta se guarda?"*
   - *"Explícame la regla que oculta ofertas reportadas"*

Para orientarte, abre estos archivos y presiona **`Ctrl+Shift+V`** para verlos con formato:

- [docs/guia-presentacion.md](guia-presentacion.md) — lo más importante, con rutas y números de línea.
- [docs/rutas-proyecto.md](rutas-proyecto.md) — todos los archivos del proyecto, explicados uno por uno.

Atajos útiles en VS Code:

| Atajo | Qué hace |
|---|---|
| `Ctrl+P` | Abrir un archivo escribiendo su nombre |
| `Ctrl+G` | Ir a un número de línea |
| `Ctrl+Shift+F` | Buscar texto en todo el proyecto |
| `F12` | Ir a donde está definida una función |

> Para estudiar el código **no necesitas ejecutar la app**. Los pasos 5 y 6 son opcionales.

---

## Paso 5 (opcional) — Conectar a la base de datos real

Sin este paso la app funciona igual, pero con **datos de prueba** (8 ofertas de ejemplo).

Si Pablo te pasa las 2 claves de Supabase:

1. En la carpeta del proyecto, crea un archivo llamado exactamente **`.env.local`** (con el punto al inicio).
2. Copia dentro el contenido de [`.env.example`](../.env.example) y completa los valores que te pasaron:
   ```
   EXPO_PUBLIC_SUPABASE_URL=...
   EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY=...
   ```
3. Guarda el archivo. **Nunca lo subas a GitHub** (ya está configurado para que Git lo ignore).

> Ojo: lo que publiques o votes desde la app queda guardado en la base de datos real del proyecto.

---

## Paso 6 (opcional) — Ver la app en tu celular

1. En la terminal de VS Code:
   ```bash
   npx expo start
   ```
2. Aparecerá un **código QR** en la terminal. Tu computador y tu celular deben estar en la **misma red Wi-Fi**.
3. Para abrirla en tu celular hay dos opciones:
   - **Expo Go:** instala la app **Expo Go** desde Play Store / App Store. En la terminal presiona la tecla **`s`** hasta que diga *"Using Expo Go"*, y escanea el QR desde Expo Go (Android) o con la cámara (iPhone).
   - **Build de desarrollo:** si Expo Go no funciona o la versión no coincide, pídele a Pablo el instalador (APK) de desarrollo de MarketMaps, instálalo y escanea el QR desde esa app.

Algunas funciones, como **vincular la cuenta con Google**, pueden no funcionar en Expo Go. El resto (mapa, ofertas, reportar) sí.

Para detener la app, presiona `Ctrl+C` en la terminal.

---

## Paso 7 — Si quieres hacer cambios

Trabaja siempre en **una rama tuya**, así no se modifica la versión principal (`main`):

```bash
git switch -c mis-cambios
```

Cuando termines y quieras compartirlos:

```bash
git add .
git commit -m "Describe aquí qué cambiaste"
git push -u origin mis-cambios
```

Después entra al repositorio en GitHub: aparecerá un botón **"Compare & pull request"**. Créalo y Pablo revisará tus cambios.

> 💡 También puedes pedirle a Claude: *"crea una rama, haz commit de mis cambios y súbelos"*.

Para descargar lo último que haya subido Pablo:

```bash
git switch main
git pull
```

---

## Problemas comunes

| Problema | Solución |
|---|---|
| `git` o `node` "no se reconoce como comando" | Cierra y vuelve a abrir VS Code (o reinicia el PC) después de instalarlos. |
| `npm install` falla | Borra la carpeta `node_modules` y vuelve a ejecutar `npm install`. |
| El celular no abre la app con el QR | Revisa que estén en la misma Wi-Fi. Si sigue sin funcionar, usa `npx expo start --tunnel`. |
| Expo Go dice que la versión no es compatible | Usa la opción de build de desarrollo del Paso 6. |
| `git push` dice "permission denied" | Acepta la invitación al repositorio (Paso 0) e inicia sesión en GitHub. |
| La app muestra solo ofertas de ejemplo | Es normal sin el Paso 5. |
