# 火柴棍数学 (matchstick-math)

> 6-10 岁数学启蒙：移动一根火柴让假等式成立

## 项目状态

- **M0**（脚手架：Taro 4.2 + React 18 + Zustand + Vitest + ESLint/Prettier）— ✅
- **M1**（核心玩法：七段渲染 + Zustand store + 7 控件）— ✅
- **M2**（关卡生成器 + 6000 关 Vitest 单测，1/2/3 位数）— ✅
- **QA Round 1**（5 bug 修复：重做/重置 disabled 视觉 + 位数/模式/重置 toast + 点击区扩大）— ✅
- **QA Round 2**（bug 6 提示反馈 + bug 7 模式行为差异：计时 + 难度 + toast）— ✅
- **部署**（GitHub repo + vercel.json + GitHub Actions CI）— ✅

## 演示

在线 demo：https://matchstick-math.vercel.app *(部署后填)*

## 栈

- **Taro 4.2** + React 18 + TypeScript 5
- **Zustand 4.5**（状态管理）
- **Vitest 2.1**（单测，6000 关）
- **pnpm 9**（包管理）
- **ESLint 8 + Prettier 3**（代码规范）
- **GitHub Actions**（CI：lint + test + build）

## 本地开发

```bash
pnpm install              # 装依赖（首次需要）
pnpm dev:h5               # H5 dev server（10086 端口，HMR）
pnpm build:h5             # H5 构建 → dist/
pnpm build:weapp          # 微信小程序构建 → dist/（需 AppID）
pnpm test                 # 跑 Vitest 单测（6000 关 ~8.7s）
pnpm test:watch           # 单测 watch 模式
pnpm lint                 # ESLint
pnpm format               # Prettier
pnpm typecheck            # tsc --noEmit
```

## 部署

### Vercel 一键部署（推荐，5 分钟上线）

`vercel.json` 已就位（Vercel 自动读取 build/output 配置）。

1. 打开 https://vercel.com/new
2. **Continue with GitHub** → 授权 Vercel
3. **Import** `jackgrand-git/matchstick-math` repo
4. Vercel 自动从 vercel.json 读取：
   - Build Command: `pnpm install --frozen-lockfile && pnpm build:h5`
   - Output Directory: `dist`
   - Node Version: 22
5. **Deploy** → 1-2 分钟后拿到 `https://matchstick-math-xxx.vercel.app`
6. 后续 `git push origin main` 自动 redeploy（Vercel GitHub 集成）

### Cloudflare Pages 备选

1. https://dash.cloudflare.com → Workers & Pages → Create → Pages → Connect Git
2. 选 `jackgrand-git/matchstick-math` repo
3. Build command: `pnpm install --frozen-lockfile && pnpm build:h5`
4. Build output: `dist`
5. Environment variable: `NODE_VERSION=22`
6. **Save and Deploy**

### 微信小程序（需 AppID，目前 touristappid 占位）

1. https://mp.weixin.qq.com 注册小程序拿 AppID
2. `sed -i '' 's/touristappid/wx你的AppID/' project.config.json`
3. `pnpm build:weapp` → 用微信开发者工具导入 `dist/`

## CI/CD

`.github/workflows/ci.yml` 自动跑（每次 push + PR）：
- pnpm install --frozen-lockfile
- `pnpm lint`（ESLint）
- `pnpm typecheck`（tsc --noEmit）
- `pnpm test`（6000 关 Vitest）
- `pnpm build:h5`（H5 编译）
- 上传 dist/ artifact

Vercel 自动 redeploy（连上 GitHub repo 后零配置）。

## 目录

```
.
├── .github/workflows/ci.yml       # GitHub Actions CI
├── app.config.ts                  # Taro 多端配置
├── package.json
├── tsconfig.json
├── babel.config.js
├── vitest.config.ts
├── vercel.json                    # Vercel 部署配置
├── project.config.json            # 微信小程序配置
├── config/index.ts                # Taro build 配置
├── docs/
│   ├── M0_VERIFY.md               # M0 脚手架验证报告
│   └── prototype-matchstick-math.html  # 算法原型（真值来源）
└── src/
    ├── app.config.ts
    ├── app.tsx
    ├── index.html
    ├── core/                      # ⭐ 纯逻辑层（零 UI，可被单测引用）
    │   ├── segments.ts            # 七段码 + 几何
    │   ├── board.ts               # 棋盘 + 真假判定
    │   ├── hints.ts               # 提示计算
    │   ├── generator.ts           # 关卡生成（反向构造，保证可解）
    │   └── generator.test.ts      # Vitest 6000 关单测
    ├── store/gameStore.ts         # Zustand store
    ├── components/                # Taro UI 组件
    │   ├── Digit.tsx + .scss
    │   ├── Stick.tsx + .scss
    │   ├── Pool.tsx + .scss
    │   ├── Equation.tsx + .scss
    │   └── Controls.tsx + .scss
    └── pages/
        ├── index/                 # 首页"开始游戏"
        └── game/                  # 游戏页（接通 store + 7 控件）
```

## 测试

```bash
pnpm test
# 输出: Test Files 1 passed (1) / Tests 3 passed (3)
# digits 1/2/3 各 2000 关，全部 1 步可解
# Duration ~8.7s（digits 1: ~300ms / digits 2: 2142ms / digits 3: 6130ms）
```

## 仓库 & 资源

- GitHub: https://github.com/jackgrand-git/matchstick-math
- 原型备份: `~/matchstick-handoff/火柴棍数学 · OpenClaw 工作交接单（Taro 双端工程化）/matchstick-math.html`
- Obsidian: `/Users/jackgrand/Documents/Obsidian Vault/Projects/matchstick-math/README.md`

## 8 个 commit 历史

```
1a8d818 chore(deploy): add vercel.json + README 部署段
90d4cbd fix: bug 7 - 启蒙/挑战模式行为差异
73a42be fix: bug 6 - 提示按钮无反馈
7b27459 fix: 5 bugs from manual QA
6971eda chore(lint): 移除 generator.ts 多余分号
df20364 M2 关卡生成器 + Vitest 6000 关单测
d8de820 M1 核心玩法 + 七段渲染 + Zustand store
7560cd7 M0 脚手架 + lint 配置 + 验证报告
```