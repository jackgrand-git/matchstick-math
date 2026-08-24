@echo off
REM ============================================================
REM  G-PC2023 SSH Auth Repair - .bat Launcher (Windows 10+)
REM
REM  绕开 PowerShell 5.1 TLS 1.0 与 GitHub raw 不兼容的问题:
REM  - 用 curl.exe (Win10 1803+ 自带) 下载 PS 脚本
REM  - fallback: certutil.exe 或 bitsadmin.exe
REM  - 跑脚本(管理员)
REM
REM  用法:
REM    1. 在 PC 上右键 PowerShell → Run as administrator
REM    2. cd 到脚本目录:
REM         cd C:\Users\Administrator\Downloads
REM    3. 跑:
REM         .\ssh-auth-repair.bat
REM
REM  Author: Gbolt (OpenClaw assistant)
REM  Date:   2026-08-24
REM ============================================================

setlocal EnableExtensions EnableDelayedExpansion

REM ===== 配 URL =====
set "SCRIPT_NAME=ssh-auth-repair"
set "BASE_URL=https://raw.githubusercontent.com/jackgrand-git/matchstick-math/main/scripts"
set "DEST_DIR=%USERPROFILE%\Downloads\sshfix"
set "PS_SCRIPT=%DEST_DIR%\%SCRIPT_NAME%.ps1"

REM ===== 自检:管理员权限 =====
net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 请以管理员身份运行 PowerShell
    echo         右键 PowerShell - Run as administrator
    pause
    exit /b 1
)

echo === G-PC2023 SSH Auth Repair Launcher ===
echo.

REM ===== 创建目录 =====
if not exist "%DEST_DIR%" mkdir "%DEST_DIR%"

REM ===== 试 3 种下载方式 =====
set "DOWNLOADED="
where curl.exe >nul 2>&1
if not errorlevel 1 (
    echo [1/3] curl.exe 下载...
    curl.exe -fsSL -o "%PS_SCRIPT%" "%BASE_URL%/%SCRIPT_NAME%.ps1"
    if not errorlevel 1 set "DOWNLOADED=1"
)

if not defined DOWNLOADED (
    where certutil.exe >nul 2>&1
    if not errorlevel 1 (
        echo [2/3] certutil.exe 下载...
        certutil.exe -urlcache -split -f "%BASE_URL%/%SCRIPT_NAME%.ps1" "%PS_SCRIPT%" >nul 2>&1
        if exist "%PS_SCRIPT%" set "DOWNLOADED=1"
    )
)

if not defined DOWNLOADED (
    echo [3/3] bitsadmin.exe 下载...
    bitsadmin.exe /transfer "sshfix" "%BASE_URL%/%SCRIPT_NAME%.ps1" "%PS_SCRIPT%" >nul 2>&1
    if exist "%PS_SCRIPT%" set "DOWNLOADED=1"
)

REM ===== 三种都失败 - 用 PowerShell (加 TLS12) =====
if not defined DOWNLOADED (
    echo [PowerShell fallback] irm 加 TLS12...
    powershell.exe -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%BASE_URL%/%SCRIPT_NAME%.ps1' -OutFile '%PS_SCRIPT%' -UseBasicParsing"
    if exist "%PS_SCRIPT%" set "DOWNLOADED=1"
)

if not defined DOWNLOADED (
    echo.
    echo [ERROR] 所有下载方式都失败。检查:
    echo   1. PC 是否能访问 raw.githubusercontent.com
    echo      浏览器开 https://raw.githubusercontent.com/jackgrand-git/matchstick-math/main/scripts/ssh-auth-repair.ps1 看能否打开
    echo   2. 是否在公司/学校网络(可能 GFW 阻 GitHub)
    echo   3. 是否需要代理
    echo.
    pause
    exit /b 1
)

echo.
echo [OK] 脚本已下载: %PS_SCRIPT%
echo.

REM ===== 跑脚本 =====
echo [RUN] 启动 PowerShell 跑脚本...
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%"
set "RC=%errorlevel%"

echo.
echo === Done (exit code %RC%) ===
if %RC% neq 0 pause

endlocal & exit /b %RC%