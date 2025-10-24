org 100h                 ; Programa .COM, punto de entrada en 0100h
BITS 16                  ; Código en 16 bits

; Pong en modo 13h (320x200x256) para DOS
; Controles:
;   - Jugador 1: 'W' (arriba), 'S' (abajo)
;   - Jugador 2: Flecha Arriba, Flecha Abajo
; Salir: presionar cualquier tecla al finalizar (tras Esc), pero aquí se sale con ESC durante el juego.
;
; Procedimiento requerido: DrawRectangle
;   Parámetros en registros:
;       BX = x
;       CX = y
;       DX = ancho
;       SI = alto
;       AX = color (AL)
;
; Ensamblar (NASM):
;   nasm -f bin pong.asm -o PONG.COM
;
; Nota: Este código usa BIOS/INT 10h para modo video, INT 16h para teclado.

%define SCR_W 320
%define SCR_H 200

section .text
start:
    ; Guardar modo de video actual (opcional simple): no guardamos; restauraremos a 03h al salir

    ; Entrar en modo 13h
    mov ax, 0013h
    int 10h
    ; Alinear segmentos de datos a código para .COM
    push cs
    pop ds
    ; Asegurar dirección creciente para STOSx
    cld

    ; Inicializar variables de juego en registros/memoria
    ; Paletas (constantes iniciales)
    mov word [p1_x], 20
    mov word [p1_y], 90
    mov word [p2_x], 295
    mov word [p2_y], 90

    mov word [p_w], 5
    mov word [p_h], 30

    ; Pelota
    mov word [ball_x], 158
    mov word [ball_y], 98
    mov word [ball_w], 4
    mov word [ball_h], 4

    mov word [ball_dx], 2
    mov word [ball_dy], 2

main_loop:
    ; Comprobar si se presionó ESC para salir
    mov ah, 01h
    int 16h
    jz no_key
    ; Hay tecla disponible; leerla
    mov ah, 00h
    int 16h
    cmp al, 27           ; ESC?
    je exit_game
    ; Procesar controles
    ; AL = ASCII (si es extensión, AL=0 y AH=scan)
    cmp al, 0
    jne ascii_key
    ; Tecla extendida: usar AH (scan code)
    cmp ah, 0x48         ; Flecha Arriba
    je p2_up
    cmp ah, 0x50         ; Flecha Abajo
    je p2_down
    jmp no_key
ascii_key:
    ; Convertir a mayúscula para W/S
    cmp al, 'w'
    jne not_w_lower
    mov al, 'W'
not_w_lower:
    cmp al, 's'
    jne not_s_lower
    mov al, 'S'
not_s_lower:
    cmp al, 'W'
    je p1_up
    cmp al, 'S'
    je p1_down
    jmp no_key

p1_up:
    ; y = max(0, y-3)
    mov ax, [p1_y]
    cmp ax, 0
    jbe p1_up_done
    sub ax, 3
    jc p1_up_done
    mov [p1_y], ax
p1_up_done:
    jmp no_key

p1_down:
    ; y = min(SCR_H - p_h, y+3)
    mov ax, [p1_y]
    add ax, 3
    mov bx, SCR_H
    sub bx, [p_h]
    cmp ax, bx
    jbe p1_down_set
    mov ax, bx
p1_down_set:
    mov [p1_y], ax
    jmp no_key

p2_up:
    mov ax, [p2_y]
    cmp ax, 0
    jbe p2_up_done
    sub ax, 3
    jc p2_up_done
    mov [p2_y], ax
p2_up_done:
    jmp no_key

p2_down:
    mov ax, [p2_y]
    add ax, 3
    mov bx, SCR_H
    sub bx, [p_h]
    cmp ax, bx
    jbe p2_down_set
    mov ax, bx
p2_down_set:
    mov [p2_y], ax
    jmp no_key

no_key:
    ; Limpiar pantalla a color 0 (negro)
    call ClearScreen

    ; Dibujar paleta 1
    mov bx, [p1_x]
    mov cx, [p1_y]
    mov dx, [p_w]
    mov si, [p_h]
    mov ax, 15
    call DrawRectangle

    ; Dibujar paleta 2
    mov bx, [p2_x]
    mov cx, [p2_y]
    mov dx, [p_w]
    mov si, [p_h]
    mov ax, 15
    call DrawRectangle

    ; Dibujar pelota
    mov bx, [ball_x]
    mov cx, [ball_y]
    mov dx, [ball_w]
    mov si, [ball_h]
    mov ax, 14
    call DrawRectangle

    ; Actualizar posición de la pelota: x += dx, y += dy
    mov ax, [ball_x]
    add ax, [ball_dx]
    mov [ball_x], ax

    mov ax, [ball_y]
    add ax, [ball_dy]
    mov [ball_y], ax

    ; Colisión con bordes superior/inferior: invertir dy
    mov ax, [ball_y]
    cmp ax, 0
    jge check_bottom
    ; y < 0 -> rebotar y corregir dentro
    neg word [ball_dy]
    mov word [ball_y], 0
    jmp check_left_right
check_bottom:
    mov bx, SCR_H
    sub bx, [ball_h]
    cmp ax, bx
    jle check_paddles
    ; y > limite -> rebotar
    neg word [ball_dy]
    mov [ball_y], bx
    jmp check_left_right

check_paddles:
    ; Colisión con paleta izquierda (Jugador 1)
    ; Si (ball_x <= p1_x + p_w) y (ball_x + ball_w >= p1_x) y overlap en Y
    mov ax, [ball_x]
    mov bx, [p1_x]
    mov dx, [p_w]
    add bx, dx              ; bx = p1_x + p_w
    cmp ax, bx
    jg check_paddle2       ; la bola está a la derecha del borde de p1 -> no choca (por esta condición)

    ; ball_x + ball_w >= p1_x ?
    mov bx, [ball_x]
    add bx, [ball_w]
    cmp bx, [p1_x]
    jl check_paddle2

    ; Chequear solapamiento vertical
    ; ball_y < p1_y + p_h y ball_y + ball_h > p1_y
    mov ax, [ball_y]
    mov bx, [p1_y]
    mov dx, [p_h]
    add bx, dx              ; bx = p1_y + p_h
    cmp ax, bx
    jge check_paddle2

    mov bx, [ball_y]
    add bx, [ball_h]
    cmp bx, [p1_y]
    jle check_paddle2

    ; Hay colisión -> invertir dx y empujar la bola a la derecha del borde de la paleta
    neg word [ball_dx]
    mov ax, [p1_x]
    add ax, [p_w]
    mov [ball_x], ax
    jmp check_left_right

check_paddle2:
    ; Colisión con paleta derecha (Jugador 2) - prueba AABB simétrica
    ; (ball_x + ball_w >= p2_x) && (ball_x <= p2_x + p_w) && overlap Y
    mov ax, [ball_x]
    mov bx, ax
    add bx, [ball_w]        ; bx = ball_x + ball_w
    cmp bx, [p2_x]
    jl no_p2

    mov dx, [p2_x]
    add dx, [p_w]           ; dx = p2_x + p_w
    cmp ax, dx
    jg no_p2

    ; solapamiento vertical
    mov ax, [ball_y]
    mov bx, [p2_y]
    mov dx, [p_h]
    add bx, dx              ; bx = p2_y + p_h
    cmp ax, bx
    jge no_p2

    mov bx, [ball_y]
    add bx, [ball_h]
    cmp bx, [p2_y]
    jle no_p2

    ; Colisión -> invertir dx y colocar bola a la izquierda del borde de p2 - ball_w
    neg word [ball_dx]
    mov ax, [p2_x]
    sub ax, [ball_w]
    mov [ball_x], ax

no_p2:

check_left_right:
    ; Si la pelota sale por izquierda o derecha -> reiniciar centro
    mov ax, [ball_x]
    cmp ax, 0
    jl reset_ball
    mov bx, SCR_W
    sub bx, [ball_w]
    cmp ax, bx
    jg reset_ball
    jmp delay_and_loop

reset_ball:
    mov word [ball_x], 158
    mov word [ball_y], 98
    ; Mantener la dirección horizontal hacia el jugador que recibió punto
    ; Simple: invertir dx para alternar servicio
    neg word [ball_dx]

delay_and_loop:
    ; Pequeño retardo
    call SmallDelay
    jmp main_loop

exit_game:
    ; Esperar una tecla antes de salir (requisito)
    mov ah, 00h
    int 16h
    ; Restaurar modo texto 03h
    mov ax, 0003h
    int 10h
    ; Terminar
    mov ax, 4C00h
    int 21h

; ==============================
; Rutinas auxiliares
; ==============================

; ClearScreen: llena la VRAM con 0 (negro) en modo 13h
; Usa ES:DI para apuntar a A000:0000
ClearScreen:
    push ax
    push di
    push es

    mov ax, 0A000h
    mov es, ax
    xor di, di
    xor ax, ax            ; AX=0000h -> AL=0 (color negro)
    mov cx, (SCR_W*SCR_H)/2 ; 320*200=64000 bytes -> 32000 palabras
    rep stosw

    pop es
    pop di
    pop ax
    ret

; SmallDelay: bucle simple para frenar el juego un poco
SmallDelay:
    push cx
    push dx
    mov cx, 40            ; Iteraciones externas (ajustable)
.outer:
    mov dx, 2500          ; Iteraciones internas (ajustable)
.inner:
    dec dx
    jnz .inner
    loop .outer
    pop dx
    pop cx
    ret

; DrawRectangle
; Dibuja un rectángulo relleno en modo 13h.
; Parámetros (registros):
;   BX = x
;   CX = y
;   DX = ancho
;   SI = alto
;   AX = color (AL)
; Daña: AX,BX,CX,DX,SI,DI,ES
DrawRectangle:
    push bp
    mov bp, sp            ; no usamos stack params, sólo por simetría

    push es
    push di

    mov ah, al            ; Guardar color en AH

    mov ax, 0A000h
    mov es, ax

    ; Calcular dirección inicial: offset = y*320 + x
    mov ax, cx            ; AX = y
    mov di, ax
    shl ax, 6             ; y*64
    shl di, 8             ; y*256
    add ax, di            ; ax = y*320
    add ax, bx            ; + x
    mov di, ax            ; DI = offset inicial

    mov bx, dx            ; BX = ancho (guardar)
    mov dx, si            ; DX = alto (contador de filas)
    mov al, ah            ; AL = color
.row_loop:
    mov cx, bx            ; CX = ancho
    rep stosb             ; pintar una fila

    ; avanzar DI a la siguiente línea: + (320 - ancho)
    mov ax, SCR_W
    sub ax, bx
    add di, ax

    dec dx
    jnz .row_loop

    pop di
    pop es
    pop bp
    ret

; ==============================
; Datos
; ==============================
section .data
p1_x dw 0
p1_y dw 0
p2_x dw 0
p2_y dw 0
p_w  dw 0
p_h  dw 0

ball_x dw 0
ball_y dw 0
ball_w dw 0
ball_h dw 0

ball_dx dw 0
ball_dy dw 0
