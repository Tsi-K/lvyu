# v0.11.3+60 真实构建实录与三项验证

## 后台更新小浮窗实拍

以下两张为正式 Flutter **v0.11.3+60** release Web 编译产物在隔离 Chrome 档案、1440×900 下的真实截图。档案只写入一个临时恢复的暂停更新任务（版本号用虚构的 0.11.4，便于停在暂停态展示），不触网下载、不修改真实用户数据。

- `update-mini-1440.png`：恢复后台任务后，界面默认只在右下角出现一枚48×48的小圆形进度浮窗，进度环包住暂停图标；没有大卡片、没有说明文字，正文完全不受遮挡。
- `update-expanded-1440.png`：真实点击小浮窗后放大的紧凑卡，只占右下约300px宽：一行「已暂停 · 38%」、一条细进度条、关闭按钮与「继续」操作。点击关闭只缩回小浮窗，不取消任务；继续后由既有 `BackgroundUpdateManager` 从断点续传。
- 最终 release 抓取核对：**0未处理运行时异常、0控制台错误、0失败本地资源、0 HTTP≥400**。

自动回归还覆盖了下载中暂停、暂停继续、失败重试、就绪安装、拖动与位置记忆、阶段变化不自动铺开、关闭后进度继续更新。真正后台任务取消／安装逻辑未改。

## 安卓录音连续性

- 根因修复位于 `lib/app.dart`：生命周期 `inactive` 不再调用停止，`hidden/paused/detached` 才释放麦克风；路由切换和组件销毁的原有兜底保留。
- `test/features/audio_lifecycle_test.dart` 用注入录音器验证：开始录音后依次 `inactive → resumed → inactive` 都保持 `RecorderState.recording`，收到 `hidden` 才停止。
- 当前执行环境没有实体安卓机，因此这里没有伪造真机录屏；本项证据是生命周期自动化测试通过 + 官方 Android APK 构建成功。真机复测建议按“开始录音 → 下拉通知栏停留/上滑下滑 → 返回仍录音 → 主动停止 → 再开始后切后台确认停止”的顺序核对。

## 跟读评分回看

- `LearningController.lastFollowScores` 持久化最近一次有效出分记录；`FollowReadBar` 在尚未新录、没有当前成绩时展示「上次评分」摘要。
- `test/features/follow_read/follow_read_clip_asr_test.dart` 用真实合成 WAV 与 FakeClipRecognizer 出分：首次得到综合分后卸载并重新挂载同一句，断言上次综合分、读音对齐、流利节奏与时间标签出现；`test/core/persistence_test.dart` 验证摘要经 JsonStore 重读后仍存在、resetAll 清空。
- 仅保存分数摘要（综合、两维、建议键、时间），不保存 WAV、不上传。未出分不写假记录。旧存档缺字段按空处理。

## 全量状态

全量测试 **742通过、1跳过、0失败**；`flutter analyze --no-pub --no-fatal-infos` 无问题。完整说明见 `docs/release-notes-v0.11.3.md`。
