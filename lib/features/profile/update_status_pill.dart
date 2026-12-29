import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/app_update_controller.dart';
import '../../core/background_update_manager.dart';
import '../../design/tokens.dart';

/// 更新失败分类的三语说明，供更新弹窗与后台任务胶囊共用。
String backgroundUpdateFailureText(
    BuildContext context, AppUpdateFailure? failure) {
  switch (failure) {
    case AppUpdateFailure.unsupported:
      return context.t('update.failure.unsupported');
    case AppUpdateFailure.missingAsset:
      return context.t('update.failure.missingAsset');
    case AppUpdateFailure.network:
      return context.t('update.failure.network');
    case AppUpdateFailure.server:
      return context.t('update.failure.server');
    case AppUpdateFailure.checksum:
      return context.t('update.failure.checksum');
    case AppUpdateFailure.storage:
      return context.t('update.failure.storage');
    case AppUpdateFailure.permission:
      return context.t('update.failure.permission');
    case AppUpdateFailure.signatureMismatch:
      return context.t('update.failure.signature');
    case AppUpdateFailure.untrustedSignature:
      return context.t('update.failure.untrustedSignature');
    case AppUpdateFailure.missingDigest:
      return context.t('update.failure.missingDigest');
    case AppUpdateFailure.untrustedSource:
      return context.t('update.failure.untrustedSource');
    case AppUpdateFailure.packageMismatch:
      return context.t('update.failure.package');
    case AppUpdateFailure.notNewer:
      return context.t('update.failure.notNewer');
    case AppUpdateFailure.installerUnavailable:
      return context.t('update.failure.installer');
    case AppUpdateFailure.unknown:
    case null:
      return context.t('update.failure.unknown');
  }
}

String updateMegabytes(int bytes) {
  if (bytes <= 0) {
    return '0.0';
  }
  return (bytes / (1024 * 1024)).toStringAsFixed(1);
}

String backgroundUpdateSummary(
  BuildContext context,
  BackgroundUpdateState state,
) {
  final String version = state.version.isEmpty ? '' : state.version;
  switch (state.phase) {
    case BackgroundUpdatePhase.downloading:
      final double? progress = state.progress;
      if (progress == null) {
        return context.tn('update.bg.downloadingUnknown', <String, String>{
          'version': version,
          'received': updateMegabytes(state.receivedBytes),
        });
      }
      return context.tn('update.bg.downloading', <String, String>{
        'version': version,
        'pct': '${state.percent}',
      });
    case BackgroundUpdatePhase.paused:
      if (state.detail == 'restored-after-restart') {
        return context.t('update.bg.restored');
      }
      if (state.detail == 'restored-needs-restart') {
        return context.t('update.bg.needsRestart');
      }
      return context.tn('update.bg.paused', <String, String>{
        'version': version,
        'pct': '${state.percent}',
      });
    case BackgroundUpdatePhase.verifying:
      return context.t('update.bg.verifying');
    case BackgroundUpdatePhase.ready:
      return context.tn('update.bg.ready', <String, String>{
        'version': version,
      });
    case BackgroundUpdatePhase.installing:
      return context.t('update.button.installing');
    case BackgroundUpdatePhase.waitingForPermission:
      return context.t('update.permissionHint');
    case BackgroundUpdatePhase.installPrompted:
      return context.t('update.bg.installedPrompt');
    case BackgroundUpdatePhase.failed:
      return '${context.t('update.bg.failed')} ${backgroundUpdateFailureText(context, state.failure)}';
    case BackgroundUpdatePhase.cancelled:
      return context.t('update.bg.cancelled');
    case BackgroundUpdatePhase.idle:
      return '';
  }
}

/// 放大卡里只显示一行短状态；长说明留给读屏语义，不堆在界面上。
String compactBackgroundUpdateStatus(
  BuildContext context,
  BackgroundUpdateState state,
) {
  final AppLanguage lang = context.language;
  final String v = state.version.isEmpty ? '' : ' v${state.version}';
  final String pct = '${state.percent}%';
  switch (state.phase) {
    case BackgroundUpdatePhase.downloading:
      return switch (lang) {
        AppLanguage.zh => '正在下载$v · $pct',
        AppLanguage.en => 'Downloading$v · $pct',
        AppLanguage.ms => 'Memuat turun$v · $pct',
      };
    case BackgroundUpdatePhase.paused:
      return switch (lang) {
        AppLanguage.zh => '已暂停 · $pct',
        AppLanguage.en => 'Paused · $pct',
        AppLanguage.ms => 'Dijeda · $pct',
      };
    case BackgroundUpdatePhase.verifying:
      return switch (lang) {
        AppLanguage.zh => '正在验证安装包',
        AppLanguage.en => 'Verifying package',
        AppLanguage.ms => 'Mengesahkan pakej',
      };
    case BackgroundUpdatePhase.ready:
      return switch (lang) {
        AppLanguage.zh => '可以安装$v',
        AppLanguage.en => 'Ready to install$v',
        AppLanguage.ms => 'Sedia dipasang$v',
      };
    case BackgroundUpdatePhase.installing:
      return switch (lang) {
        AppLanguage.zh => '正在安装',
        AppLanguage.en => 'Installing',
        AppLanguage.ms => 'Memasang',
      };
    case BackgroundUpdatePhase.waitingForPermission:
      return switch (lang) {
        AppLanguage.zh => '等待安装权限',
        AppLanguage.en => 'Waiting for permission',
        AppLanguage.ms => 'Menunggu kebenaran',
      };
    case BackgroundUpdatePhase.installPrompted:
      return switch (lang) {
        AppLanguage.zh => '安装器已打开',
        AppLanguage.en => 'Installer opened',
        AppLanguage.ms => 'Pemasang dibuka',
      };
    case BackgroundUpdatePhase.failed:
      return switch (lang) {
        AppLanguage.zh => '下载失败，可重试',
        AppLanguage.en => 'Download failed — retry',
        AppLanguage.ms => 'Muat turun gagal — cuba lagi',
      };
    case BackgroundUpdatePhase.cancelled:
      return switch (lang) {
        AppLanguage.zh => '更新已取消',
        AppLanguage.en => 'Update cancelled',
        AppLanguage.ms => 'Kemas kini dibatalkan',
      };
    case BackgroundUpdatePhase.idle:
      return '';
  }
}

Color _phaseColor(BuildContext context, BackgroundUpdatePhase phase) {
  final AppPalette p = context.palette;
  switch (phase) {
    case BackgroundUpdatePhase.downloading:
    case BackgroundUpdatePhase.verifying:
    case BackgroundUpdatePhase.installing:
      return p.primary;
    case BackgroundUpdatePhase.paused:
    case BackgroundUpdatePhase.waitingForPermission:
      return p.warning;
    case BackgroundUpdatePhase.ready:
    case BackgroundUpdatePhase.installPrompted:
      return p.success;
    case BackgroundUpdatePhase.failed:
      return p.danger;
    case BackgroundUpdatePhase.cancelled:
    case BackgroundUpdatePhase.idle:
      return p.inkMuted;
  }
}

IconData _phaseIcon(BackgroundUpdatePhase phase) {
  switch (phase) {
    case BackgroundUpdatePhase.downloading:
      return Icons.downloading_rounded;
    case BackgroundUpdatePhase.paused:
      return Icons.pause_circle_outline_rounded;
    case BackgroundUpdatePhase.verifying:
      return Icons.verified_user_outlined;
    case BackgroundUpdatePhase.ready:
      return Icons.check_circle_rounded;
    case BackgroundUpdatePhase.installing:
      return Icons.settings_rounded;
    case BackgroundUpdatePhase.waitingForPermission:
      return Icons.security_update_warning_rounded;
    case BackgroundUpdatePhase.installPrompted:
      return Icons.task_alt_rounded;
    case BackgroundUpdatePhase.failed:
      return Icons.error_outline_rounded;
    case BackgroundUpdatePhase.cancelled:
      return Icons.cancel_outlined;
    case BackgroundUpdatePhase.idle:
      return Icons.system_update_alt_rounded;
  }
}

/// 让其他界面（例如「我的」顶栏更新图标）请求重新显示并展开更新浮窗。
///
/// 浮窗本身只在 [UpdateStatusOverlay] 里；下载任务仍完全由
/// [BackgroundUpdateManager] 持有。这里只发一个「请恢复浮窗」的信号，
/// 不会开始、暂停、重试或取消下载。
abstract final class UpdateOverlayController {
  static final ValueNotifier<int> _restoreRequests = ValueNotifier<int>(0);

  static void restore() {
    _restoreRequests.value++;
  }

  static void addRestoreListener(VoidCallback listener) {
    _restoreRequests.addListener(listener);
  }

  static void removeRestoreListener(VoidCallback listener) {
    _restoreRequests.removeListener(listener);
  }
}

/// 全应用后台更新浮层：只有一个很小的进度浮窗。
///
/// - 下载时默认只占右下角 48×48：进度环 + 阶段图标，不铺开说明；
/// - 点按才放大成约 300px 的紧凑控制卡：一行状态、进度条和必要操作；
/// - 「关闭」只把控制卡缩回小浮窗，不取消、不暂停、不清除后台任务；
/// - 可拖动并记住位置；不再自动展开、不再有闲置计时器或大段明细弹窗。
class UpdateStatusOverlay extends StatefulWidget {
  const UpdateStatusOverlay({
    super.key,
    required this.manager,
    required this.navigatorKey,
    required this.child,
  });

  final BackgroundUpdateManager manager;

  /// 保留原有构造签名供应用根与测试注入；紧凑浮层本身不打开新路由。
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  /// 浮窗归一化位置（0~1）的持久化键；值形如 `{"fx":0.5,"fy":0.9}`。
  static const String positionKey = 'lvyu.update.overlay.v1';

  @override
  State<UpdateStatusOverlay> createState() => _UpdateStatusOverlayState();
}

class _UpdateStatusOverlayState extends State<UpdateStatusOverlay> {
  bool _expanded = false;
  bool _dragging = false;
  bool _wasActive = false;
  double? _fx;
  double? _fy;
  Offset _dragStartPx = Offset.zero;
  final GlobalKey _boxKey = GlobalKey();
  final GlobalKey _cardKey = GlobalKey();

  BackgroundUpdateManager get manager => widget.manager;

  @override
  void initState() {
    super.initState();
    _wasActive = manager.state.isActive;
    manager.addListener(_onManagerChanged);
    UpdateOverlayController.addRestoreListener(_onRestoreRequested);
    unawaited(_loadPosition());
  }

  @override
  void didUpdateWidget(covariant UpdateStatusOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.manager, widget.manager)) {
      oldWidget.manager.removeListener(_onManagerChanged);
      widget.manager.addListener(_onManagerChanged);
      _wasActive = widget.manager.state.isActive;
      _expanded = false;
    }
  }

  @override
  void dispose() {
    manager.removeListener(_onManagerChanged);
    UpdateOverlayController.removeRestoreListener(_onRestoreRequested);
    super.dispose();
  }

  Future<void> _loadPosition() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(UpdateStatusOverlay.positionKey);
      if (raw == null || raw.isEmpty) {
        return;
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      final double? fx = (decoded['fx'] as num?)?.toDouble();
      final double? fy = (decoded['fy'] as num?)?.toDouble();
      if (!mounted || fx == null || fy == null) {
        return;
      }
      setState(() {
        _fx = fx.clamp(0.0, 1.0).toDouble();
        _fy = fy.clamp(0.0, 1.0).toDouble();
      });
    } catch (_) {
      // 存档损坏时回到默认停靠位置，不影响更新任务。
    }
  }

  Future<void> _savePosition() async {
    final double? fx = _fx;
    final double? fy = _fy;
    if (fx == null || fy == null) {
      return;
    }
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        UpdateStatusOverlay.positionKey,
        jsonEncode(<String, double>{'fx': fx, 'fy': fy}),
      );
    } catch (_) {
      // 位置只是体验偏好，写失败不打断下载。
    }
  }

  void _onManagerChanged() {
    if (!mounted) {
      return;
    }
    final bool active = manager.state.isActive;
    if (active == _wasActive) {
      return;
    }
    _wasActive = active;
    // 新任务总从小浮窗开始；任务结束收起，下次任务不会继承展开态。
    setState(() => _expanded = false);
  }

  void _expand() {
    if (!manager.state.isActive) {
      return;
    }
    setState(() => _expanded = true);
  }

  void _collapse() {
    setState(() => _expanded = false);
  }

  /// 顶栏更新图标被点击：只恢复/放大浮窗，不改变后台任务阶段。
  void _onRestoreRequested() {
    if (!mounted || !manager.state.isActive) {
      return;
    }
    _expand();
  }

  void _onPanStart(DragStartDetails details) {
    if (!manager.state.isActive) {
      return;
    }
    final RenderBox? box =
        _boxKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? card =
        _cardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || card == null || !box.hasSize || !card.hasSize) {
      return;
    }
    final Offset local = box.globalToLocal(card.localToGlobal(Offset.zero));
    final double freeX = box.size.width - card.size.width;
    final double freeY = box.size.height - card.size.height;
    _fx = freeX > 0 ? (local.dx / freeX).clamp(0.0, 1.0).toDouble() : 0.5;
    _fy = freeY > 0 ? (local.dy / freeY).clamp(0.0, 1.0).toDouble() : 0.5;
    _dragStartPx =
        Offset(_fx! * (freeX > 0 ? freeX : 0), _fy! * (freeY > 0 ? freeY : 0));
    _dragging = true;
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_dragging) {
      return;
    }
    final RenderBox? box =
        _boxKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? card =
        _cardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || card == null || !box.hasSize || !card.hasSize) {
      return;
    }
    final double freeX =
        (box.size.width - card.size.width).clamp(0.0, double.infinity);
    final double freeY =
        (box.size.height - card.size.height).clamp(0.0, double.infinity);
    _dragStartPx += details.delta;
    setState(() {
      _fx = freeX > 0
          ? (_dragStartPx.dx / freeX).clamp(0.0, 1.0).toDouble()
          : 0.5;
      _fy = freeY > 0
          ? (_dragStartPx.dy / freeY).clamp(0.0, 1.0).toDouble()
          : 0.5;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_dragging) {
      return;
    }
    _dragging = false;
    unawaited(_savePosition());
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: manager,
      builder: (BuildContext context, Widget? _) {
        final BackgroundUpdateState state = manager.state;
        final bool wide =
            MediaQuery.sizeOf(context).width >= AppLayout.sidebarBreakpoint;
        return Stack(
          children: <Widget>[
            Positioned.fill(child: widget.child),
            if (state.isActive)
              Positioned.fill(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: SizedBox.expand(
                      key: _boxKey,
                      child: LayoutBuilder(
                        builder: (
                          BuildContext context,
                          BoxConstraints constraints,
                        ) {
                          final bool custom = _fx != null && _fy != null;
                          final Widget floating = _expanded
                              ? _UpdateStatusPill(
                                  manager: manager,
                                  state: state,
                                  onClose: _collapse,
                                )
                              : _UpdateMiniBubble(
                                  state: state,
                                  onExpand: _expand,
                                );
                          final double maxCardW = wide
                              ? 320
                              : math.max(120.0,
                                  math.min(320.0, constraints.maxWidth - 76));
                          final Widget bounded = ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxCardW),
                            child: KeyedSubtree(
                              key: _cardKey,
                              child: floating,
                            ),
                          );
                          final Widget interactive = MouseRegion(
                            cursor: _dragging
                                ? SystemMouseCursors.grabbing
                                : SystemMouseCursors.grab,
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onPanStart: _onPanStart,
                              onPanUpdate: _onPanUpdate,
                              onPanEnd: _onPanEnd,
                              child: bounded,
                            ),
                          );
                          if (!custom) {
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: wide ? AppSpace.lg : 66,
                              ),
                              child: Align(
                                alignment: Alignment.bottomRight,
                                child: interactive,
                              ),
                            );
                          }
                          return Align(
                            alignment: Alignment(_fx! * 2 - 1, _fy! * 2 - 1),
                            child: interactive,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 紧凑放大卡：一行当前状态、必要进度条和一个上下文操作，不再写说明段。
class _UpdateStatusPill extends StatelessWidget {
  const _UpdateStatusPill({
    required this.manager,
    required this.state,
    required this.onClose,
  });

  final BackgroundUpdateManager manager;
  final BackgroundUpdateState state;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color status = _phaseColor(context, state.phase);
    final String summary = compactBackgroundUpdateStatus(context, state);
    final bool showBar = state.phase == BackgroundUpdatePhase.downloading ||
        state.phase == BackgroundUpdatePhase.paused ||
        state.phase == BackgroundUpdatePhase.verifying;
    return SizedBox(
      width: 300,
      child: Material(
        key: const ValueKey<String>('update.bg.pill'),
        color: p.surfaceRaised,
        elevation: 2,
        shadowColor: fade(p.shadow, p.isDark ? 0.28 : 0.18),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: p.lineSoft, width: AppStroke.hair),
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(_phaseIcon(state.phase), size: 20, color: status),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Semantics(
                      liveRegion: state.phase != BackgroundUpdatePhase.downloading ||
                          state.percent % 10 == 0,
                      child: Text(
                        summary,
                        key: const ValueKey<String>('update.bg.summary'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: context.t('update.bg.hide'),
                    child: InkResponse(
                      key: const ValueKey<String>('update.bg.hide'),
                      onTap: onClose,
                      radius: 18,
                      containedInkWell: true,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: p.inkMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (showBar) ...<Widget>[
                const SizedBox(height: AppSpace.sm),
                Padding(
                  padding: const EdgeInsets.only(right: AppSpace.sm),
                  child: _MiniProgress(state: state, color: status),
                ),
              ],
              const SizedBox(height: AppSpace.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.xs),
                    child: _PillAction(
                      manager: manager,
                      state: state,
                      status: status,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 默认的小浮窗：只占 48×48，进度环包住阶段图标，不显示说明文字。
class _UpdateMiniBubble extends StatelessWidget {
  const _UpdateMiniBubble({required this.state, required this.onExpand});

  final BackgroundUpdateState state;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color status = _phaseColor(context, state.phase);
    final double? progress = state.progress;
    final String summary = backgroundUpdateSummary(context, state);
    return Semantics(
      button: true,
      container: true,
      label: '${context.t('update.bg.title')} · $summary',
      hint: context.t('update.bg.expandHint'),
      child: Material(
        key: const ValueKey<String>('update.bg.mini'),
        color: p.surfaceRaised,
        elevation: 2,
        shadowColor: fade(p.shadow, p.isDark ? 0.28 : 0.18),
        shape: CircleBorder(side: BorderSide(color: p.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onExpand,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: CircularProgressIndicator(
                      key: const ValueKey<String>('update.bg.miniProgress'),
                      value: state.phase == BackgroundUpdatePhase.verifying
                          ? null
                          : progress,
                      strokeWidth: 3,
                      backgroundColor: fade(status, 0.18),
                      valueColor: AlwaysStoppedAnimation<Color>(status),
                    ),
                  ),
                ),
                Icon(_phaseIcon(state.phase), size: 17, color: status),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniProgress extends StatelessWidget {
  const _MiniProgress({required this.state, required this.color});

  final BackgroundUpdateState state;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double? value =
        state.phase == BackgroundUpdatePhase.verifying ? null : state.progress;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: LinearProgressIndicator(
        key: const ValueKey<String>('update.bg.progress'),
        value: value,
        minHeight: 4,
        backgroundColor: p.surfaceMuted,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

class _PillAction extends StatelessWidget {
  const _PillAction({
    required this.manager,
    required this.state,
    required this.status,
  });

  final BackgroundUpdateManager manager;
  final BackgroundUpdateState state;
  final Color status;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    String? label;
    VoidCallback? action;
    bool primary = true;
    switch (state.phase) {
      case BackgroundUpdatePhase.downloading:
        label = context.t('update.bg.pause');
        action = () => unawaited(manager.pause());
      case BackgroundUpdatePhase.paused:
        label = context.t('update.bg.resume');
        action = () => unawaited(manager.resume());
      case BackgroundUpdatePhase.verifying:
      case BackgroundUpdatePhase.installing:
        label = null;
      case BackgroundUpdatePhase.ready:
        label = context.t('update.bg.install');
        action = () => unawaited(manager.install());
      case BackgroundUpdatePhase.waitingForPermission:
        label = context.t('update.bg.authorize');
        action = () => unawaited(manager.install());
      case BackgroundUpdatePhase.installPrompted:
        label = context.t('update.bg.dismiss');
        action = () => unawaited(manager.dismiss());
        primary = false;
      case BackgroundUpdatePhase.failed:
        if (state.assetUrl.isEmpty) {
          label = context.t('update.bg.dismiss');
          action = () => unawaited(manager.dismiss());
        } else {
          label = context.t('update.bg.retry');
          action = () => unawaited(manager.retry());
        }
        primary = false;
      case BackgroundUpdatePhase.cancelled:
        label = context.t('update.bg.dismiss');
        action = () => unawaited(manager.dismiss());
        primary = false;
      case BackgroundUpdatePhase.idle:
        label = null;
    }
    if (label == null) {
      return const SizedBox.shrink();
    }
    final Color background = primary
        ? (status == p.success || status == p.primary ? p.primary : status)
        : Colors.transparent;
    final Color foreground = primary ? p.onPrimary : p.ink;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey<String>('update.bg.action'),
        onTap: action,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: primary ? null : Border.all(color: p.line),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: context.tt.labelLarge?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}
