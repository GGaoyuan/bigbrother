---
name: bigbrother-richman
description: Use when developing or troubleshooting the Richman Flutter desktop app, Dart widgets and tests, or its local Python market-data process.
---

# BigBrother Richman

先读[项目规则](../../../../AGENTS.md)和 [Richman PRD](../../../../docs/richman/PRD.md)，核对当前功能与计划。共用背景见 [BigBrother MEM](../../../../docs/common/MEM.md)。

## 开发入口

- 在 `richman/` 工作。Flutter 入口在 `lib/main.dart`，Widget 测试在 `test/widget_test.dart`，SDK 约束与依赖见 `pubspec.yaml`。
- 涉及行情取数时，按 Richman PRD 的常驻 Python 方案开发，沿用根目录的数据源选择规则。

## 验证

- `flutter --version` 确认选中的 SDK 满足 `pubspec.yaml`，`flutter pub get` 安装项目依赖。
- `flutter analyze` 检查 Dart 代码，`flutter test` 运行自动化测试。
- `flutter devices` 查看桌面目标；本机 macOS 可用 `flutter run -d macos` 验证界面。
