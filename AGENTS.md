# 异数开发入口

在仓库根目录运行命令。先读 [README](README.md) 了解启动方式，按任务打开下表中的文件。需要追踪事件、资源装载或原文生成时参考[开发指南](docs/architecture.md)。`docs/design/` 保存策划与审阅资料，当前行为可从 `content/`、`game/` 和对应测试核对。

## 按任务定位

| 任务 | 先看 | 常用测试名 |
| --- | --- | --- |
| 启动、封面、跳章 | `game/ui/menu/`、`game/core/game_root.gd`、`game/flow/services/chapter_test_bootstrap.gd` | `boot`、`chapter_test`、`full_boot_clicks` |
| 剧情推进、章节条件 | `content/chapters/<章>/chN_flow_config.gd`、`game/flow/flow_registry.gd`、`game/flow/flow_manager.gd` | `flow_config`、`static_progression`、`runtime_routes` |
| 台词、角色、选项 | 章内 `dialogues/`、`content/characters/`、`game/dialogue/` | `source_fidelity`、`avg_choices`、`dialogue_layout`、`dialogic_subsystems` |
| 房间、背景、地图 | `content/rooms.json`、`game/world/rooms/`、`game/world/static_room_art.gd`、`game/ui/map/` | `room_population`、`static_art`、`study_click`、`all_map_clicks` |
| 调查、线索、推理 | 章内 `clues/`、`placements/`、`suspicions/`，以及 `game/world/interaction/`、`game/data/` | `flow_config`、`search_gates`、`discovery_order`、`reasoning_workspace` |
| 手册、证据卡、界面 | `content/evidence_cards.json`、`game/ui/casebook/`、`game/ui/panels/`、`game/ui/theme/` | `archive_search`、`evidence_cards`、`casebook_ui`、`folio_ui` |
| 存读档 | `game/core/save_manager.gd`、`game/data/game_state_store.gd` | `save_restore`、`ending_autosave` |
| 音频 | `game/audio/audio_manager.gd`、章节 `step_bgm_configs`、对白中的 `audio:` 信号 | `source_bgm` |

## 文件约定

- 自有文件和目录用小写 `snake_case`，GDScript 用制表符，Python 用四空格。第三方插件保留上游路径。优先把场景和配套脚本放在同一功能目录。
- 单章内容放到 `content/chapters/<章节 ID>/`，跨章对白放到 `content/shared/dialogues/`。资源名直接使用其 ID，`.dtl` 与 `.dch` 的文件名分别全局唯一。玩家看到的中文名称写在内容中。
- 修改路径时同步 `res://`、动态拼接路径、`project.godot` 及导出过滤器。移动源文件时带上对应 `.uid` 和 `.import`，用 Godot 重新导入并检查变更。`.godot/`、`tmp/`、`export/` 和 `.sources/` 留在本机。
- 任务涉及剧情时，区分原文、生成脚本、运行时资源和测试预置。`tools/` 下的导入与生成脚本会改写内容，先确认输入文件及修改范围。

## 验证

1. `python tools/check_project.py` 可在无引擎环境检查目录、资源与索引。新增或改名 Dialogic 资源后，关闭编辑器并用 `python tools/check_project.py --sync` 刷新索引。
2. 首次运行先按 README 导入。`python tools/run_tests.py` 做快速回归。按表选用 `python tools/run_tests.py flow_config study_click` 一类的定向检查。
3. 大范围移动文件或修改共享逻辑后运行 `python tools/run_tests.py --all`，查看 `tmp/tests/`。新测试命名为 `tests/<模块>/validate_<唯一名称>.gd`，继承 `SceneTree`，断言失败时以非零状态退出。
