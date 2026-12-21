# 开发指南

## 从封面追到剧情事件

Godot 在 [project.godot](../project.godot) 的 `[autoload]` 中创建全局服务，并运行 [main_menu.tscn](../game/ui/menu/main_menu.tscn)。开始游戏、读档和调试跳章都进入 [game_root.gd](../game/core/game_root.gd)。正常新游戏使用序章入口和黑屏场景，测试与读档可提供各自的初始状态。

1. [FlowRegistry](../game/flow/flow_registry.gd) 调用各章 `chN_flow_config.gd` 的 `create_definition()`，登记章节入口、事件、BGM、调查条件和人物安排。
2. [FlowManager](../game/flow/flow_manager.gd) 维护章节和步骤。章节配置返回 `FlowTransition`，[FlowEffectExecutor](../game/flow/flow_effect_executor.gd) 依次执行状态变更、场景切换和对白请求。
3. [SceneManager](../game/world/scene_manager.gd) 切换房间，通过 [EventBus](../game/core/event_bus.gd) 通知各模块。`FlowManager` 响应 `room_loaded`，统一放置人物与线索。步骤改变时也通过它刷新当前房间。过场动画等场景展示后的动作监听 `room_presented`。
4. [DialogueManager](../game/dialogue/dialogue_manager.gd) 接收 `dialogue_requested` 传入的时间线 ID，启动 Dialogic。`[signal arg="flow:start_initial_search"]` 将事件传给流程管理器，`audio:` 信号交给 [AudioManager](../game/audio/audio_manager.gd)。
5. [DataManager](../game/data/data_manager.gd) 持有线索、疑点和标记的运行状态。[SaveManager](../game/core/save_manager.gd) 协调流程、世界状态和 Dialogic 存档。

调查卡住时，沿着“当前步骤 → 该章的必需线索 → 摆放条件 → 房间热点 → 点击后发出的事件”逐项检查。对白没有触发时，可从最后一个 `flow:` 事件追到章节事件表和 `flow_manager.gd`。

## 调查与手册

- [调查规则](../game/flow/services/flow_progress_rules.gd) 的 `sync_search()` 按当前步骤读取章节定义里的必要线索。调整调查条件时先改章节配置，再跑 `search_gates`。研究所步骤可跨章进入，第三轮允许可选收集。
- [GameStateStore](../game/data/game_state_store.gd) 在首次发现线索或疑点时记录顺序，读档时按 `discover_order` 重建索引。通过 `DataManager` 登记发现，直接改状态字典会跳过索引和通知。
- [ManualPanel](../game/ui/panels/manual_panel.gd) 管理线索和疑点面板的焦点、暂停和刷新。目录的默认排序、父子分组和搜索在 [ArchiveCatalog](../game/ui/casebook/archive_catalog.gd)。搜身汇总和笔记正文随游戏进度变化，统一通过 [EvidenceCardCatalog](../game/data/evidence_card_catalog.gd) 的 `clue_body()` 读取。
- [Door](../game/world/interaction/door.gd) 处理门锁、剧情信号与房间跳转。楼梯等静音通道将 `open_sfx_id` 设为空。路线图从房间场景读取出口，打开地图时按当前标记计算可达区域，实际旅行时再检查一次。
- [Player](../game/actors/player/player.gd) 记录出生点和存档坐标，在走廊过场显示角色。调查通过点击热点进行，镜头由 [SceneManager](../game/world/scene_manager.gd) 按房间边界和视口大小调整。

## 添加内容

### 对白与章节

单章内容放在 `content/chapters/<章节 ID>/`，目录按需创建。现有五章的 ID 为 `ch0_prologue`、`ch1_snow_villa`、`ch2_deepening`、`ch3_transcend`、`ch4_finale`。

- **新增对白**放进章内 `dialogues/`，跨章复用的梦魇对白在 [shared/dialogues](../content/shared/dialogues/)。脚本中的 `mu_zhi:` 对应 [mu_zhi.dch](../content/characters/mu_zhi.dch) 的文件名。用 Godot 导入以生成 UID，再检查索引。`game/dialogue/styles/` 和 `layers/` 管理样式与控件。
- **新增流程步骤**从 [第一章配置](../content/chapters/ch1_snow_villa/ch1_flow_config.gd) 找相似的转换。步骤、事件、时间线和场景常量分别在 `game/flow/flow_steps.gd`、`flow_events.gd`、`flow_timelines.gd`、`flow_scenes.gd`。需要跨步骤保留的 Dialogic 变量还要检查 `project.godot` 的初值。
- **新增整章**在 `flow_chapters.gd` 和 `flow_registry.gd` 登记章节及其配置，连接前后章入口。调试跳章模板在 [chapter_test_bootstrap.gd](../game/flow/services/chapter_test_bootstrap.gd)，测试入口清单在 [run_tests.py](../tools/run_tests.py)。
- **添加音乐**将素材放入 `assets/audio/music/`，使用曲目 ID 命名。更新 `BGM_TRACKS` 及章节 `step_bgm_configs`。音效在 `SFX_TRACKS` 注册。

### 线索、摆放与疑点

[ChapterResources](../game/data/chapter_resources.gd) 枚举章节子目录，经 `ResourceLoader` 递归读取资源，支持导出包中的重映射。[ContentRegistry](../game/data/content_registry.gd) 注册定义，[CluePlacementManager](../game/world/interaction/clue_placement_manager.gd) 按房间筛选摆放。

排查数量差异时要区分磁盘定义和动态条目。`flow_config` 统计各章 `.tres` 中的线索，游戏启动时 `SourceText.configure_clues()` 还会按原文生成四条梦魇回忆和笔记残页。摆放检查则同时统计静态和动态来源。

以第一章大厅正门为例。

1. [1_hall_1.tres](../content/chapters/ch1_snow_villa/clues/1_hall_1.tres) 定义线索。`clues/` 和 `suspicions/` 里的文件名与资源 `id` 一致。疑点用 `required_clue_ids` 声明证据，用 `conclusion_clue_id` 指向结论。
2. [ch1_hall_main_gate.tres](../content/chapters/ch1_snow_villa/placements/ch1_hall_main_gate.tres) 的文件名等于 `placement_id`。`clue_id` 指向线索，`room_id` 选择 `hall`，`spawn_name` 指向 [hall.tscn](../game/world/rooms/hall.tscn) 的 `MainGate`。`available_steps`、`required_flags`、`blocked_flags` 控制出现条件。
3. [rooms.json](../content/rooms.json) 指定背景、变体和热点。热点四个数按中心 X、中心 Y、宽、高排列，均为相对 1920 × 1080 画布的比例。图像按 `asset_root` 与 `asset` 拼出 PNG 路径。[StaticRoomArt](../game/world/static_room_art.gd) 负责加载、切换视图和点击检测。
4. 潜意识、花海和暗室的部分摆放由 [source_investigation.gd](../game/world/interaction/source_investigation.gd) 根据阶段与空间生成。显式提供 `static_hotspot` 时可以不依赖实体挂点。修改调查要求时也要检查 [任务提示](../game/ui/investigation/investigation_tasks.gd) 与 [地图路线](../game/ui/map/villa_map_routes.gd)。
5. 手册可以读取 [evidence_cards.json](../content/evidence_cards.json) 的定制内容。证据卡覆盖与解锁逻辑在 [evidence_card_catalog.gd](../game/data/evidence_card_catalog.gd)，原文段落解析在 [source_text.gd](../game/data/source_text.gd)。

### 房间和素材

通用房间场景在 `game/world/rooms/`，章内专用场景在 `scenes/`。新房间的文件名、`room_id` 和 `rooms.json` 的键应一致。保留门、人物、线索挂点和事件触发器。房间的呈现使用 `assets/backgrounds/` 下的背景。书房与案发现场沿用共享场景的继承关系。

移动资源时检查 `.tscn`、`.tres`、`.dch`、`.dtl`、JSON 和脚本中的引用。文件扩展名、路径大小写和 UID 都需要匹配。运行时通过 `FileAccess` 读取的新文件要加入 [所有导出预设](../export_presets.cfg) 的 `include_filter`。`docs/`、`tools/` 通过 `.gdignore` 跳过编辑器扫描。测试保留编辑器可见性，在导出时排除。

## 原稿与生成工具

运行时使用已提交的 `content/source_text/`。原始 DOCX 放在本机 `.sources/` 或设置 `ABISMO_SOURCE_DIR`。文件名见 [import_source_text.py](../tools/import_source_text.py) 的 `SOURCES`。`docs/design/review/` 是审阅快照。

- `python tools/verify_source_text.py` 对照原始 DOCX 校验摘要、段落和结局文本。`python tools/compare_planning_text.py --source <文件>` 比对单份或多份 Markdown、DOCX，缺失文字时返回非零。默认策划文档只覆盖部分对白，图片内的分支需要另行核对。
- `import_source_text.py`、`build_source_routes.py` 和 `repair_inherited_source_topics.py` 会写入文本或时间线。重新生成时查看内容差异及角色替换，再跑对白回归。导出 PSD 图层的 `export_dialogue_art.py` 另需 `psd-tools`。

## 验证范围

按 [README](../README.md) 完成导入。`python tools/run_tests.py` 先检查仓库，再验证启动、配置、时间线装载、跳章和存读档。`--all` 还覆盖全部 `validate_*.gd`、章节入口、四条结局和对白预处理。`static_progression` 默认检查雪原到大厅，完整回归还会分别从书房调查和研究所走廊启动。`tmp/tests/` 中每个用例保留独立日志。

- 完整测试需要图形环境来渲染 `folio_ui`。其余用例使用 Godot 的 `--headless` 模式。
- 引擎非零退出、超时、脚本报错、一般错误和失败断言会判为失败。Godot 4.7 退出时可能报告 `ObjectDB instances were leaked`，部分用例还有 `resources still in use at exit`。测试工具单独统计后者，在日志中保留原始提示。排查残留对象可用 `--verbose` 运行对应场景。
- Dialogic 的子系统属性由 [DialogicUtil.gd](../addons/dialogic/Core/DialogicUtil.gd) 生成到 [DialogicGameHandler.gd](../addons/dialogic/Core/DialogicGameHandler.gd)。项目用脚本类型声明属性，运行时只由 `add_subsystem()` 创建节点。更新插件或重新生成后用 `dialogic_subsystems` 检查是否出现重复节点。
- 跳章和结局测试提供预置进度。`clear` 路线显式设置 `source_plot/zhong_reconciled`，当前正式剧情缺少写入该标记的和解事件，见 `FlowManager.prepare_source_endings()`。测试能验证满足条件后的演出和返回封面，无法证明该条件可从新游戏自然达成。
