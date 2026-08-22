# 火柴棍数学 (matchstick-math)

> 6-10 岁数学启蒙：移动一根火柴让假等式成立

## 项目状态

- **M0**（脚手架）— ✅ 当前
- **M1**（核心玩法）— 待启动
- **M2**（生成器 + Vitest 单测，1/2/3 位数各 2000 关）— 待启动

## 栈

- **Taro 4.x** + React 18 + TypeScript
- **Zustand**（状态管理）
- **Vitest**（单测）
- **pnpm**（包管理）

## 命令

```bash
pnpm install              # 安装依赖
pnpm dev:h5               # H5 开发模式（带 watch）
pnpm build:h5             # 构建 H5 → dist/
pnpm build:weapp          # 构建微信小程序 → dist/
pnpm test                 # 跑 Vitest 单测
pnpm test:watch           # 单测 watch 模式
```

## 目录

```
.
├── app.config.ts                # Taro 多端配置
├── app.ts                        # H5 入口（Vue 模式预留）
├── babel.config.js
├── package.json
├── project.config.json          # 微信小程序配置
├── tsconfig.json
├── vitest.config.ts
└── src/
    ├── app.config.ts            # 页面注册
    ├── app.tsx                  # React App 入口
    ├── index.html               # H5 HTML 模板
    ├── pages/
    │   ├── index/               # 首页（点火柴棍 → 进入游戏）
    │   └── game/                # 游戏页（M1 占位）
    ├── core/                    # M1 移植：segments / board / generator
    ├── store/                   # M1：Zustand store
    ├── components/              # M1：UI 组件
    ├── utils/                   # 工具函数
    └── assets/                  # 静态资源
```

## 原型参考

`docs/prototype-matchstick-math.html` 是大羊写的可玩原型，已读取核心算法：
- `DIGIT_SEGS` — 数字 → 七段码映射
- `SEG_GEO` — 七段码几何位置（h/v 方向 + 坐标）
- `buildBoard` / `cloneBoard` / `parseBoard` — 棋盘状态管理
- `randomTrueEq` + `enumerateMoves` + `genPuzzle` — 关卡生成
- `computeHint` — 提示逻辑
- 渲染 + UI handlers（onSegClick / win / check / hint）

M1 直接将这些迁移到 `src/core/` + `src/components/`，目标：可玩的 1 关。

## 范围外（暂不做）

排行榜 / 分享 / 微信云开发 / 美术定稿。