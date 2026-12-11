# Foto Estudio (v1)

App de iPad para un niño o niña fotógrafo: trae las fotos de la tarjeta de la cámara, les pone formas y filtros, cuenta la historia de la foto con la voz e imprime en la Phomemo (pegatinas) o en cualquier impresora AirPrint.

## Instalar en el iPad (la primera vez, unos 10 minutos)

1. En la Mac, abre **Xcode** > Settings > Accounts > **+** > Apple ID, y entra con tu Apple ID normal.
2. Haz doble clic en la carpeta **FotoEstudio.swiftpm** (o en Xcode: File > Open y elígela). Espera a que termine de cargar.
3. Arriba a la izquierda haz clic en **Foto Estudio** (el ícono azul del proyecto). En **Signing & Capabilities** > **Team**, elige tu nombre (Personal Team).
4. Conecta el iPad a la Mac con el cable USB-C. En el iPad toca **Confiar**.
5. En el iPad: Ajustes > Privacidad y seguridad > **Modo de desarrollador** > actívalo (el iPad se reinicia).
6. En Xcode, arriba en el centro, elige tu iPad como destino y presiona **▶ (Run)**.
7. La primera vez el iPad dirá que el desarrollador no es de confianza: Ajustes > General > VPN y gestión de dispositivos > tu Apple ID > **Confiar**. Vuelve a presionar ▶.

Con la cuenta gratis, la app deja de abrir a los 7 días: conecta el iPad y presiona ▶ otra vez (1 minuto). La cuenta de desarrollador ($99/año) quita ese límite.

## Primer uso (papá o mamá)

- **Zona de papás:** en Mis fotos, mantén presionado uno de los círculos punteados de las esquinas de abajo 3 segundos. Luego mantén los dos círculos grandes al mismo tiempo 3 segundos.
  - Elige la impresora de hojas (AirPrint). Así tu peque imprime con un toque, sin preguntas.
  - Hojas a color por día (empieza en 3). Blanco y negro y stickers no tienen límite.
  - Enciende la Phomemo y toca **Imprimir prueba en la Phomemo**. La app se conecta sola; no hay que emparejarla en Bluetooth.
  - Puedes apagar cada función de Magia, corregir cuentos y borrar fotos de la app (la tarjeta nunca se toca).
- **Traer fotos:** toca **Agregar fotos**. La primera vez, toca "Papás: elegir la tarjeta", toca la tarjeta (a la izquierda, en "Ubicaciones") y luego **Abrir**. Después, la app reconoce la tarjeta sola cuando la metes (si "Importar sola" está activado).
- **Bloquear el iPad en la app:** Ajustes > Accesibilidad > Acceso guiado (actívalo y pon un código). Abre Foto Estudio, presiona 3 veces el botón de arriba y toca Iniciar.

## El Estudio

| Botón | Qué hace |
|---|---|
| 🏠 / ↩︎ / ⭐ | Volver, deshacer (todo se puede deshacer, la foto original nunca cambia), marcar favorita |
| Imprimir | Sticker (Phomemo), Hoja a color (límite diario) u Hoja blanco y negro. "Con mi cuento" agrega el texto |
| Varita | Arreglo automático de luz y color (prender/apagar) |
| Colores | 20 filtros con nombre: Sol, Atardecer, Fuego, Oro, Dulce, Océano, Hielo, Menta, Noche, Sueño, Arcoíris, Neón, Cómic, Pop, Chicle, Antiguo, Sepia, Pastel, Desteñido, Bosque |
| Blanco y negro | Prender/apagar |
| Pegatinas | 8 pegatinas (y los stickers mágicos). Se arrastran; − y + cambian el tamaño |
| Dibujar | 6 colores y pincel arcoíris, fino o grueso |
| Formas | La foto en forma de corazón, estrella, círculo, flor… (se puede mover dentro) |
| Mi cuento | Mantener presionado el micrófono y hablar. Queda el texto y la grabación ("Mi voz"); "Leer" lo lee el iPad |
| Colorear | La foto como dibujo para colorear, líneas finas o gruesas, "Imprimir para colorear" |
| Sticker | Recorta lo principal de la foto (persona, mascota, juguete) y lo guarda en Mis stickers |
| ¿Qué hay? | El iPad dice lo que ve, solo con palabras de una lista segura |

Todo funciona en el iPad, sin internet. Cada botón dice su nombre en voz alta (se puede apagar).

## Novedades (4 dic 2026)

- **Mi voz** ahora se escucha fuerte: la grabación se sube de volumen sola al terminar.
- **Pegatinas libres:** arrástralas a cualquier lado, pellizca con dos dedos para agrandar o achicar, y gira con dos dedos. También hay botones para girar y quitar.
- **Voz más natural:** no hay que comprar nada. En el iPad ve a Ajustes > Accesibilidad > Contenido leído > Voces > Español, y descarga una voz "Mejorada" o "Premium" (gratis). La app usa la mejor que encuentre, y en Zona de papás puedes elegirla y probarla.
- **Saludo:** Foto Estudio dice "¡Hola!" con el nombre que pongas en Zona de papás cada vez que se abre o se vuelve a la app.
- **Guardar fotos:** en Mis fotos, el botón ✓ deja a tu peque tocar fotos y "Guardar" para esconderlas. En Zona de papás > Fotos guardadas por tu peque puedes devolverlas o borrarlas para siempre. Las fotos guardadas o borradas no se vuelven a importar de la tarjeta.

- **Menús de pegatinas:** arriba del panel de Pegatinas hay pestañas: Básicos ⭐, Navidad 🎄, Videojuego 🎮, Amarillos 🍌, Princesas y castillos 👑, Animalitos y monstruos 🐶 y Mis stickers ✂️. En Zona de papás puedes agregar tus propias imágenes a Mis stickers (desde Fotos o Archivos; un PNG con fondo transparente se ve mejor).

- **Quitar una pegatina:** tócala y aparece una X roja grande; tócala para quitarla.
- **Zona de papás:** en Mis fotos, mantén apretado 3 segundos uno de los circulitos con candado de las esquinas de abajo. Luego mantén apretados los dos círculos al mismo tiempo 3 segundos.
- **Compartir y guardar:** en Zona de papás > Compartir o guardar en Fotos del iPad, elige fotos y toca "Compartir" (AirDrop, Mensajes, correo…) o "Guardar en Fotos". Salen con los cambios de tu peque.

## Notas técnicas

- Proyecto "App Playground" (.swiftpm), iPadOS 17 o más nuevo, iPad en horizontal. No depende del modelo de cámara: lee cualquier JPG/PNG/HEIC de la tarjeta.
- Sticker mágico y ¿Qué hay? usan Vision de Apple; el recorte no funciona en el Simulador, solo en el iPad.
- La Phomemo usa un protocolo no oficial documentado por la comunidad (vivier/phomemo-tools): 384 puntos de ancho, imagen con tramado Floyd–Steinberg. Si tu modelo no imprime, avísame lo que dice "Estado".
