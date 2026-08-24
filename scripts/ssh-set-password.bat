@echo off
REM ============================================================
REM  G-PC2023 SSH Set Password - .bat Launcher (Windows 10+)
REM
REM  备选方案:不走 SSH key auth,直接给 Administrator 设密码
REM  后续在 Mac mini 手动输密码 或 用 sshpass
REM
REM  用法:
REM    1. PC 上右键 PowerShell → Run as administrator
REM    2. cd 到脚本目录
REM    3. 跑 .\ssh-set-password.bat
REM    4. 提示时输新密码(2 次,不显示)
REM    5. Mac mini: ssh Administrator@192.168.1.16 (手动输密码)
REM
REM  Author: Gbolt (OpenClaw assistant)
REM  Date:   2026-08-24
REM ============================================================

setlocal EnableExtensions

echo === G-PC2023 SSH Password Setup ===
echo.

REM ===== 自检:管理员权限 =====
net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 请以管理员身份运行 PowerShell
    echo         右键 PowerShell - Run as administrator
    pause
    exit /b 1
)

REM ===== 检查 Administrator 用户 =====
net user Administrator >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Administrator 用户不存在!
    net user
    pause
    exit /b 1
)
echo [OK] Administrator 用户存在

REM ===== 启用账户(如果禁用) =====
net user Administrator | findstr /C:"账户已禁用" /C:"Account active" >nul 2>&1
net user Administrator | findstr /C:"否" >nul 2>&1
if not errorlevel 1 (
    echo [WARN] Administrator 账户禁用,启用...
    net user Administrator /active:yes
    echo [OK] 已启用
)

REM ===== 交互式设密码(PS 走 Read-Host -AsSecureString) =====
echo.
echo 请输入新密码(输入时不可见,Windows 复杂密码要求 8+ 位,含数字+字母):
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ^
    "$ErrorActionPreference='Stop';" ^
    "$pwd1 = Read-Host '新密码' -AsSecureString;" ^
    "$pwd2 = Read-Host '再次输入' -AsSecureString;" ^
    "$b1=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($pwd1);$s1=[Runtime.InteropServices.Marshal]::PtrToStringAuto($b1);" ^
    "$b2=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($pwd2);$s2=[Runtime.InteropServices.Marshal]::PtrToStringAuto($b2);" ^
    "if($s1 -ne $s2){Write-Host '[ERROR] 两次密码不一致' -ForegroundColor Red; exit 1};" ^
    "if($s1.Length -lt 8){Write-Host '[WARN] 密码少于 8 位' -ForegroundColor Yellow};" ^
    "try{ Set-LocalUser -Name 'Administrator' -Password $pwd1 -ErrorAction Stop; Write-Host '[OK] 密码设置成功' -ForegroundColor Green }" ^
    "catch{ Write-Host \"[ERROR] $_\" -ForegroundColor Red; exit 1 }"

if errorlevel 1 (
    echo.
    echo [ERROR] 设密码失败,见上方 PS 错误
    pause
    exit /b 1
)

REM ===== 确认 sshd_config PasswordAuthentication 是 yes =====
echo.
echo 检查 sshd_config PasswordAuthentication...
powershell.exe -NoProfile -Command ^
    "$path='C:\ProgramData\ssh\sshd_config';" ^
    "$line = Select-String -Path $path -Pattern '^\s*PasswordAuthentication' -ErrorAction SilentlyContinue;" ^
    "if($line -and $line -match 'no'){" ^
    "  Write-Host '[WARN] sshd_config PasswordAuthentication=no,改为 yes' -ForegroundColor Yellow;" ^
    "  (Get-Content $path) -replace 'PasswordAuthentication no','PasswordAuthentication yes' | Set-Content $path;" ^
    "  Restart-Service sshd -Force;" ^
    "  Write-Host '[OK] 已修改' -ForegroundColor Green" ^
    "} else { Write-Host '[OK] 默认就是 yes (或没显式禁)' -ForegroundColor Green }"

REM ===== 重启 sshd =====
echo.
echo 重启 sshd...
powershell.exe -NoProfile -Command "Restart-Service sshd -Force; Start-Sleep -Seconds 2; (Get-Service sshd).Status"
echo.

echo === 完成! ===
echo.
echo Mac mini 测试:
echo   ssh Administrator@192.168.1.16 "hostname; whoami; ipconfig"
echo.
echo 然后输密码(本地输,不会发我)。
echo.
pause

endlocal