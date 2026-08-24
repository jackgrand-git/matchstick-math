# ============================================================
#  ssh-fix-administrators-authorized-keys.ps1
#
#  Windows OpenSSH 经典坑:sshd_config 默认有两条 AuthorizedKeysFile
#
#    # The default is to check both .ssh/authorized_keys and .ssh/authorized_keys2
#    # but this is overridden so installations will only check .ssh/authorized_keys
#    AuthorizedKeysFile  .ssh/authorized_keys
#
#    Match Group administrators
#        AuthorizedKeysFile  __PROGRAMDATA__/ssh/administrators_authorized_keys
#
#  第二条覆盖第一条 — sshd 实际读 C:\ProgramData\ssh\administrators_authorized_keys
#  不是 C:\Users\<user>\.ssh\authorized_keys !
#
#  坑:把 Mac mini 公钥写到 C:\Users\Administrator\.ssh\authorized_keys 后
#  sshd 完全不读(sshd 跑成 SYSTEM,用户 home 不一定生效)
#  表现为:Permission denied (publickey,password,keyboard-interactive)
#
#  Fix:把公钥同时写到 Administrators 共享位置
#
#  Author: Gbolt (OpenClaw assistant)
#  Date:   2026-08-24
# ============================================================

$ErrorActionPreference = 'Stop'

# Mac mini 公钥(从 ~/.ssh/id_ed25519.pub,内容固定)
$MacMiniPubKey = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID7iI3d5x4UIWgJAaIGKrNzvBM9D3fOHRpmiLNqLD5yd gbolt@macmini'

# 路径
$UserAuthDir = "C:\Users\Administrator\.ssh"
$UserAuthKeys = "$UserAuthDir\authorized_keys"
$AdminAuthKeys = "C:\ProgramData\ssh\administrators_authorized_keys"

Write-Host "=== Windows OpenSSH sshd_config 双 AuthorizedKeysFile 修复 ===" -ForegroundColor Cyan
Write-Host ""

# 1. 创建用户 .ssh 目录(为以后 ssh -i 单独使用方便)
if (-not (Test-Path $UserAuthDir)) {
    New-Item -ItemType Directory -Path $UserAuthDir -Force | Out-Null
    Write-Host "[1/6] 创建 $UserAuthDir" -ForegroundColor Green
} else {
    Write-Host "[1/6] $UserAuthDir 已存在"
}

# 2. 写用户级 authorized_keys(utf8NoBOM,PS 6+/Win11 才认 utf8NoBOM;PS 5.1 用 .NET API)
[System.IO.File]::WriteAllText($UserAuthKeys, $MacMiniPubKey, [System.Text.UTF8Encoding]::new($false))
Write-Host "[2/6] 写入 $UserAuthKeys" -ForegroundColor Green

# 3. 写 Administrators 共享位置(sshd 实际读这里!)
[System.IO.File]::WriteAllText($AdminAuthKeys, $MacMiniPubKey, [System.Text.UTF8Encoding]::new($false))
Write-Host "[3/6] 写入 $AdminAuthKeys ← sshd 实际读这个" -ForegroundColor Green

# 4. 修 ACL(用户级:只 SYSTEM + Administrator 全权)
icacls $UserAuthKeys /inheritance:r /grant "SYSTEM:(F)" /grant "Administrator:(F)" 2>&1 | Out-Null
Write-Host "[4/6] ACL: 用户级 (SYSTEM + Administrator only)"

# 5. 修 ACL(共享级:只 SYSTEM + Administrators group 全权 — sshd 跑成 SYSTEM 验证)
icacls $AdminAuthKeys /inheritance:r /grant "SYSTEM:(F)" /grant "BUILTIN\Administrators:(F)" 2>&1 | Out-Null
Write-Host "[5/6] ACL: 共享级 (SYSTEM + BUILTIN\Administrators only)"

# 6. 重启 sshd 让配置生效
Write-Host ""
Restart-Service sshd -Force
Start-Sleep -Seconds 2
$sshd = Get-Service sshd
Write-Host "[6/6] sshd: $($sshd.Status) / StartType: $($sshd.StartType)" -ForegroundColor Green

Write-Host ""
Write-Host "=== 验证 ===" -ForegroundColor Cyan

# sshd_config
Write-Host "sshd_config AuthorizedKeysFile 两条:"
Select-String -Path "C:\ProgramData\ssh\sshd_config" -Pattern "^\s*AuthorizedKeysFile" | ForEach-Object { Write-Host "  $($_.Line)" }

# 验证文件内容
foreach $content = Get-Content $AdminAuthKeys -Raw
if ($content -match "ssh-ed25519") {
    Write-Host ""
    Write-Host "✅ $AdminAuthKeys 包含 SSH key ($content.Length bytes)" -ForegroundColor Green
} else {
    Write-Host "❌ $AdminAuthKeys 不包含 key"
    exit 1
}

Write-Host ""
Write-Host "=== 完成 ===" -ForegroundColor Cyan
Write-Host "在 Mac mini 测试:" -ForegroundColor White
Write-Host "  ssh -o StrictHostKeyChecking=no Administrator@192.168.1.16 'hostname'" -ForegroundColor White
Write-Host ""
Write-Host "应该免密。如果还失败:" -ForegroundColor Yellow
Write-Host "  1. 检查 sshd_config 是否真的有上面那两条 AuthorizedKeysFile" -ForegroundColor Gray
Write-Host "  2. 检查 ACL (icacls $AdminAuthKeys)" -ForegroundColor Gray
Write-Host "  3. 看 sshd 日志: Get-WinEvent -LogName OpenSSH/Operational -MaxEvents 20" -ForegroundColor Gray