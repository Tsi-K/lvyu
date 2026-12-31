# v0.11.6+63 正式构建截图

以下均为正式 Flutter v0.11.6+63 release Web 编译产物在隔离 Chrome 临时档案、390×844 CSS @2x（780×1688）下的真实画面。抓取核对 0 未处理运行时异常、0 HTTP≥400 失败资源。截图里的学习记录只写入该临时档案，用于展示实际界面。

- `upgrade-mobile-v0116.png`：旧版本已读记录为 v0.11.5 时，首次进入 v0.11.6 的手机升级提示。短标题「v0.11.6 更新了什么」、三条单行亮点与两个操作；实测弹窗 358×290 CSS px，整页可读，不需要下滑。
- `notes-mobile-v0116.png`：内置更新说明页。只列本版三项功能：等级与评分同时显示、表达库多语言搜索、待巩固集中回练；一页读完，页面不含技术实现、内部类名或测试数字。
- `expressions-tags-scores-mobile-v0116.png`：表达库目录。已录过的 A1 条目同时显示 A1 标签与 86 分，标签不再被评分徽标覆盖；未出分条目只保留等级标签。
- `expressions-search-mobile-v0116.png`：在表达库输入「我」后的结果。搜索框、清除按钮、`24 组 · 87 句` 结果统计与过滤后的分组同时可见，每条仍显示等级标签。
- `progress-review-mobile-v0116.png`：进度页的「待巩固」。到期错题、到期生词和低分开口分别给出数量与入口：1 道到期错题、2 个到期生词、4 条低于 80 分的开口。

对应自动化验证见 `test/features/v0116_catalog_and_review_test.dart`、`test/features/v098_home_and_upgrade_test.dart` 与 `test/core/release_site_content_test.dart`。发布说明见 `docs/release-notes-v0.11.6.md`。
