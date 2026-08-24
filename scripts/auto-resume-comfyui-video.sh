#!/bin/bash
# ============================================================
#  auto-resume-comfyui-video.sh
#
#  当 G-PC2023 上线时(ping 通),自动:
#  1. SSH 进 PC,跑 restart-comfyui.ps1
#  2. 等 ComfyUI API ready
#  3. 推 ltx2_small.py workflow
#  4. 轮询等视频生成完成
#  5. 下载 mp4 到 /tmp
#  6. 输出 macOS 路径 + 文件大小,准备好发大羊
#
#  用法(Mac mini 跑):
#    bash auto-resume-comfyui-video.sh
#
#  行为:
#  - 默认 ping poll 30s 一次, 持续最多 60 分钟
#  - PC 一回来立即触发整个链路
#  - 如果 ComfyUI 已起,跳过 restart 直接推 workflow
#
#  Author: Gbolt (OpenClaw assistant)
#  Date:   2026-08-24
# ============================================================

set -u

PC_IP="192.168.1.16"
PC_USER="Administrator"
PC_PASS="***"
SCRIPT_DIR="/Users/jackgrand/.openclaw/workspace/projects/matchstick-math/scripts"
LOG_PREFIX="/tmp/auto-resume"

mkdir -p "$LOG_PREFIX"

log() { echo "[$(date '+%H:%M:%S')] $*"; }

log "=== auto-resume-comfyui-video.sh ==="
log "PC: $PC_USER@$PC_IP"
log ""

# ===== 1. wait for PC online (ping every 15s, max 60 min) =====
log "[1/4] waiting for PC online..."
elapsed=0
max_wait=3600  # 60 min
while (( elapsed < max_wait )); do
    if ping -c 1 -W 2 "$PC_IP" >/dev/null 2>&1; then
        log "PC online ✅"
        break
    fi
    if (( elapsed % 60 == 0 )); then
        log "  still waiting ($elapsed s elapsed)..."
    fi
    sleep 15
    elapsed=$((elapsed + 15))
done
if (( elapsed >= max_wait )); then
    log "PC never came online in 60 min"
    exit 1
fi

# ===== 2. wait a bit more for full boot =====
sleep 10

# ===== 3. SCP restart script to PC =====
log "[2/4] SCP restart-comfyui.ps1 to PC"
if ! SCP_OUT=$(SCP_PASSWORD_ENV=1 bash -c "
    export SSH_ASKPASS=/tmp/askpass_pc.sh
    export SSH_ASKPASS_REQUIRE=force
    printf '#!/bin/sh\necho ${PC_PASS}\n' > /tmp/askpass_pc.sh
    chmod +x /tmp/askpass_pc.sh
    scp -o StrictHostKeyChecking=no -o BatchMode=no \
        '${SCRIPT_DIR}/restart-comfyui.ps1' \
        '${PC_USER}@${PC_IP}:C:/Users/Administrator/restart-comfyui.ps1' 2>&1
" 2>&1); then
    log "SCP failed: $SCP_OUT"
    exit 1
fi
log "  uploaded ✅"

# ===== 4. run restart on PC =====
log "[3/4] run restart on PC (this may take 30-60s)..."
PC_OUT=$(SCP_PASSWORD_ENV=1 bash -c "
    export SSH_ASKPASS=/tmp/askpass_pc.sh
    export SSH_ASKPASS_REQUIRE=force
    ssh -tt -o StrictHostKeyChecking=no -o BatchMode=no ${PC_USER}@${PC_IP} \
        'powershell -NoProfile -ExecutionPolicy Bypass -File C:\\Users\\Administrator\\restart-comfyui.ps1' 2>&1
")
echo "$PC_OUT" | grep -E "(\[OK\]|\[ERROR\]|port 8188|ComfyUI|GPU|killing)" | head -20
if ! echo "$PC_OUT" | grep -q "port 8188 OPEN"; then
    log "ComfyUI didn't come up cleanly:"
    echo "$PC_OUT" | tail -10
    exit 1
fi

# ===== 5. push workflow + wait for video =====
log "[4/4] push LTX-2 small workflow + wait for video..."
if ! OUT=$(SCP_PASSWORD_ENV=1 bash -c "
    export SSH_ASKPASS=/tmp/askpass_pc.sh
    export SSH_ASKPASS_REQUIRE=force
    python3 /tmp/ltx2_small.py
" 2>&1); then
    log "workflow push failed: $OUT"
    exit 1
fi
echo "$OUT" | grep -E "(prompt_id|VIDEO|saved|err|ERROR|✅|❌)" | head -10

# ===== 6. extract video file =====
VIDEO_PATH=$(echo "$OUT" | grep -oE "/tmp/matchstick_ltx2_small_[0-9]+\.mp4" | head -1)
if [ -z "$VIDEO_PATH" ] || [ ! -f "$VIDEO_PATH" ]; then
    log "no video file found in output"
    log "raw output:"
    echo "$OUT" | tail -20
    exit 1
fi

VIDEO_SIZE=$(stat -f '%z' "$VIDEO_PATH" 2>/dev/null || stat -c '%s' "$VIDEO_PATH")
log ""
log "=== VIDEO READY ==="
log "path: $VIDEO_PATH"
log "size: $((VIDEO_SIZE / 1024)) KB ($((VIDEO_SIZE / 1024 / 1024)) MB)"
log ""
log "ready to send to 大羊 (image attachment in feishu message)"