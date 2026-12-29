import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/background_update_manager.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/profile/update_status_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 可控阶段变化的后台更新管理器替身：只驱动浮层，不触网也不碰平台通道。
class _FakeUpdateManager extends BackgroundUpdateManager {
  _FakeUpdateManager(BackgroundUpdateState initial) : _state = initial;

  BackgroundUpdateState _state;
  int pauseCalls = 0;
  int resumeCalls = 0;
  int retryCalls = 0;
  int installCalls = 0;
  int dismissCalls = 0;
  int cancelCalls = 0;

  @override
  BackgroundUpdateState get state => _state;

  void emit(BackgroundUpdateState next) {
    _state = next;
    notifyListeners();
  }

  @override
  Future<void> pause() async => pauseCalls++;

  @override
  Future<void> resume() async => resumeCalls++;

  @override
  Future<void> retry() async => retryCalls++;

  @override
  Future<void> install() async => installCalls++;

  @override
  Future<void> dismiss() async => dismissCalls++;

  @override
  Future<void> cancel() async => cancelCalls++;
}

BackgroundUpdateState _state(
  BackgroundUpdatePhase phase, {
  int received = 38000,
  int total = 100000,
}) {
  return BackgroundUpdateState(
    phase: phase,
    version: '0.10.2',
    tag: 'v0.10.2',
    assetUrl: 'https://example.com/lvyu-android-0.10.2.apk',
    totalBytes: total,
    receivedBytes: received,
  );
}

Widget _host(_FakeUpdateManager manager, GlobalKey<NavigatorState> navKey) {
  final SettingsController settings = SettingsController();
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(
      theme: AppTheme.light,
      navigatorKey: navKey,
      home: const Scaffold(
        body: Center(child: Text('LESSON CONTENT')),
      ),
      builder: (BuildContext context, Widget? child) => UpdateStatusOverlay(
        manager: manager,
        navigatorKey: navKey,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

void _useViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Finder _byKey(String key) => find.byKey(ValueKey<String>(key));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('后台更新默认只是一枚很小的进度浮窗；点开放大、关闭缩回且下载不中断', (
    WidgetTester tester,
  ) async {
    _useViewport(tester, const Size(390, 844));
    final _FakeUpdateManager manager =
        _FakeUpdateManager(_state(BackgroundUpdatePhase.downloading));
    final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_host(manager, navKey));
    await tester.pump();

    expect(_byKey('update.bg.mini'), findsOneWidget);
    expect(_byKey('update.bg.pill'), findsNothing,
        reason: '后台下载默认只留很小的浮窗，不主动铺开大卡片');
    final Rect mini = tester.getRect(_byKey('update.bg.mini'));
    expect(mini.width, lessThanOrEqualTo(52));
    expect(mini.height, lessThanOrEqualTo(52));
    expect(mini.right, lessThanOrEqualTo(390));
    expect(mini.bottom, lessThanOrEqualTo(844));
    expect(find.text('LESSON CONTENT'), findsOneWidget);
    expect(tester.getSemantics(_byKey('update.bg.mini')).label,
        contains('正在后台下载 v0.10.2 · 38%'));

    // 点小浮窗才放大为紧凑控制卡；不再有长说明或大弹窗。
    await tester.tap(_byKey('update.bg.mini'));
    await tester.pumpAndSettle();
    expect(_byKey('update.bg.pill'), findsOneWidget);
    expect(_byKey('update.bg.mini'), findsNothing);
    final Rect expanded = tester.getRect(_byKey('update.bg.pill'));
    expect(expanded.width, lessThanOrEqualTo(320));
    expect(expanded.height, lessThanOrEqualTo(170));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('正在下载 v0.10.2 · 38%'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('update.bg.progress')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('update.bg.action')),
        findsOneWidget);
    expect(find.textContaining('支持断点续传'), findsNothing,
        reason: '下载框只说当前进度和必要操作，不再堆说明文字');

    // 关闭只缩回小浮窗，不取消也不清除下载任务。
    await tester.tap(_byKey('update.bg.hide'));
    await tester.pumpAndSettle();
    expect(_byKey('update.bg.pill'), findsNothing);
    expect(_byKey('update.bg.mini'), findsOneWidget);
    expect(_byKey('update.bg.restore'), findsNothing);
    expect(manager.cancelCalls, 0);
    expect(manager.dismissCalls, 0);

    // 收起期间进度继续更新，但不会自行弹回。
    manager.emit(_state(BackgroundUpdatePhase.downloading, received: 64000));
    await tester.pump();
    expect(_byKey('update.bg.pill'), findsNothing);
    expect(_byKey('update.bg.mini'), findsOneWidget);
    expect(tester.getSemantics(_byKey('update.bg.mini')).label,
        contains('64%'));

    // 再次放大后仍能暂停、继续、重试、安装。
    await tester.tap(_byKey('update.bg.mini'));
    await tester.pumpAndSettle();
    expect(find.text('正在下载 v0.10.2 · 64%'), findsOneWidget);
    await tester.tap(_byKey('update.bg.action'));
    await tester.pump();
    expect(manager.pauseCalls, 1);

    manager.emit(_state(BackgroundUpdatePhase.paused, received: 64000));
    await tester.pump();
    await tester.tap(_byKey('update.bg.action'));
    await tester.pump();
    expect(manager.resumeCalls, 1);

    manager.emit(_state(BackgroundUpdatePhase.failed, received: 64000));
    await tester.pump();
    await tester.tap(_byKey('update.bg.action'));
    await tester.pump();
    expect(manager.retryCalls, 1);

    manager.emit(_state(BackgroundUpdatePhase.ready, received: 100000));
    await tester.pump();
    await tester.tap(_byKey('update.bg.action'));
    await tester.pump();
    expect(manager.installCalls, 1);

    manager.emit(const BackgroundUpdateState());
    await tester.pump();
    expect(_byKey('update.bg.mini'), findsNothing);
    expect(_byKey('update.bg.pill'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('小浮窗可拖动、限制在屏内并记住位置；阶段变化不会强行展开或改变大小', (
    WidgetTester tester,
  ) async {
    _useViewport(tester, const Size(360, 640));
    final _FakeUpdateManager manager =
        _FakeUpdateManager(_state(BackgroundUpdatePhase.downloading));
    final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_host(manager, navKey));
    await tester.pump();
    final Rect before = tester.getRect(_byKey('update.bg.mini'));

    await tester.drag(_byKey('update.bg.mini'), const Offset(-80, -220));
    await tester.pumpAndSettle();
    final Rect moved = tester.getRect(_byKey('update.bg.mini'));
    expect(moved.left, lessThan(before.left - 40));
    expect(moved.top, lessThan(before.top - 100));
    expect(moved.left, greaterThanOrEqualTo(16 - 0.5));
    expect(moved.top, greaterThanOrEqualTo(16 - 0.5));

    await tester.drag(_byKey('update.bg.mini'), const Offset(900, 900));
    await tester.pumpAndSettle();
    final Rect clamped = tester.getRect(_byKey('update.bg.mini'));
    expect(clamped.right, lessThanOrEqualTo(360 - 16 + 0.5));
    expect(clamped.bottom, lessThanOrEqualTo(640 - 16 + 0.5));

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? saved = prefs.getString(UpdateStatusOverlay.positionKey);
    expect(saved, isNotNull);
    final Map<String, dynamic> stored = jsonDecode(saved!) as Map<String, dynamic>;
    expect(stored['fx'], inInclusiveRange(0.0, 1.0));
    expect(stored['fy'], inInclusiveRange(0.0, 1.0));
    expect(stored['fx'] as double, greaterThan(0.99), reason: '拖到右下后应记住靠右');

    manager.emit(_state(BackgroundUpdatePhase.paused, received: 64000));
    await tester.pump();
    expect(_byKey('update.bg.mini'), findsOneWidget,
        reason: '阶段变化只更新小浮窗图标，不自行铺开');
    expect(_byKey('update.bg.pill'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(_host(manager, GlobalKey<NavigatorState>()));
    await tester.pumpAndSettle();
    expect(_byKey('update.bg.mini'), findsOneWidget);
    final Rect restored = tester.getRect(_byKey('update.bg.mini'));
    expect(restored.right, greaterThan(300));
    expect(restored.right, lessThanOrEqualTo(360 - 16 + 0.5));
    expect(restored.bottom, lessThanOrEqualTo(640 - 16 + 0.5));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
