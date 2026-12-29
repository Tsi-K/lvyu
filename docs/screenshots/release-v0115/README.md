# v0.11.5+62 正式构建手机实拍

两张均为正式 Flutter **v0.11.5+62** release Web 编译产物，在隔离 Chrome 临时档案、390×844 CSS @2x（780×1688）下的真实画面。抓取核对 0 未处理运行时异常、0 失败本地资源、0 HTTP≥400。

- `upgrade-mobile-onepage-780.png`：本地版本记录为 v0.11.4、刚升级到 v0.11.5 后首次打开。短标题「v0.11.5 更新了什么」、三条一句话功能亮点、“查看 v0.11.5 更新说明”和“开始体验”全部在同屏，不需下滑；自动化测试在 430×860 下测得弹窗高度小于 400px、滚动范围为 0。
- `update-notes-mobile-onepage-780.png`：从「我的 → 关于 → 更新说明」打开安装包内置说明。标题、三条功能说明、离线提示和底部操作一屏完整显示，正文没有内部滚动；自动化测试在 390×844 下验证更新说明和检查更新弹窗的所有滚动范围均为 0。

## 面向用户的更新说明

- `docs/release-notes-v0.11.5.md` 与 `assets/release_notes/notes.md` 原字节同步，仅 264 字节、三条功能说明；GitHub Release 发布正文读取同一份文件。
- 首开公告手机、宽屏共用三条功能亮点；检查更新、关于页与离线更新说明只显示这份简短内容。实现、测试、内部名称不进入用户提示。
- 三份 README 从提交 `5baaaf9` 完整恢复：English 16,114 字节、简体中文 19,931 字节、Bahasa Melayu 16,119 字节；保留项目简介、核心功能、下载、内容规模、本地开发、技术架构、测试、目录结构、贡献与许可。误加的 `docs/README_STANDARD.md` 已删除。

## 自动化验证

- `test/features/whats_new_dialog_test.dart` 验证手机 390×844 下内置说明与检查更新弹窗所有滚动范围均为 0，且当前说明不含实现类名。
- `test/features/v098_home_and_upgrade_test.dart` 验证手机与宽屏首开公告都只有三条功能亮点、没有旧长导语与四张说明卡，实际可滚动范围为 0。
- `test/core/release_site_content_test.dart` 验证当前更新说明少于 900 字符、不超过五条亮点、无代码实现与测试细节，内置说明原字节同步；三份 README 保留项目简介、技术架构与测试章节。
- 全量 **746 通过、1 跳过、0 失败**；`flutter analyze --no-pub --no-fatal-infos` 无问题；`flutter build web --release` 构建成功。

## 官方发布

- GitHub Release `v0.11.5` 于 **2026-12-29T17:10:55Z** 正式发布（官方页面按 UTC 显示 2026.12.29），tag 指向 `8cacb9e`；Release 正文与 `docs/release-notes-v0.11.5.md` 的精简三行内容一致。
- 四个正式附件核对为：Windows 安装器 63,941,331 字节、Windows ZIP 81,515,502 字节、Android APK 260,887,255 字节、Web ZIP 78,600,892 字节。
