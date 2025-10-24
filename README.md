# Pong en NASM (.COM, DOS)

Juego clásico Pong hecho en NASM para dos jugadores, ejecutable directamente en DOS o mediante un emulador. Utiliza el modo 13h (320x200, 256 colores) para mostrar los gráficos.

## Controles
- Jugador 1: W (arriba), S (abajo)
- Jugador 2: Flecha arriba, Flecha abajo
- Salir: tecla ESC

## Cómo compilar (Windows)
Asegúrate de tener NASM instalado y agregado al PATH. Puedes conseguirlo desde [https://www.nasm.us/](https://www.nasm.us/).


En PowerShell, dentro de la carpeta del proyecto
nasm -f bin .\pong.asm -o .\PONG.COM


## Cómo ejecutar
- En **DOSBox (recomendado)**:
  1. Monta la carpeta donde está `PONG.COM`.
  2. Escribe `PONG` y presiona Enter.

- En **DOS real o FreeDOS**: simplemente ejecuta `PONG`.


## Si el juego va muy rápido o lento
Puedes ajustar la velocidad modificando el retardo en el procedimiento `SmallDelay`:



mov cx, 40
mov dx, 2500


Aumenta los valores si el juego va muy rápido, o bájalos si va lento. Luego recompila con el mismo comando NASM.

## Detalles técnicos
- `DrawRectangle` dibuja rectángulos rellenos con los parámetros (x, y, ancho, alto, color) en los registros BX, CX, DX, SI y AX.
- `ClearScreen` limpia la memoria de video (VRAM) con color negro.
- El teclado se maneja con la interrupción INT 16h. Las teclas de flecha son extendidas (AL=0, AH=scan).
- Al salir la pelota por el lado izquierdo o derecho, se reinicia al centro. No se muestra puntuación, pero puedes añadirla fácilmente.
- El ciclo de retardo (`SmallDelay`) controla la velocidad de actualización del juego.

## Alternativas de ejecución
- En una **máquina virtual con FreeDOS**, basta con copiar `PONG.COM` y ejecutarlo.
- Funciona también en **DOSBox-X** o **vDos**.

