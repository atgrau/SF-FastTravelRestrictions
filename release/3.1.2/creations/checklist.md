# Publicar en Creations – pasos

Los textos para copiar están en `listing.md`.

## 1. Capturas reales (obligatorio)

Creations no acepta imágenes hechas con IA generativa: no uses el póster. Haz las capturas con el juego en **inglés**, sin mods de HUD ni de ReShade, en 16:9:

1. Opciones de juego > Fast Travel Restrictions, con las 4 opciones visibles.
2. La descripción de Fast Travel Mode (los 5 modos).
3. El aviso de una tasa en créditos (por ejemplo, «Interstellar transit fee»).
4. Un viaje en modo Salud: la barra de salud con el daño ambiental y una dolencia en Efectos de estado.
5. La entrada de Ayuda «Fast Travel Restrictions».
6. Una bonita de tu nave en órbita o despegando, para la portada.

## 2. Subir desde el Creation Kit

1. Abre el Creation Kit y carga el plugin. Lo que se publica tiene que ser el **.esm localizado** de `release/3.1.2`, no el .esp de trabajo. Si la ventana de subida solo deja elegir el .esp, para y mándame una captura.
2. Menú **File** > la opción para subir a Bethesda.net (Creations). Inicia sesión con tu cuenta de Bethesda.net.
3. Crea una Creation nueva, con los textos de `listing.md`, la categoría y las plataformas PC y Xbox.
4. Comprueba que el archivo que se sube lleva el **script** (`Scripts\FastTravelRestrictions.pex`) y las **tablas de textos** de los 5 idiomas (`Strings\*`). El plugin localizado y su BA2 los genera `Localize.cmd` + `Pack.cmd`; el Creation Kit por sí solo no los incluye.
5. Súbela como **privada/oculta** primero.

## 3. Probarla antes de hacerla pública

1. Quita la versión de Nexus del juego (el .esm y el .ba2 de Data, y desactívala en Plugins.txt).
2. En el juego: Creations > tu biblioteca > descarga la tuya.
3. Prueba: opciones en el menú, un cobro en créditos, un viaje en Salud, la Ayuda, y los textos en español y en inglés.
4. Si todo va bien, hazla pública.

## 4. Lo que tienes que saber

- **Logros:** las Creations gratuitas siguen desactivando los logros. Solo las de Verified Creators pueden mantenerlos.
- **Xbox:** el mod solo usa script y textos, sin texturas ni mallas, así que debería funcionar igual. Pruébalo en Xbox si puedes.
- **Paso 2:** no he podido ver la ventana de subida del Creation Kit de Starfield, así que los nombres del menú pueden variar. Si algo no cuadra, mándame una captura y te guío.
