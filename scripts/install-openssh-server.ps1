# ============================================================
#  G-PC2023 OpenSSH Server Install (管理员 PowerShell)
#  Run as Administrator (右键 PowerShell → Run as administrator)
#
#  用途: 让 Gbolt 从 Mac mini SSH 进 PC,远程管服务
#  Author: Gbolt (OpenClaw assistant)
#  Date:   2026-08-23
# ============================================================

Write-Host "=== G-PC2023 OpenSSH Server 安装 ===" -ForegroundColor Cyan

# 1. 装 OpenSSH Server(Windows 10 1809+ 自带)
Write-Host "`n[1/5] 安装 OpenSSH Server..." -ForegroundColor Yellow
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0

# 2. 启动 sshd 服务 + 设开机自启
Write-Host "`n[2/5] 启动 sshd 服务..." -ForegroundColor Yellow
Start-Service sshd
Set-Service -Name sshd -StartupType 'Automatic'

# 3. 防火墙开 22 端口(可能已有规则,这里 idempotent 重建)
Write-Host "`n[3/5] 防火墙开放 22 端口..." -ForegroundColor Yellow
$rule = Get-NetFirewallRule -Name sshd -ErrorAction SilentlyContinue
if (-not $rule) {
    New-NetFirewallRule -Name sshd `
        -DisplayName 'OpenSSH Server (sshd)' `
        -Enabled True -Direction Inbound `
        -Protocol TCP -Action Allow `
        -LocalPort 22
    Write-Host "  新建防火墙规则 sshd" -ForegroundColor Green
} else {
    Write-Host "  防火墙规则已存在,跳过" -ForegroundColor Gray
}

# 4. (可选) 配置 SSH key auth(Mac mini 公钥)
Write-Host "`n[4/5] SSH key auth 配置(可选,推荐)" -ForegroundColor Yellow
$authKeysPath = "$env:USERPROFILE\.ssh\authorized_keys"
$macMiniKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqGboltMacMiniKeyPlaceholder== gbolt@macmini"

if (-not (Test-Path $authKeysPath)) {
    New-Item -ItemType File -Path $authKeysPath -Force | Out-Null
}

# 提示用户怎么加公钥
Write-Host "  复制 Mac mini 的公钥到 authorized_keys:" -ForegroundColor Gray
Write-Host "    (在 Mac mini 跑) cat ~/.ssh/id_ed25519.pub | clip" -ForegroundColor Cyan
Write-Host "    (在 PC 上) 打开 $authKeysPath" -ForegroundColor Cyan
Write-Host "    把公钥贴进去(一行),保存" -ForegroundColor Cyan

# 5. 验证
Write-Host "`n[5/5] 验证安装..." -ForegroundColor Yellow
Get-Service sshd
Get-NetFirewallRule -Name sshd

Write-Host "`n=== 完成!在 Mac mini 跑测试:" -ForegroundColor Green
Write-Host "  ssh Administrator@192.168.1.16 'echo hello from PC'" -ForegroundColor Cyan
Write-Host "`n如果提示密码,输入 Windows 账户密码(默认 Administrator 账户)" -ForegroundColor Yellow
Write-Host "`n⚠️  如果 sshd 启动失败,检查:" -ForegroundColor Yellow
Write-Host "    Get-EventLog -LogName Application -Source OpenSSH -Newest 20" -ForegroundColor Cyan