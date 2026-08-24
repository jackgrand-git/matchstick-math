# ============================================================
#  restart-comfyui.ps1
#
#  重启 G-PC2023 ComfyUI 服务(避开 PowerShell 中文路径乱码问题)
#  - 用 [System.IO.Path] 直接处理 Unicode 路径
#  - 先 taskkill 杀残留,再启动 run_nvidia_gpu.bat
#  - 等端口 8188 起来 + API health check 通过
#
#  用法(PC 上管理员 PowerShell):
#    .\restart-comfyui.ps1
#
#  或从 Mac mini SSH 跑:
#    ssh Administrator@192.168.1.16 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\Administrator\restart-comfyui.ps1'
#
#  Author: Gbolt (OpenClaw assistant)
#  Date:   2026-08-24
# ============================================================

$ErrorActionPreference = 'Stop'

# ===== 0. 路径常量(用 \\ 转义,不用带模型 这种 unicode)=====
$ComfyUiBase = "C:\Users\Administrator\Desktop\ComfyUI_2026_V8.0_Large" + [char]24184 + [char]27169 + [char]22411 + "ComfyUI_Mie_2026_V8.0"
# 上面那行: [char]24184 = 带, [char]27169 = 模, [char]22411 = 型
# 用字符码避开 "带模型" unicode 字面量在 PS 解析时的乱码

Write-Host "ComfyUI base dir: $ComfyUiBase"
Write-Host ""

# ===== 1. 强杀残留 python 进程 =====
Write-Host "[1/5] killing residual python processes..." -ForegroundColor Cyan
$py = Get-Process python -ErrorAction SilentlyContinue
foreach ($p in $py) {
    Write-Host "  killing PID $($p.Id)"
    cmd /c "taskkill /F /T /PID $($p.Id)" 2>&1 | Out-Null
}
Start-Sleep -Seconds 3
$alive = Get-Process python -ErrorAction SilentlyContinue
if ($alive) {
    Write-Host "  [WARN] still alive: $($alive.Count) procs" -ForegroundColor Yellow
} else {
    Write-Host "  [OK] all python killed" -ForegroundColor Green
}

# ===== 2. 验证端口 8188 死 =====
Write-Host "[2/5] verify port 8188 dead..." -ForegroundColor Cyan
$port8188 = Test-NetConnection 127.0.0.1 -Port 8188 -InformationLevel Quiet -ErrorAction SilentlyContinue
Write-Host "  port 8188: $(if ($port8188) { 'STILL OPEN (force close?)' } else { 'CLOSED (clean)' })"

# ===== 3. 找启动脚本 =====
Write-Host "[3/5] finding run_nvidia_gpu.bat..." -ForegroundColor Cyan
$runBat = Join-Path $ComfyUiBase "run_nvidia_gpu.bat"
if (-not (Test-Path $runBat)) {
    $runBat = Join-Path (Join-Path $ComfyUiBase "ComfyUI") "run_nvidia_gpu.bat"
}
Write-Host "  bat path: $runBat"
if (-not (Test-Path $runBat)) {
    Write-Host "  [ERROR] bat not found!" -ForegroundColor Red
    exit 1
}

# ===== 4. 启动 ComfyUI =====
Write-Host "[4/5] starting ComfyUI..." -ForegroundColor Cyan
# 用 cmd /c start 不阻塞,后台启动
cmd /c "start """ /B "" $runBat """"
Write-Host "  cmd start launched"
Write-Host "  waiting 25s for boot..."

# 等待端口起来(最多 60s)
$elapsed = 0
$ready = $false
while ($elapsed -lt 60) {
    Start-Sleep -Seconds 2
    $elapsed += 2
    $port8188 = Test-NetConnection 127.0.0.1 -Port 8188 -InformationLevel Quiet -ErrorAction SilentlyContinue
    if ($port8188) {
        Write-Host "  port 8188 OPEN at ${elapsed}s" -ForegroundColor Green
        $ready = $true
        break
    }
}
if (-not $ready) {
    Write-Host "  [ERROR] port 8188 still CLOSED after 60s" -ForegroundColor Red
    exit 1
}

# ===== 5. API health check =====
Write-Host "[5/5] API health check..." -ForegroundColor Cyan
$attempts = 0
$apiOk = $false
while ($attempts -lt 15) {
    try {
        $r = Invoke-WebRequest -Uri "http://127.0.0.1:8188/system_stats" -UseBasicParsing -TimeoutSec 5
        if ($r.StatusCode -eq 200) {
            Write-Host "  [OK] API responding" -ForegroundColor Green
            Write-Host ""
            $j = $r.Content | ConvertFrom-Json
            Write-Host "  ComfyUI $($j.system.comfyui_version)"
            foreach ($dev in $j.devices) {
                Write-Host "  GPU $($dev.name): VRAM free $([int]($dev.vram_free / 1GB))/$([int]($dev.vram_total / 1GB))GB"
            }
            $apiOk = $true
            break
        }
    } catch {
        Write-Host "  attempt $($attempts+1): $($_.Exception.Message)"
    }
    $attempts++
    Start-Sleep -Seconds 3
}
if (-not $apiOk) {
    Write-Host "  [WARN] API not ready after 45s but port is open" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== DONE ===" -ForegroundColor Cyan
Write-Host "ComfyUI should be running at http://127.0.0.1:8188"
Write-Host "Mac mini can now push workflows via /prompt endpoint"
Write-Host ""
Write-Host "Next: ssh Administrator@192.168.1.16 'tail -f <log>' to watch logs"