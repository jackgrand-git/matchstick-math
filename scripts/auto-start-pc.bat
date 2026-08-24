@echo off
REM ============================================================
REM  G-PC2023 Auto-Start: ComfyUI + LM Studio
REM  Place this file in:
REM    C:\Users\<USERNAME>\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup\
REM  Or create a Task Scheduler task with:
REM    Trigger: At log on
REM    Action:  Start a program: powershell.exe
REM    Arguments: -WindowStyle Hidden -File "%USERPROFILE%\auto-start-pc.ps1"
REM
REM  Author: Gbolt (OpenClaw assistant)
REM  Date:   2026-08-23
REM ============================================================

set COMFYUI_DIR=C:\Users\Administrator\Desktop\ComfyUI_2026_V8.0_Large带模型\ComfyUI_Mie_2026_V8.0\ComfyUI
set LMSTUDIO_DIR=C:\Users\Administrator\AppData\Local\Programs\@lmstudio\LM Studio

REM --- 1. ComfyUI ---
if exist "%COMFYUI_DIR%\main.py" (
  echo [%date% %time%] Starting ComfyUI...
  start "ComfyUI-Server" /min cmd /c "cd /d %COMFYUI_DIR% && python main.py --listen 0.0.0.0 --enable-cors-header * --disable-auto-launch"
) else (
  echo [%date% %time%] WARNING: ComfyUI not found at %COMFYUI_DIR% — edit this .bat and fix COMFYUI_DIR
)

REM --- 2. LM Studio (auto-start with last model loaded) ---
if exist "%LMSTUDIO_DIR%\LM Studio.exe" (
  echo [%date% %time%] Starting LM Studio...
  start "LM-Studio" /min "%LMSTUDIO_DIR%\LM Studio.exe" --no-sandbox
  REM LM Studio 不会自动启 server,需要在客户端点 "Start Server"
  REM 或用 lms CLI (要 LM Studio 装 PATH):
  REM    lms server start --port 1234 --host 0.0.0.0
) else (
  echo [%date% %time%] WARNING: LM Studio not found at %LMSTUDIO_DIR% — edit this .bat and fix LMSTUDIO_DIR
)

REM --- 3. (可选) OpenSSH Server ---
REM sc start sshd 2>nul || echo OpenSSH not installed

echo [%date% %time%] Auto-start complete.
timeout /t 5