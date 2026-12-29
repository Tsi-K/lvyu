import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_meta.dart';
import '../../core/app_scope.dart';
import '../../core/legacy_keys.dart';
import '../../core/update_checker.dart';
import '../../design/tokens.dart';
import '../../design/travel_motifs.dart';
import 'whats_new_dialog.dart';

/// 升级公告已读版本：`lvyu.upgrade.lastAnnouncedVersion.v1`。
class UpgradeAnnouncementStore {
  const UpgradeAnnouncementStore();

  static const String key = 'lvyu.upgrade.lastAnnouncedVersion.v1';

  /// 升级后第一次打开时返回 true；当前版本已看过、全新安装返回 false。
  ///
  /// - 已有旧品牌存档（v0.9.7 及更早）或已记录较旧版本号 → 首开弹出本版说明；
  /// - 全新安装没有旧存档 → 静默记录当前版本，不被第二个弹窗打断，但以后升级
  ///   仍能按版本号变化触发；
  /// - 已记录当前版本 → 同版本不再重复弹。
  Future<bool> shouldAnnounce() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? announced = prefs.getString(key);
      if (announced != null) {
        return compareVersions(announced, AppMeta.version) < 0;
      }
      final bool hasLegacy = prefs.getKeys().any(
            (String k) => k.startsWith(LegacyStorageKeys.prefix),
          );
      if (hasLegacy) {
        return true;
      }
      // 新装没有历史键：记下本版，为下一次版本升级留下可比较的起点。
      await prefs.setString(key, AppMeta.version);
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> markAnnounced() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, AppMeta.version);
    } catch (_) {
      // 记不住只影响是否再次提醒，不阻断启动。
    }
  }
}

/// 挂在主框架外层的升级公告闸门：首帧渲染完成后检查一次。
class UpgradeAnnouncementGate extends StatefulWidget {
  const UpgradeAnnouncementGate({
    super.key,
    required this.child,
    this.store = const UpgradeAnnouncementStore(),
  });

  final Widget child;
  final UpgradeAnnouncementStore store;

  @override
  State<UpgradeAnnouncementGate> createState() =>
      _UpgradeAnnouncementGateState();
}

class _UpgradeAnnouncementGateState extends State<UpgradeAnnouncementGate> {
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    if (_checked || !mounted) {
      return;
    }
    _checked = true;
    await maybeShowUpgradeAnnouncement(context, store: widget.store);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 升级后首次打开时展示本版（v0.10.1）更新亮点。返回是否实际展示了弹窗。
Future<bool> maybeShowUpgradeAnnouncement(
  BuildContext context, {
  UpgradeAnnouncementStore store = const UpgradeAnnouncementStore(),
}) async {
  if (!await store.shouldAnnounce()) {
    return false;
  }
  if (!context.mounted) {
    return false;
  }
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => UpgradeAnnouncementDialog(
      onViewNotes: () {
        Navigator.of(dialogContext).pop();
        unawaited(showDialog<void>(
          context: context,
          builder: (_) => const WhatsNewDialog(),
        ));
      },
    ),
  );
  // 仅在公告真正展示结束（关闭 / 开始体验）后记为已读：弹窗未渲染即退出时下次仍会提醒。
  await store.markAnnounced();
  return true;
}

/// 升级后首开的更新提示：手机与宽屏共用三条一句话功能亮点，一页读完。
///
/// 详细实现与验证不进入这里；用户只在这里看到本版能直接感受到的功能变化。
class UpgradeAnnouncementDialog extends StatelessWidget {
  const UpgradeAnnouncementDialog({super.key, this.onViewNotes});

  final VoidCallback? onViewNotes;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Size screen = MediaQuery.sizeOf(context);
    final double screenHeight = screen.height;
    final bool mobile = screen.width < 600;
    final List<(IconData, String, Color)> points = <(IconData, String, Color)>[
      (
        Icons.article_outlined,
        'upgrade.point.1',
        p.primary,
      ),
      (
        Icons.system_update_alt_rounded,
        'upgrade.point.2',
        p.clay,
      ),
      (
        Icons.menu_book_rounded,
        'upgrade.point.3',
        p.success,
      ),
    ];
    return Dialog(
      key: const ValueKey<String>('upgrade.dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: p.lineSoft),
      ),
      child: ConstrainedBox(
        key: const ValueKey<String>('upgrade.sheet'),
        constraints: BoxConstraints(
          maxWidth: mobile ? 420 : 560,
          maxHeight: screenHeight * (mobile ? 0.78 : 0.9),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double heroHeight =
                      mobile ? 96 : (constraints.maxWidth >= 480 ? 172 : 118);
                  return Container(
                    height: heroHeight,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          Color(0xFF084E49),
                          Color(0xFF0C6B64),
                          Color(0xFF128579),
                        ],
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        Image.asset(
                          'assets/images/travel/whats-new-hero.png',
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          opacity: const AlwaysStoppedAnimation<double>(0.96),
                          excludeFromSemantics: true,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              stops: <double>[0, 0.58, 1],
                              colors: <Color>[
                                Color(0xEE07443F),
                                Color(0xB307443F),
                                Color(0x3307443F),
                              ],
                            ),
                          ),
                        ),
                        const SongketMotif(
                          color: Color(0xFFF6D58C),
                          opacity: 0.05,
                          cell: 30,
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            mobile ? 16 : 24,
                            mobile ? 12 : 18,
                            16,
                            mobile ? 12 : 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0x33F6D58C),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                      color: const Color(0x88F6D58C)),
                                ),
                                child: Text(
                                  'Jalan-Jalan Lvyu · v${AppMeta.version}',
                                  style: context.tt.labelSmall?.copyWith(
                                    color: const Color(0xFFFFF8EC),
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              SizedBox(height: mobile ? 4 : 8),
                              Text(
                                context.t('upgrade.title'),
                                style: (mobile
                                        ? context.tt.titleMedium
                                        : context.tt.titleLarge)
                                    ?.copyWith(
                                  color: const Color(0xFFFFF8EC),
                                  fontWeight: FontWeight.w700,
                                  height: mobile ? 1.2 : 1.3,
                                  fontFamily: 'NotoSerifSC',
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: IconButton(
                            key: const ValueKey<String>('upgrade.close'),
                            tooltip: context.t('update.whatsNewClose'),
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(Icons.close_rounded, size: 20),
                            color: const Color(0xFFFFF8EC),
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0x66000000),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              Padding(
                padding: mobile
                    ? const EdgeInsets.fromLTRB(16, 12, 16, 16)
                    : const EdgeInsets.fromLTRB(24, 18, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    NyonyaTileBand(height: mobile ? 4 : 5),
                    SizedBox(height: mobile ? 10 : 16),
                    for (int i = 0; i < points.length; i++) ...<Widget>[
                      Padding(
                        key: ValueKey<String>('upgrade.point.${i + 1}'),
                        padding: EdgeInsets.symmetric(
                          vertical: mobile ? 6 : 7,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Icon(
                                points[i].$1,
                                size: 19,
                                color: points[i].$3,
                              ),
                            ),
                            const SizedBox(width: AppSpace.sm),
                            Expanded(
                              child: Text(
                                context.t(points[i].$2),
                                style: context.tt.bodyMedium?.copyWith(
                                  color: p.ink,
                                  height: 1.45,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(height: mobile ? 10 : 20),
                    Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        if (onViewNotes != null)
                          TextButton(
                            key: const ValueKey<String>('upgrade.viewNotes'),
                            onPressed: onViewNotes,
                            child: Text(context.t('upgrade.viewNotes')),
                          ),
                        FilledButton.icon(
                          key: const ValueKey<String>('upgrade.cta'),
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.explore_rounded, size: 18),
                          label: Text(context.t('upgrade.cta')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
