# 异数 · Abismo

《异数》是一款中文推理 AVG。玩家通过对白、固定背景上的调查点和别墅地图收集线索，在手册中组合证据、解答疑点。剧情从序章延伸到终章，共五章。

## 开始运行

使用 Godot 导入仓库根目录的 [project.godot](project.godot)，等资源扫描结束后按 **F5**。项目配置目标是 Godot 4.7、Forward Plus。本次整理使用 Windows 上的 Godot 4.6.3 做回归。较低版本的编辑器保存配置时会改写 `config/features`，请核对版本差异。

- **F5** 从[封面](game/ui/menu/main_menu.tscn)启动。选择“开始”进入序章。旧版存档包含旧场景路径，建议重新开局。
- **F2** 在调试版封面打开[章节选择](docs/chapter_testing.md)，可测试各章和结局。**F6** 可单独运行房间，查看背景与挂点。
- 调查时用鼠标点击，**M** 打开地图，**C** 查看线索，**V** 查看疑点，**Tab** 打开调查档案，**Esc** 关闭面板或暂停。对白中按住 **Ctrl** 加速。

Dialogic 已随仓库提供并默认启用。`addons/godot_mcp/` 是可选的编辑器插件，默认关闭。运行游戏无需安装 Python 或外部剧本源文件。

## 开发与验证

使用 Python 3.10 或更高版本。检查与测试入口只依赖标准库。命令在仓库根目录运行，测试工具从 `PATH` 查找 `godot`，也可设置环境变量 `GODOT_BIN` 指向可执行文件。

```sh
# 不启动引擎，检查命名、引用、资源 UID、Dialogic 索引和导出规则
python tools/check_project.py

# 新克隆或清空 .godot 缓存后，用命令行导入。也可在编辑器完成导入
godot --headless --path . --import
godot --headless --path . --import
python tools/check_project.py --sync

# 快速回归、指定用例、完整回归
python tools/run_tests.py
python tools/run_tests.py flow_config study_click save_restore
python tools/run_tests.py --all
```

首次无缓存导入可能先报字体尚未生成，Dialogic 也可能暂时清空索引。第二次导入会使用已生成的资源。关闭编辑器后运行 `--sync` 可按文件名重建角色和时间线两张索引。若仍有错误，按日志中的文件路径排查。

测试分别使用临时用户目录，日志在 `tmp/tests/`。完整回归包括真实渲染的 `folio_ui`，需要图形环境。需要串行执行时添加 `--jobs 1`。测试边界与退出提示见[开发指南](docs/architecture.md)。

## 仓库导航

| 目录 | 内容 |
| --- | --- |
| [game/](game/) | 共享运行逻辑、场景及界面，按功能分组 |
| [content/chapters/](content/chapters/) | 各章流程、专用场景、对白、线索、疑点和摆放 |
| [content/](content/) | 角色、跨章对白、房间配置、证据卡及运行时原文 |
| [assets/](assets/) | 背景、立绘、UI、音频、字体和着色器，见[素材说明](docs/art/credits.md) |
| [tests/](tests/) | 按内容、对白、流程、界面和世界交互分类的测试 |
| [tools/](tools/) | 仓库检查、回归入口及原始资料导入工具 |
| [docs/](docs/) | 维护指南、美术资料和 [历史策划](docs/design/) |
| [addons/](addons/) | 第三方插件和已有项目定制 |

修改前可从 [AGENTS.md](AGENTS.md) 按任务找到代码入口。新增章节、线索或房间的步骤见[开发指南](docs/architecture.md)。

## 导出

[导出预设](export_presets.cfg) 包含 Windows 单文件版、Windows 独立 PCK 版和 Web 版。安装与引擎版本一致的导出模板，使用编辑器的“项目 → 导出”。构建产物位于 `export/`，不纳入 Git。
