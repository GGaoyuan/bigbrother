# Richman

BigBrother 的 Flutter 桌面端，面向 Windows 和 macOS。需求与进度见 [Richman PRD](../docs/richman/PRD.md)，项目入口和验证步骤见 [Richman 技能](../.agents/skills/richman/bigbrother-richman/SKILL.md)。

## 本地启动

在 `richman/` 运行以下命令。`pubspec.yaml` 要求 Dart `^3.14.0`。本机 Flutter 3.50.1 满足这一约束。

```bash
flutter --version
flutter pub get
flutter run -d macos
```

如果 `flutter --version` 显示旧版，先把兼容 SDK 的 `bin/` 放到终端 `PATH` 前面。使用 `flutter devices` 确认当前可用的桌面目标。

## 项目数据

编辑 [workspace_items.json](data/workspace_items.json) 可调整侧栏条目的名称与顺序。每个条目的 `id` 必须唯一，首项为启动页。开发时修改配置后重新运行应用。

## Python 依赖

Python 侧使用与 Backend 同版本的 `easy_tdx`。以下命令在独立环境安装行情依赖和打包用的 PyInstaller，已用 Python 3.12 验证。

```bash
python3 -m venv .venv
.venv/bin/python -m pip install -r python/requirements-build.txt
```

只开发 Python 取数时可安装 `python/requirements.txt`。图表接入和常驻进程的实施状态见 [Richman PRD](../docs/richman/PRD.md)。
