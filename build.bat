@echo off
setlocal
set OUT=PONG.COM
nasm -f bin pong.asm -o %OUT%
if errorlevel 1 (
  echo Error de ensamblado
  exit /b 1
)
echo Generado %OUT%
