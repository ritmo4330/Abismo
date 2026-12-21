# 策划案 BGM 接入核对

按《异数改编项目策划案》游戏流程中的 BGM 标注接入。十首游戏音频均使用用户本次提供的原始 WAV，已逐一比对 SHA256；不再使用 Fog in Brain、Dust Rain 和 Hero's Journey 的旧占位曲。

| 策划案位置 | 曲目 |
| --- | --- |
| 主界面及 1.1 为入梦的人类命名 | 卡森德拉 回忆 1 |
| 1.2 谜语人环节 | 角色离场 |
| 2.1 入局及书房自由调查 | Plain Happiness |
| 2.1 小说谜题 | 思考内省 2 |
| 谜题后接受案件及 2.2 案发现场 | 真相 |
| 2.3 人物介绍 | Spooky Tension |
| 2.4 最初的搜证至 2.7 第二轮搜证 | What is Truth |
| 3 深入 窥探梦墅的诡计及其私聊 搜证 讨论 记忆任务 | Fog in Brain |
| 4.1 修正线 | Dust Rain |
| 4.2 抗争线 | Hero's Journey |
| 4.3 超越线 | 角色离场 |

同曲在相邻房间或环节间连续播放，不从头重启。不同曲目以淡入淡出衔接。WAV 使用采样帧循环边界，播放时复制音频资源，不修改导入的原文件。

验收脚本见 [validate_source_bgm.gd](../../tests/content/validate_source_bgm.gd)。
