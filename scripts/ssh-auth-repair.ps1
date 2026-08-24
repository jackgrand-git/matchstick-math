# ============================================================
#  G-PC2023 SSH Key Auth 一站式修复(管理员 PowerShell)
#  自动诊断 + 修复 authorized_keys 配置
#
#  常见 Windows OpenSSH 问题:
#    1. authorized_keys 不存在 / 空
#    2. 文件权限太松(其他用户可读 → sshd 拒)
#    3. .ssh 目录权限太松
#    4. 文件含 BOM / 多余换行
#    5. sshd_config PubkeyAuthentication 没显式 yes
#
#  Author: Gbolt (OpenClaw assistant)
#  Date:   2026-08-24
# ============================================================

$ErrorActionPreference = 'Stop'

Write-Host "=== G-PC2023 SSH Key Auth 一站式修复 ===" -ForegroundColor Cyan

# Mac mini 公钥(从 ~/.ssh/id_ed25519.pub,内容固定)
$MacMiniPubKey = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID7iI3d5x4UIWgJAaIGKrNzvBM9D3fOHRpmiLNqLD5yd gbolt@macmini'

$userHome = "C:\Users\Administrator"
$sshDir = Join-Path $userHome ".ssh"
$authPath = Join-Path $sshDir "authorized_keys"

Write-Host "`n[1/6] 诊断现状..." -ForegroundColor Yellow

# 1. 检查 Administrator 用户是否存在
$adminUser = Get-LocalUser -Name "Administrator" -ErrorAction SilentlyContinue
if (-not $adminUser) {
    Write-Host "  ❌ Administrator 用户不存在!" -ForegroundColor Red
    exit 1
}
Write-Host "  ✅ Administrator 用户存在 (Enabled=$($adminUser.Enabled))"

# 2. 检查 .ssh 目录
if (-not (Test-Path $sshDir)) {
    Write-Host "  ⚠️  .ssh 目录不存在,即将创建" -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $sshDir -Force | Out-Null
    Write-Host "  ✅ 已创建 $sshDir"
} else {
    Write-Host "  ✅ .ssh 目录已存在"
}

# 3. 检查 authorized_keys
$needsWrite = $true
if (Test-Path $authPath) {
    $existing = Get-Content $authPath -Raw -ErrorAction SilentlyContinue
    if ($existing -match [regex]::Escape($MacMiniPubKey)) {
        Write-Host "  ✅ authorized_keys 已包含 Mac mini 公钥"
        $needsWrite = $false
    } else {
        Write-Host "  ⚠️  authorized_keys 已存在但内容不含 Mac mini 公钥,准备覆盖" -ForegroundColor Yellow
    }
} else {
    Write-Host "  ⚠️  authorized_keys 不存在,即将创建" -ForegroundColor Yellow
}

Write-Host "`n[2/6] 写入公钥..." -ForegroundColor Yellow
if ($needsWrite) {
    # 用 utf8NoBOM 编码(Windows OpenSSH 对 BOM 严格,带 BOM 会拒)
    $MacMiniPubKey | Out-File -FilePath $authPath -Encoding utf8NoBOM -NoNewline
    Write-Host "  ✅ 公钥已写入 (utf8NoBOM,无 BOM 无末尾换行)"
} else {
    Write-Host "  ⏭️  跳过(已存在)"
}

Write-Host "`n[3/6] 修复权限(Windows OpenSSH 严格要求)..." -ForegroundColor Yellow
#  authorized_keys: 只允许 SYSTEM + Administrator 完全控制,其他都不能有
icacls $authPath /inheritance:r /grant "SYSTEM:(F)" /grant "Administrator:(F)" 2>&1 | Out-Null
#  .ssh 目录: 同上
icacls $sshDir /inheritance:r /grant "SYSTEM:(F)" /grant "Administrator:(F)" 2>&1 | Out-Null
Write-Host "  ✅ ACL 已修复 (SYSTEM + Administrator only)"

Write-Host "`n[4/6] 检查 sshd_config 关键项..." -ForegroundColor Yellow
$sshdConfig = "C:\ProgramData\ssh\sshd_config"
$pubKeyLine = Select-String -Path $sshdConfig -Pattern "^\s*PubkeyAuthentication" -ErrorAction SilentlyContinue
if ($pubKeyLine -and $pubKeyLine -notmatch "yes") {
    Write-Host "  ⚠️  sshd_config 里 PubkeyAuthentication 没显式 yes, 改为 yes" -ForegroundColor Yellow
    # 加一行
    Add-Content $sshdConfig "`nPubkeyAuthentication yes"
    Write-Host "  ✅ 已加 PubkeyAuthentication yes 到 sshd_config"
} else {
    Write-Host "  ✅ PubkeyAuthentication 已是 yes(或没显式禁)"
}

Write-Host "`n[5/6] 重启 sshd 服务..." -ForegroundColor Yellow
Restart-Service sshd -Force
Start-Sleep -Seconds 2
$sshdStatus = Get-Service sshd
Write-Host "  ✅ sshd: $($sshdStatus.Status)"

Write-Host "`n[6/6] 验证..." -ForegroundColor Yellow
Get-Content $authPath
Write-Host ""
Write-Host "ACL authorized_keys:" -ForegroundColor Gray
icacls $authPath
Write-Host ""
Write-Host "ACL .ssh:" -ForegroundColor Gray
icacls $sshDir

Write-Host "`n=== 完成! ===" -ForegroundColor Green
Write-Host "在 Mac mini 跑测试(免密):" -ForegroundColor Cyan
Write-Host "  ssh Administrator@192.168.1.16 'hostname; whoami; ipconfig'" -ForegroundColor White
Write-Host ""
Write-Host "如果还失败,贴 ssh 客户端 verbose 日志:" -ForegroundColor Yellow
Write-Host "  ssh -vvv Administrator@192.168.1.16 'echo test'" -ForegroundColor White