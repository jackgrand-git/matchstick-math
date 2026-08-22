# M0 验证记录

日期：2026-08-22

## 结论

脚手架可用，M0 验证通过。H5 构建与 Vitest 均正常。

## 验证项

| 项目 | 命令 | 结果 |
| --- | --- | --- |
| Taro CLI 版本 | `node_modules/.bin/taro --version` | 4.2.1 ✅ |
| 依赖（含 sass） | `ls node_modules` | zustand / vitest / react / @tarojs/* / sass 1.101.0 均在 ✅ |
| H5 构建 | `pnpm build:h5` | `webpack 5.91.0 compiled with 2 warnings in 6968 ms` ✅（2 个 warning 仅为 asset 体积超 244 KiB 建议值，非错误） |
| 单测 | `pnpm test` | `3 passed`，6000 关全绿 ✅ |

## 构建产物

- `dist/index.html` — 已注入 rem 换算脚本 + app bundle + `<div id="app">`
- `dist/js/app.*.js` + 分块 — 包含 gameStore / generator 逻辑
- `dist/css/*.css` — 组件与页面样式已编译

## 说明（已知缺口，非本次代码问题）

- `tsconfig.json` 的 `compilerOptions.types` 含 `"node"`，但 `@types/node` 未安装到顶层 `node_modules/@types`，导致裸跑 `tsc --noEmit` 报 `TS2688: Cannot find type definition file for 'node'`。
- 用 `tsc -p tsconfig.json --noEmit --types @tarojs/taro,vitest/globals` 校验 `src/` 全部文件：**0 错误**，strict 模式通过。
- 按约束未改 package.json / tsconfig.json，故未补装 `@types/node`；后续如需裸跑完整 tsc，补 `pnpm add -D @types/node` 即可。
