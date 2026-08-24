# ============================================================
#  G-PC2023 SSH 密码方案 — 快速设密码(管理员 PowerShell)
#
#  如果 key auth 装不上或大羊嫌麻烦,直接设密码走密码方案:
#  - 设 Administrator 密码
#  - 确保 PasswordAuthentication 是 yes(sshd 默认就是 yes)
#  - 大羊以后手动输密码 或 用 sshpass
#
#  ⚠️ 用法:
#    1. PowerShell (管理员) 跑这个脚本
#    2. 输新密码(交互式,不会显示)
#    3. 在 Mac mini: ssh Administrator@192.168.1.16
#    4. 输密码(本地输,不会发给 Gbolt)
#
#  Author: Gbolt (OpenClaw assistant)
#  Date:   2026-08-24
# ============================================================

$ErrorActionPreference = 'Stop'

Write-Host "=== G-PC2023 SSH 密码方案 - 设 Administrator 密码 ===" -ForegroundColor Cyan

# 1. 检查 Administrator 账户是否启用
$admin = Get-LocalUser -Name "Administrator" -ErrorAction SilentlyContinue
if (-not $admin) {
    Write-Host "❌ Administrator 账户不存在!" -ForegroundColor Red
    exit 1
}
if (-not $admin.Enabled) {
    Write-Host "⚠️  Administrator 账户当前是禁用状态,正在启用..." -ForegroundColor Yellow
    Enable-LocalUser -Name "Administrator"
    Write-Host "✅ 已启用" -ForegroundColor Green
}

# 2. 交互式设密码
Write-Host "`n接下来请输入新密码(输入时不显示):" -ForegroundColor Yellow
$securePwd = Read-Host -AsSecureString "新密码"
$securePwd2 = Read-Host -AsSecureString "再次输入"

# 验证两次一致
$bstr1 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePwd)
$pwd1 = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr1)
$bstr2 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePwd2)
$pwd2 = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr2)

if ($pwd1 -ne $pwd2) {
    Write-Host "❌ 两次密码不一致!" -ForegroundColor Red
    exit 1
}
if ($pwd1.Length -lt 8) {
    Write-Host "⚠️  密码少于 8 位(Windows 复杂密码要求:数字+字母+符号)继续..." -ForegroundColor Yellow
}

# 3. 设置密码
try {
    Set-LocalUser -Name "Administrator" -Password $securePwd -ErrorAction Stop
    Write-Host "✅ 密码设置成功" -ForegroundColor Green
} catch {
    Write-Host "❌ 密码设置失败: $_" -ForegroundColor Red
    exit 1
}

# 4. 确认 sshd_config PasswordAuthentication 是 yes(默认 yes,Windows OpenSSH)
$sshdConfig = "C:\ProgramData\ssh\sshd_config"
$pwLine = Select-String -Path $sshdConfig -Pattern "^\s*PasswordAuthentication" -ErrorAction SilentlyContinue
if (-not $pwLine) {
    Write-Host "✅ sshd_config 没显式禁密码认证(默认 yes)" -ForegroundColor Green
} elseif ($pwLine -match "no") {
    Write-Host "⚠️  sshd_config 里 PasswordAuthentication 是 no,改为 yes" -ForegroundColor Yellow
    (Get-Content $sshdConfig) -replace "PasswordAuthentication no", "PasswordAuthentication yes" | Set-Content $sshdConfig
    Write-Host "✅ 已修改" -ForegroundColor Green
} else {
    Write-Host "✅ PasswordAuthentication 已是 yes" -ForegroundColor Green
}

# 5. 重启 sshd
Write-Host "`n重启 sshd..." -ForegroundColor Yellow
Restart-Service sshd -Force
Start-Sleep -Seconds 2
$sshdStatus = Get-Service sshd
Write-Host "✅ sshd: $($sshdStatus.Status)"

Write-Host "`n=== 完成! ===" -ForegroundColor Green
Write-Host "在 Mac mini 跑测试(手动输密码):" -ForegroundColor Cyan
Write-Host "  ssh Administrator@192.168.1.16 'hostname; whoami; ipconfig'" -ForegroundColor White
Write-Host "`n⚠️ 密码要本地输,不会发给 Gbolt。" -ForegroundColor Yellow
Write-Host "如果要免密 SSH,跑 ssh-auth-repair.ps1(替代方案)" -ForegroundColor Gray