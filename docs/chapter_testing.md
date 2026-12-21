# 章节测试入口

在调试版封面按 F2 打开章节选择。再次按 F2、按 Esc 或点击“返回封面”关闭。原版封面的四个按钮与正常“开始”流程保持原样。发布版不显示测试入口。

- **序章** 从原有的身份确认开始，姓名与性别仍在剧情中选择。
- **第一章** 播放原章节标题，再进入书房醒来的对白。
- **第二章** 播放原章节标题，再进入暗门下研究所的调查开场。该处本来使用 `ch1_7_second_search` 步骤，本入口沿用实际流程。研究所的三条调查线索仍需玩家寻找。
- **第三章** 可选修正、抗争、超越线。通过乌停湘的测试信任度及自由对白标记，进入原有的路线判断和章节开场。不会提前勾选本章已执行的路线。
- **终章** 可选 4.1、4.2、4.3、4.4 四个结局入口。只启用所选结局标记，播放原终章标题与对应文本。

除序章外，可在选择界面填写测试角色名并选择男、女主角。中后章使用已完成前章的预置线索、疑点及阶段变量，供跳章测试，不代表玩家此前的真实选择。本章线索与可进行的操作继续走正常规则，不改写对白、选项、结局文本和正常解锁条件。

测试会话的手动存档为 `chapter_test_save`，结局前自动存档为 `chapter_test_save_before_endings`。它们与正常的 `local_save`、`local_save_before_endings` 分离。返回封面时恢复正常存档入口。测试会话内现有保存、读取操作使用测试槽。

## 自动验证

从项目根目录运行 `python tools/run_tests.py chapter_test`，默认检查第二章入口。`python tools/run_tests.py --all` 会逐个验证下表中的入口，包括 F2、身份选择、两种分辨率、预置进度和存档隔离。

| 章节 | 可用入口 |
| --- | --- |
| 序章至第二章 | `ch0`、`ch1`、`ch2` |
| 第三章 | `ch3_correction`、`ch3_resistance`、`ch3_transcend` |
| 终章 | `finale_dust`、`finale_godslayer`、`finale_calm`、`finale_clear_snow` |

单独验证某条路线时，可以直接把入口 ID 传给 Godot。

```sh
godot --headless --path . --script res://tests/flow/validate_chapter_test.gd -- --entry=ch3_transcend
```
