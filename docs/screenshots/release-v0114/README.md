# v0.11.4+61 正式构建截图

两张均为正式 Flutter v0.11.4+61 release Web 编译产物在隔离 Chrome 临时档案、390×844 CSS @2x（780×1688）下的真实画面。抓取核对 0 未处理运行时异常、0 失败本地资源、0 HTTP≥400。

- `ayou-mobile-summary-780.png`：手机首页放置约 11 秒未交互后，阿游主动提醒只出现一张短消息气泡：两行中文“今天还剩 3 项打卡，点我一起挑下一步。”＋关闭按钮；没有标题栏、静默按钮、主行动／问阿游按钮。点消息本身可进入完整对话看细节；桌面保留完整气泡。
- `upgrade-mobile-compact-780.png`：旧版本已读记录为 v0.11.3 时，首次进入 v0.11.4 的手机升级提示。96px 矮封面＋短标题、三条一句话亮点、查看完整说明与开始体验；实测弹窗高度约 340 CSS px（小于 430px），不再铺长导语和四张长说明卡。

评分外显与 README 规范由自动化测试验证：
- `test/features/v0114_score_exposure_test.dart` 从真实存档读取记录，验证表达目录、口语任务目录和生词词表在进入前显示 86／88／91 分，未评条目没有徽标。
- `test/features/assistant/ayou_global_assistant_test.dart` 验证 9.5 秒不提醒、触摸后重新计时、满 10 秒才弹，手机短气泡高度小于 170 且点消息进入完整对话。
- `test/features/v098_home_and_upgrade_test.dart` 验证手机升级弹窗实际高度与精简文案。
- `test/core/release_site_content_test.dart` 验证中英马 README 均小于 6000 字符、只留体感功能点并链接 CHANGELOG；标准见 `docs/README_STANDARD.md`。

全量 744 通过、1 跳过、0 失败；analyze 无问题。详细说明见 `docs/release-notes-v0.11.4.md`。
