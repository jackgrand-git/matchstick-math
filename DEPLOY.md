# matchstick-math 部署运维手册

> Author: Gbolt (OpenClaw assistant)
> Last updated: 2026-08-24
> Scope: 把 matchstick-math 这个 Taro 4 H5 项目的部署 / 运维 / 踩坑经验沉淀下来

## 目录

- [1. 部署架构](#1-部署架构)
- [2. 一键部署到 Vercel](#2-一键部署到-vercel)
- [3. ⚠️ GFW 阻 Vercel IP — Cloudflare Workers 反代方案](#3-️-gfw-阻-vercel-ip--cloudflare-workers-反代方案)
- [4. CI 踩坑 + 修复](#4-ci-踩坑--修复)
- [5. SSH 踩坑 + 修复](#5-ssh-踩坑--修复)
- [6. matchstick-math vs G-PC2023 PC 协同](#6-matchstick-math-vs-g-pc2023-pc-协同)
- [7. 常见 Vercel 部署问题诊断](#7-常见-vercel-部署问题诊断)

---

## 1. 部署架构

```
开发者(大羊)
  ↓ git push origin main
GitHub (jackgrand-git/matchstick-math)
  ↓ webhook
  ├─→ GitHub Actions CI (.github/workflows/ci.yml)
  │    ├─ pnpm install
  │    ├─ pnpm lint (ESLint)
  │    ├─ pnpm typecheck (tsc --noEmit)
  │    ├─ pnpm test (6000 关 Vitest)
  │    ├─ pnpm build:h5 → dist/ artifact
  │    └─ Upload build artifact
  │
  └─→ Vercel GitHub App (auto deploy)
       ├─ pnpm install
       ├─ pnpm build:h5
       ├─ Serve dist/ on matchstick-math.vercel.app
       └─ (GFW 阻:国内访问不通,见 §3)

国内用户
  ↓ 浏览器
Cloudflare Workers (matchstick-math-proxy.<账号>.workers.dev)
  ↓ 反代
Vercel matchstick-math.vercel.app
  ↓
matchstick-math H5 bundle (Taro 4 + React)
```

---

## 2. 一键部署到 Vercel

**前提**: GitHub repo 已有 `vercel.json`(本 repo 已 commit)。

### 步骤

1. 打开 https://vercel.com/new
2. **Continue with GitHub** → 授权 Vercel GitHub App
3. **Import** `jackgrand-git/matchstick-math` repo
4. Vercel 自动从 `vercel.json` 读 build 配置:
   ```json
   {
     "buildCommand": "pnpm install --frozen-lockfile && pnpm build:h5",
     "outputDirectory": "dist",
     "framework": null,
     "cleanUrls": true,
     "trailingSlash": false,
     "rewrites": [
       { "source": "/(.*)", "destination": "/index.html" }
     ]
   }
   ```
5. **Deploy** → 1-2 分钟拿到 `https://matchstick-math.vercel.app`

### 之后

- `git push origin main` → GitHub Actions CI 跑(7 步:lint/typecheck/test/build/artifacts)+ Vercel auto-redeploy
- Vercel bot 在每个 commit 写 commit status(在 GitHub 上看 ✅/❌)

### Vercel CLI 备用

```bash
# 安装
brew install vercel   # Mac

# login(浏览器授权,一次)
vercel login

# 列项目
vercel ls

# 查项目详情(env vars / domains)
vercel inspect matchstick-math

# 看 build log
vercel logs matchstick-math --build

# 手动 redeploy
vercel redeploy matchstick-math

# 列环境变量
vercel env ls matchstick-math
```

> **注**:Vercel CLI 需要 `vercel login` 或 `--token $VERCEL_TOKEN`(去 https://vercel.com/account/tokens 创建)。

---

## 3. ⚠️ GFW 阻 Vercel IP — Cloudflare Workers 反代方案

### 现象

- Vercel 用 Cloudflare CDN,全球边缘节点 IP 段经常变
- GFW 部分阻部分放行 → 同一 URL 不同地区/网络结果不同
- 大羊本地能开,其他电脑(可能公司/家里)打不开
- Mac mini 出站到 Vercel 完全 timeout(`4.78.139.50:443` ECONNREFUSED)
- web_fetch 也 timeout

### 解决:Cloudflare Workers 反向代理

CF 自己的 edge 节点(`*.workers.dev`)在 GFW 友好列表,反代到 Vercel 即可。

#### Step 1: 注册 Cloudflare 账号

https://dash.cloudflare.com/sign-up → 邮箱注册(免费)

#### Step 2: 创建 Worker

- 左侧 **Workers & Pages** → **Create**
- 选 **Create Worker**
- Name: `matchstick-math-proxy` → Deploy
- 点 **Edit Code**

#### Step 3: 粘贴代码

```javascript
const UPSTREAM = 'matchstick-math.vercel.app';
const STATIC_RE = /\.(js|css|woff2?|ttf|png|jpg|jpeg|gif|svg|ico|webp)(\?.*)?$/i;

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);

    // CORS 预检
    if (request.method === 'OPTIONS') {
      return new Response(null, {
        headers: {
          'Access-Control-Allow-Origin': '*',
          'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
          'Access-Control-Allow-Headers': '*',
          'Access-Control-Max-Age': '86400',
        },
      });
    }

    // 缓存命中
    const cache = caches.default;
    if (request.method === 'GET' && STATIC_RE.test(url.pathname)) {
      const cached = await cache.match(request);
      if (cached) return cached;
    }

    // 反代
    const targetUrl = new URL(url.pathname + url.search, 'https://' + UPSTREAM);
    const newHeaders = new Headers(request.headers);
    newHeaders.set('Host', UPSTREAM);
    newHeaders.set('X-Forwarded-Host', UPSTREAM);
    newHeaders.set('X-Forwarded-Proto', 'https');

    let response;
    try {
      response = await fetch(targetUrl, {
        method: request.method,
        headers: newHeaders,
        body: request.body,
        redirect: 'follow',
      });
    } catch (err) {
      return new Response(
        `<!DOCTYPE html><html><head><meta charset="utf-8"><title>matchstick-math 暂时不可用</title>
        <style>body{font-family:sans-serif;max-width:600px;margin:50px auto;padding:20px;text-align:center}
        h1{color:#c00}p{color:#666}</style></head><body>
        <h1>🔧 暂时连不上 Vercel</h1>
        <p>后台(${UPSTREAM})暂时没响应,可能正在重新部署。</p>
        <p><a href="javascript:location.reload()">点此刷新</a></p>
        </body></html>`,
        { status: 502, headers: { 'Content-Type': 'text/html; charset=utf-8' } }
      );
    }

    const respHeaders = new Headers(response.headers);
    respHeaders.set('Access-Control-Allow-Origin', '*');

    if (request.method === 'GET' && STATIC_RE.test(url.pathname) && response.status === 200) {
      respHeaders.set('Cache-Control', 'public, max-age=3600');
      ctx.waitUntil(cache.put(request, new Response(response.clone().body, {
        status: response.status, headers: respHeaders,
      })));
    } else {
      respHeaders.set('Cache-Control', 'no-cache, must-revalidate');
    }

    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers: respHeaders,
    });
  },
};
```

#### Step 4: 拿 URL

保存部署后:
```
https://matchstick-math-proxy.<大羊 CF 账号>.workers.dev
```

**这就是大羊给娃玩的测试地址**。任何网络都能通(CF 自己的 edge 节点 GFW 不阻)。

#### Step 5: 测试

- 浏览器打开 `https://matchstick-math-proxy.<账号>.workers.dev/`
- 看到 "火柴棍数学" 标题 + 游戏 UI
- 手机 4G 试 → 也通
- 分享给朋友 → 也通

#### 进阶:绑自定义域名(如果你有)

Workers → Settings → Triggers → Add Custom Domain → 输入 `matchstick.dayang.com` → 跟着 DNS 提示加 CNAME。

---

## 4. CI 踩坑 + 修复

### 坑 1: `TS2688: Cannot find type definition file for 'node'`

**症状**:GitHub Actions CI 5 个 run 全 fail。
**根因**:`tsconfig.json` 的 `types: ["@tarojs/taro", "node", "vitest/globals"]` 声明了 `"node"`,但 `@types/node` 没在 devDependencies。
**修复**:
```bash
pnpm add -D @types/node@^22
git add package.json pnpm-lock.yaml
git commit -m "ci: 加 @types/node 修 TS2688 错误"
git push
```

**坑点**: Node 22(项目用)+ `@types/node@^22` 必须匹配。

### 坑 2: GitHub Actions runner 升到 Node 24

**症状**:`Node.js 20 is deprecated` 警告(不是 error,只是 info)
**根因**:GH Actions 默认 runner 升到 Node 24
**影响**:无(仍然兼容 Node 20-24),但看到警告可能焦虑
**可选修法**:`actions/setup-node@v4` 显式锁 `node-version: '22'`

### 坑 3: dist 目录 .swc/ 被 commit

**症状**:`git status` 一直有 `?? .swc/`
**修法**:`echo ".swc/" >> .gitignore` + commit
**说明**:.swc/ 是 Taro 4 build 缓存目录(类似 .next/),应该忽略

### 坑 4: Vercel framework 自动检测

**症状**:Vercel 把 matchstick-math 当 "Other" 框架,但有些 npm 依赖让它猜错
**修法**:`vercel.json` 显式 `framework: null`(Vercel 按自定义配置跑)

### 坑 5: Vercel build size warning

**症状**:`WARNING in entrypoint size limit (244 KiB)` Taro 4 H5 bundle 406 KiB
**影响**:仅警告,不阻塞部署,但首屏加载慢
**修法**(可选):
- Taro 配置 `compiler: 'webpack5'` 加 `optimization.splitChunks` 拆 vendor
- 用 `babel-plugin-import` 减小 antd-mobile 体积
- 当前不做(MVP 阶段)

---

## 5. SSH 踩坑 + 修复

PC 远程管理详细见 `scripts/ssh-auth-repair.ps1` + `ssh-fix-administrators-authorized-keys.ps1` 注释。这里总结关键点:

### 坑 A: PowerShell 5.1 不识别 `utf8NoBOM`

**症状**:`Set-Content : 无法将标识符名称 utf8NoBOM`
**根因**:Win10 自带 PS 5.1(.NET Framework),`utf8NoBOM` 是 PS 6+ 的值
**修法**:用 .NET API
```powershell
[System.IO.File]::WriteAllText($path, $content, [System.Text.UTF8Encoding]::new($false))
```

### 坑 B: Windows OpenSSH sshd_config 双 AuthorizedKeysFile

**症状**:把公钥写到 `C:\Users\Administrator\.ssh\authorized_keys`,SSH key auth Permission denied
**根因**:`sshd_config` 默认有两条 AuthorizedKeysFile:
```
AuthorizedKeysFile  .ssh/authorized_keys
Match Group administrators
    AuthorizedKeysFile  __PROGRAMDATA__/ssh/administrators_authorized_keys
```
第二条覆盖第一条!sshd 跑成 SYSTEM 读 Administrators 共享位置。
**修法**:写两个位置:
1. `C:\Users\Administrator\.ssh\authorized_keys`(utf8NoBOM)
2. `C:\ProgramData\ssh\administrators_authorized_keys`(主,sshd 实际读这个)
**ACL**:`SYSTEM + Administrator(或 BUILTIN\Administrators)全权`

详见 `scripts/ssh-fix-administrators-authorized-keys.ps1`。

### 坑 C: 中文路径 PowerShell 解析乱码

**症状**:`ComfyUI_2026_V8.0_Large带模型` 这种路径在 PowerShell 解析成 `甯︽ā鍨媆`
**根因**:Windows PS 用本地代码页(中文 GBK),SSH 客户端用 UTF-8,中间转换炸
**修法**:
- 用字符码替代:`[char]24184 + [char]27169 + [char]22411` = "带模型"
- 或用 `cmd /c` 走 cmd.exe(它对中文路径更稳)
- 或 scp 上传 PS 脚本(SSH 字节流不带本地代码页问题)

详见 `scripts/restart-comfyui.ps1` 注释。

### 坑 D:ComfyUI /interrupt endpoint 不可靠

**症状**:`POST /interrupt` 返回 success,但 queue_running 还有 1
**根因**:ComfyUI 内部 interrupt flag 检查位置不统一,有些 task 已经进 PyTorch forward pass 拦不住
**修法**:真要停,直接 `taskkill /F /T /PID <pid>`

---

## 6. matchstick-math vs G-PC2023 PC 协同

matchstick-math 项目本身纯前端(Taro 4 H5),但 matchstick-handoff 工单涉及:
- 在 Mac mini (Gbolt) 上开发 + 部署
- 在 G-PC2023 PC 上跑 ComfyUI 视频生成(可选,工单不强制)

PC 端相关脚本:
- `scripts/auto-start-pc.bat` — 开机自启 ComfyUI + LM Studio
- `scripts/install-openssh-server.ps1` — 装 OpenSSH Server
- `scripts/ssh-auth-repair.ps1` + `ssh-set-password.ps1` — SSH key auth 一站式修复
- `scripts/restart-comfyui.ps1` — 重启 ComfyUI(用字符码绕开"带模型"乱码)
- `scripts/auto-resume-comfyui-video.sh` — Mac mini 端,poll + SSH 重启 + 推 LTX-2 + 下视频

PC 端踩坑:
- SSH key auth 修两次:第一次用 `~/.ssh/authorized_keys`(失败),第二次用 `C:\ProgramData\ssh\administrators_authorized_keys`(成功)
- ComfyUI 启动脚本路径有中文 `带模型`,PowerShell 解析乱码
- LTX-2 19B fp8 跑 33 帧 512x320 卡死 13+ 分钟(估计 text encoder 走 CPU 而非 GPU)
- 需在 `LTXAVTextEncoderLoader` 设 `device: "cuda"` 强制 GPU

---

## 7. 常见 Vercel 部署问题诊断

| 症状 | 可能根因 | 检查方式 |
|---|---|---|
| Build 失败 | vercel.json buildCommand 错 | `pnpm run build:h5` 本地测 |
| 部署后 404 | outputDirectory 错(不是 `dist`) | Vercel dashboard → Deployment → 找实际 output dir |
| 部署后 500 | 静态资源 404(Taro 引用绝对路径) | 加 `cleanUrls: true` |
| 浏览器空白 | 没 rewrites,SPA 直接访问子路径失败 | 加 `rewrites: [{source: "/(.*)", destination: "/index.html"}]` |
| 浏览器 404 + 本地通 | GFW 阻 Vercel IP | 用 Cloudflare Workers 反代 |
| Vercel 报 not found | Vercel project 没绑 domain | dashboard → Settings → Domains 加 |

### Vercel dashboard 必看 3 个标签

1. **Deployments** — 每次部署的 build log + 状态(绿色/红色/黄色)
2. **Settings → Domains** — 生产域名 + 预览域名
3. **Settings → Git** — 关联的 GitHub repo + 自动部署分支

---

## Appendix: Vercel 公开 API 状态(无需 token)

| Endpoint | 用途 |
|---|---|
| `https://vercel.com/api/v0/deployments/<id>` | 单次部署详情 |
| `https://vercel.com/api/v1/deployments?projectId=<name>` | 列项目部署 |
| `https://vercel.com/api/v1/projects/<name>` | 项目设置 |

(都需要 token 才能拿到完整数据,403 forbidden 如果没 token)

## Appendix: 关键 commit 索引

| Commit | 干啥的 |
|---|---|
| `7560cd7` M0 脚手架 + lint + 验证报告 | 7-19 大羊旧 commit 残留 |
| `d8de820` M1 核心玩法 | 7-19 残 |
| `df20364` M2 6000 关单测 | 7-19 残 |
| `6971eda` chore-lint: 移除多余分号 | 7-19 残 |
| `7b27459` fix: 5 个 manual QA bug | 8-23 |
| `73a42be` fix: bug 6 提示反馈 | 8-23 |
| `90d4cbd` fix: bug 7 模式行为差异 | 8-23 |
| `1a8d818` chore: vercel.json + README | 8-23 |
| `10c31c5` ci: GitHub Actions workflow | 8-23 |
| `25a2849` ops: auto-start-pc.bat + install-openssh-server.ps1 | 8-23 |
| `4c6d811` ops: restart-comfyui.ps1 + auto-resume-comfyui-video.sh | 8-24 |
| `47e497d` fix: SSH key auth 根因 | 8-24 |
| `c710254` ops: ssh-auth-repair-inline.ps1 | 8-24 |
| `ad36e88` ops: ssh-auth-repair.cmd + ssh-set-password.cmd | 8-24 |
| `c4c54a1` ops: ssh-set-password.bat | 8-24 |
| `38edffe` ops: ssh-auth-repair.bat | 8-24 |
| `7069b22` ops: ssh-auth-repair.ps1 + ssh-set-password.ps1 | 8-24 |
| `c9278d7` ci: 加 @types/node 修 TS2688 | 8-24 |
| `06fccee` deploy: cleanUrls + trailingSlash | 8-24 |
| 当前的 DEPLOY.md | 8-24 |

---

## 速查:大羊常用命令

```bash
# 部署
git add -A && git commit -m "feat: xxx" && git push origin main
# 等 2-3 分钟看 CI 绿 + Vercel auto-redeploy

# 本地 dev
pnpm dev:h5         # 浏览器 10086 端口看

# 测试
pnpm test           # 6000 关 8.7s
pnpm lint
pnpm typecheck

# Build
pnpm build:h5       # dist/ 产物

# GitHub 操作
gh run list --repo jackgrand-git/matchstick-math --limit 5
gh pr create --base main

# Vercel CLI(已装)
vercel ls
vercel inspect matchstick-math
```