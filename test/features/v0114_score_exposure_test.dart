import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_schema.dart';
import 'package:lvyu/core/router.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

void main() {
  testWidgets('录音评分外显在目录/列表：表达、口语任务与生词选择器点入前即可看到分数', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _account,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
      'lvyu.guide.coachmark.v1.seen': true,
      'lvyu.upgrade.lastAnnouncedVersion.v1': '0.11.4',
      'lvyu.settings.v1': jsonEncode(<String, Object>{
        'language': 'zh',
        'themeMode': 'light',
      }),
      'lvyu.assistant.v1': jsonEncode(<String, Object>{
        'version': 4,
        'muted': true,
        'messages': <Object>[],
      }),
      'lvyu.learning.v1': jsonEncode(<String, Object>{
        'lastFollowScores': <String, Object>{
          'exp.polite.01': <String, Object>{
            'overall': 86,
            'content': 90,
            'fluency': 78,
            'tipKey': 'score.tip.good',
            'at': '2026-12-29T20:00:00.000',
          },
          'vocab.v001': <String, Object>{
            'overall': 91,
            'content': 94,
            'fluency': 84,
            'tipKey': 'score.tip.good',
            'at': '2026-12-29T20:05:00.000',
          },
        },
        'bestScores': <String, Object>{'qa.001': 88},
      }),
    });
    await tester.pumpWidget(LvyuApp(
      askProfile: false,
      // 此用例只验证目录评分徽标；把无关的阿游首页提醒延后，避免平台字体差异
      // 让持续角色动画与 10 秒定时器在 pumpAndSettle 期间相互影响。
      ayouHomeBubbleDelay: const Duration(hours: 1),
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    final BuildContext home = tester.element(find.byType(HomePage));

    // 表达目录：点进句子前直接看到上次跟读综合分。
    unawaited(Routes.openBoard(home, BoardId.expressions));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    final Finder expressionBadge =
        find.byKey(const ValueKey<String>('score.badge.exp.polite.01'));
    expect(expressionBadge, findsOneWidget);
    expect(find.descendant(of: expressionBadge, matching: find.text('86')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.badge.exp.polite.02')),
        findsNothing,
        reason: '没录过 / 没出分的句子不显示假分数');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));

    // 口语任务目录：已保存的历史最高分同样外显。
    unawaited(Routes.openBoard(home, BoardId.oral));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    final Finder taskBadge =
        find.byKey(const ValueKey<String>('score.badge.qa.001'));
    expect(taskBadge, findsOneWidget);
    expect(find.descendant(of: taskBadge, matching: find.text('88')),
        findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));

    // 生词选择器是可滚动的词表目录：已跟读的词直接显示分数。
    unawaited(Routes.openVocab(home));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    await tester.tap(find.byKey(const ValueKey<String>('vocab.addButton')));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    final Finder vocabBadge =
        find.byKey(const ValueKey<String>('score.badge.vocab.v001'));
    expect(vocabBadge, findsOneWidget);
    expect(find.descendant(of: vocabBadge, matching: find.text('91')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
