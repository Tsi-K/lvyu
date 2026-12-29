import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/profile/upgrade_announcement.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

Widget _testApp() {
  return LvyuApp(
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
    recorder: FakeRecorder(),
    player: FakeSpeechPlayer(),
  );
}

String _allText(WidgetTester tester) {
  return tester
      .widgetList<RichText>(find.byType(RichText))
      .map((RichText t) => t.text.toPlainText())
      .join('\n');
}

Widget _gateHost(Widget child) {
  final SettingsController settings = SettingsController();
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

double _dialogScrollExtent(WidgetTester tester) {
  final Finder scrollable = find
      .descendant(
        of: find.byKey(const ValueKey<String>('upgrade.dialog')),
        matching: find.byType(Scrollable),
      )
      .first;
  return tester.state<ScrollableState>(scrollable).position.maxScrollExtent;
}

void main() {
  testWidgets('恢复的后台任务先收成很小浮窗：点开放大显示进度，关闭缩回且不丢任务', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 932);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _accountJson,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
      'lvyu.update.task.v1': jsonEncode(<String, Object>{
        'schema': 1,
        'phase': 'paused',
        'version': '0.11.6',
        'tag': 'v0.11.6',
        'assetUrl': 'https://example.com/lvyu-android-0.11.6.apk',
        'expectedSha256': '',
        'totalBytes': 100000,
        'receivedBytes': 38000,
        'partPath': '',
        'finalPath': '',
        'detail': 'restored-after-restart',
        'updatedAt': 1,
      }),
    });
    // 注入后台更新管理器（真实网络为不可达地址，仅用于恢复后静态展示暂停态）。
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    final Finder mini = find.byKey(const ValueKey<String>('update.bg.mini'));
    expect(mini, findsOneWidget);
    expect(find.byKey(const ValueKey<String>('update.bg.pill')), findsNothing);
    final Rect bubble = tester.getRect(mini);
    expect(bubble.width, lessThanOrEqualTo(52));
    expect(bubble.height, lessThanOrEqualTo(52));
    expect(bubble.right, lessThanOrEqualTo(430));
    expect(_allText(tester), isNot(contains('支持断点续传')));
    await tester.tap(mini);
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('update.bg.pill')), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing,
        reason: '放大只是紧凑控制卡，不再打开大段说明弹窗');
    expect(find.byKey(const ValueKey<String>('update.bg.action')),
        findsOneWidget);
    expect(_allText(tester), contains('已暂停 · 38%'));
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey<String>('update.bg.progress')),
          )
          .value,
      closeTo(0.38, 0.001),
    );
    await tester.tap(find.byKey(const ValueKey<String>('update.bg.hide')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.bg.pill')), findsNothing);
    expect(find.byKey(const ValueKey<String>('update.bg.mini')), findsOneWidget,
        reason: '关闭只缩回小浮窗，暂停的后台任务仍保留');
    expect(tester.takeException(), isNull);
  });

  testWidgets('升级后首次打开弹窗：旧版用户只公告一次，手机一页展示三条功能亮点并可关闭', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 860);
    addTearDown(tester.view.reset);
    const String oldPrefix = 'lu' 'yu.';
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}onboarded.v1': true,
    });
    const UpgradeAnnouncementStore store = UpgradeAnnouncementStore();
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('HOME READY'))),
    )));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('upgrade.dialog')), findsOneWidget);
    expect(_allText(tester), contains('v0.11.5 更新了什么'));
    for (final String point in <String>[
      '更新说明只留这版的功能亮点，手机上不用长滑',
      '检查更新直接显示新版功能，版本与操作一眼看清',
      'README 恢复完整项目说明，更新内容只写功能',
    ]) {
      expect(_allText(tester), contains(point));
    }
    for (int i = 1; i <= 3; i++) {
      expect(find.byKey(ValueKey<String>('upgrade.point.$i')), findsOneWidget);
    }
    expect(_allText(tester), isNot(contains('目录先看评分')),
        reason: '首开提示不再铺技术说明与长卡');
    expect(_allText(tester), isNot(contains('阿游更懂停顿')));
    final Rect mobileDialog = tester.getRect(
      find.byKey(const ValueKey<String>('upgrade.sheet')),
    );
    expect(mobileDialog.height, lessThan(400),
        reason: '手机首开更新提示收成短标题、三条亮点与按钮，一页能读完');
    expect(_dialogScrollExtent(tester), 0,
        reason: '手机首开公告本身不需要向下滑动才能看到操作');
    expect(_allText(tester), isNot(contains('v0.9.6 新增内容')));
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final Finder cta = find.byKey(const ValueKey<String>('upgrade.cta'));
    await tester.scrollUntilVisible(
      cta,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(cta);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsNothing);
    expect(find.text('HOME READY'), findsOneWidget);
    expect(prefs.getString(UpgradeAnnouncementStore.key), '0.11.5');
    expect(await store.shouldAnnounce(), isFalse);

    // 再次启动同一个版本不再弹窗。
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('HOME AGAIN'))),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsNothing);
    expect(find.text('HOME AGAIN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('全新安装不弹公告，但记下当前版本供下一次升级提醒', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.onboarded.v1': true,
    });
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('FRESH'))),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsNothing);
    expect(find.text('FRESH'), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UpgradeAnnouncementStore.key), '0.11.5');
  });

  testWidgets('旧品牌键仍残留时，已公告过本版的存档不会重复弹窗', (
    WidgetTester tester,
  ) async {
    const String oldPrefix = 'lu' 'yu.';
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}onboarded.v1': true,
      UpgradeAnnouncementStore.key: '0.11.5',
    });
    const UpgradeAnnouncementStore store = UpgradeAnnouncementStore();
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('ALREADY ANNOUNCED'))),
    )));
    await tester.pumpAndSettle();
    expect(await store.shouldAnnounce(), isFalse);
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsNothing);
    expect(find.text('ALREADY ANNOUNCED'), findsOneWidget);
  });

  testWidgets('已记录上一版本时，即使没有旧品牌键也会首开提醒本版更新一次', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      UpgradeAnnouncementStore.key: '0.9.7',
    });
    const UpgradeAnnouncementStore store = UpgradeAnnouncementStore();
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('UPDATED'))),
    )));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('upgrade.dialog')), findsOneWidget);
    expect(_allText(tester), contains('更新说明只留这版的功能亮点，手机上不用长滑'));
    final Finder cta = find.byKey(const ValueKey<String>('upgrade.cta'));
    await tester.scrollUntilVisible(
      cta,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(cta);
    await tester.pumpAndSettle();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UpgradeAnnouncementStore.key), '0.11.5');
    expect(await store.shouldAnnounce(), isFalse);
  });

  testWidgets('宽屏首开公告也共用三条功能亮点，不再铺长导语和四张说明卡', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 800);
    addTearDown(tester.view.reset);
    const String oldPrefix = 'lu' 'yu.';
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}onboarded.v1': true,
    });
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('HOME READY'))),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('upgrade.dialog')), findsOneWidget);
    for (int i = 1; i <= 3; i++) {
      expect(find.byKey(ValueKey<String>('upgrade.point.$i')), findsOneWidget);
    }
    expect(_allText(tester), contains('v0.11.5 更新了什么'));
    expect(_allText(tester), contains('README 恢复完整项目说明，更新内容只写功能'));
    expect(_allText(tester), isNot(contains('目录先看评分')),
        reason: '宽屏也不再显示长篇技术卡');
    expect(_dialogScrollExtent(tester), 0,
        reason: '三条功能亮点在首开公告中一页读完');
    expect(tester.takeException(), isNull);
  });

  testWidgets('升级公告可直达本版更新说明', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 860);
    addTearDown(tester.view.reset);
    const String oldPrefix = 'lu' 'yu.';
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}onboarded.v1': true,
    });
    await tester.pumpWidget(_gateHost(const UpgradeAnnouncementGate(
      child: Scaffold(body: Center(child: Text('HOME READY'))),
    )));
    await tester.pumpAndSettle();
    final Finder viewNotes =
        find.byKey(const ValueKey<String>('upgrade.viewNotes'));
    await tester.scrollUntilVisible(viewNotes, 200,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(viewNotes);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.whatsNewDialog')),
        findsOneWidget);
    expect(_allText(tester), contains('旅语 Lvyu v0.11.5'));
    expect(_allText(tester), contains('README'));
    expect(_allText(tester), isNot(contains('\uFFFD')));
    await tester.tap(find.byKey(const ValueKey<String>('update.whatsNewDone')));
    await tester.pumpAndSettle();
    expect(find.text('HOME READY'), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UpgradeAnnouncementStore.key), '0.11.5');
    expect(tester.takeException(), isNull);
  });

  testWidgets('「我的 → 关于」展示本版更新说明入口、文旅封面与重新打开指引', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 1400);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _accountJson,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.4')));
    await tester.pumpAndSettle();
    final Finder scrollable = find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first;
    final Finder aboutEntry = find.byKey(const Key('profile.about.whatsNew'));
    await tester.scrollUntilVisible(aboutEntry, 280, scrollable: scrollable);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.aboutOrigin')), findsOneWidget);
    expect(find.text('更新说明'), findsOneWidget);
    expect(find.textContaining('v0.11.5 · 更新说明一页读完，README 恢复完整项目介绍'), findsOneWidget);
    expect(find.textContaining('v0.9.6 新增内容'), findsNothing);
    expect(find.byKey(const Key('profile.whatsNewTile')), findsNothing,
        reason: '更新说明入口按用户要求移到关于区块，不在账号与更新里重复');
    await tester.tap(aboutEntry);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.whatsNewDialog')),
        findsOneWidget);
    expect(_allText(tester), contains('v0.11.5 · 更新说明'));
    expect(_allText(tester), contains('旅语 Lvyu v0.11.5'));
    await tester.tap(find.byKey(const ValueKey<String>('update.whatsNewDone')));
    await tester.pumpAndSettle();

    final Finder reopen = find.byKey(const Key('profile.about.reopenGuide'));
    await tester.scrollUntilVisible(reopen, 240, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(reopen);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('home.guide.sheetClose')),
        findsOneWidget);
    expect(_allText(tester), contains('初到旅语 · 四步会客'));
    expect(_allText(tester), contains('今天的第一句，已经替你选好。'));
    expect(tester.takeException(), isNull);
  });
}
