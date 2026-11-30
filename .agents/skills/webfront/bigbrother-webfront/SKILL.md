---
name: bigbrother-webfront
description: Use when developing or troubleshooting BigBrother's webfront/ Vue and TypeScript pages, sidebar navigation, charts, API requests, or Vitest and Cypress tests.
---

# BigBrother Webfront

先读[根目录的 Webfront 约定](../../../../AGENTS.md#webfront-约定)。按任务查[启动说明](../../../../webfront/README.md)、[行情 API](../../../../docs/backend/backend-stocks-api.md)或 [PRD](../../../../docs/webfront/PRD.md)。

## 找到改动入口

- 从 `src/views/workspace/pages/` 找页面。新增侧栏页面时，在 `src/router/index.ts` 注册具名路由，在 `src/views/sidebar/pages.ts` 登记。右侧的 KeepAlive 路由容器在 `src/views/workspace/WorkspaceContainer.vue`。
- HTTP 请求复用 `src/api/request.ts` 的 `request<T>()`。读 GET 接口时显式设置 `method: 'GET'`。排查联调地址时核对调用点传入的 `baseURL` 和启动说明中的 `VITE_API_BASE_URL`。
- ETF 看板用 ECharts，成交量分布页用 Lightweight Charts。修改成交量分布时，在 `src/views/workspace/pages/flows/` 分别从 `profileMarketData.ts`、`chartRangeSelection.ts` 和 `VolumeProfilePrimitive.ts` 查找数据请求、区间选取和自定义绘制。

## 验证

- `npm run dev` 启动开发站点，`npm run build` 进行类型检查和生产构建。
- `npm run test:unit -- --run` 运行一次 Vitest。可在 `--run` 后加受影响的 `.spec.ts` 路径。
- 页面导航或实际浏览器交互需要端到端验证时，先执行 `npm run build`，再执行 `npm run test:e2e`。Cypress 场景位于 `cypress/e2e/`；需要隔离数据源时复用现有拦截方式。
