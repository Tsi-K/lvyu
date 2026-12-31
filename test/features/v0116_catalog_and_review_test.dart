import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_schema.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/content/content_validator.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/academy/academy_controller.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/board/board_page.dart';
import 'package:lvyu/features/detail/content_detail_page.dart';
import 'package:lvyu/features/progress/progress_page.dart';

import '../support/harness.dart';

const String _longPrompt = '这道题只用于验证口语目录仍然显示受众标签，不与评分互相覆盖。';

ContentBundle _catalogBundle() {
  return buildBundle(
    groups: <ExpressionGroup>[
      groupWith(
        'exp.greet',
        <ContentItem>[
          item(
            'exp.greet.01',
            order: 1,
            zh: '你好',
            pinyin: 'nǐ hǎo',
            en: 'Hello',
            ms: 'Helo',
            level: 'A1',
          ),
          item(
            'exp.greet.02',
            order: 2,
            zh: '欢迎光临',
            pinyin: 'huān yíng guāng lín',
            en: 'Welcome',
            ms: 'Selamat datang',
            level: 'A2',
          ),
        ],
        titleZh: '问候与接待',
        level: 'A1',
      ),
      groupWith(
        'exp.directions',
        <ContentItem>[
          item(
            'exp.directions.01',
            order: 1,
            zh: '请问去双子塔怎么走？',
            pinyin: 'qǐng wèn qù shuāng zǐ tǎ zěn me zǒu',
            en: 'How do I get to the Petronas Towers?',
            ms: 'Bagaimana hendak ke Menara Petronas?',
            level: 'A2',
          ),
        ],
        order: 2,
        titleZh: '问路与方向',
        level: 'A2',
      ),
    ],
    tasks: <OralTask>[
      oralTask('qa.001', order: 1, promptZh: '这道题正好八十分。'),
      oralTask('qa.002', order: 2, promptZh: '这道题需要回练。'),
      oralTask(
        'qa.003',
        order: 3,
        promptZh: _longPrompt,
      ),
    ],
  );
}

SettingsController _settings() => SettingsController(language: AppLanguage.zh);

void _scoreRecord(LearningController learning, String id, int score) {
  learning.recordFollowScoreRecord(
    id,
    FollowScoreRecord(
      overall: score,
      content: score,
      fluency: score,
      tipKey: 'score.tip.good',
      at: DateTime(2027, 1, 1, 8),
    ),
  );
}

Widget _page({
  required Widget home,
  required ContentBundle bundle,
  required SettingsController settings,
  required LearningController learning,
  AcademyController? academy,
  List<NavigatorObserver> observers = const <NavigatorObserver>[],
}) {
  return AppScope(
    settings: settings,
    learning: learning,
    academy: academy,
    child: ContentScope(
      result: ContentLoadResult(bundle: bundle, issues: const <ContentIssue>[]),
      child: AudioScope(
        recorder: FakeRecorder(),
        player: FakeSpeechPlayer(),
        recognizer: FakeRecognizer(supported: false),
        child: MaterialApp(
          theme: AppTheme.light,
          home: home,
          navigatorObservers: observers,
        ),
      ),
    ),
  );
}

Future<void> _pumpTransition(WidgetTester tester) async {
  await tester.pump();
  for (int i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  testWidgets('A1/A2 等级、受众标签与评分同时显示，窄屏不溢出', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final SettingsController settings = _settings();
    final LearningController learning = LearningController();
    addTearDown(settings.dispose);
    addTearDown(learning.dispose);
    final ContentBundle bundle = _catalogBundle();
    _scoreRecord(learning, 'exp.greet.01', 86);
    learning.recordFollowScore('exp.greet.02', 74);
    learning.recordFollowScore('qa.001', 88);

    await tester.pumpWidget(_page(
      home: const BoardPage(board: BoardId.expressions),
      bundle: bundle,
      settings: settings,
      learning: learning,
    ));
    await tester.pump();

    final Finder firstBadge =
        find.byKey(const ValueKey<String>('score.badge.exp.greet.01'));
    final Finder firstLevel =
        find.byKey(const ValueKey<String>('level.tag.exp.greet.01'));
    final Finder secondBadge =
        find.byKey(const ValueKey<String>('score.badge.exp.greet.02'));
    final Finder secondLevel =
        find.byKey(const ValueKey<String>('level.tag.exp.greet.02'));
    expect(firstBadge, findsOneWidget);
    expect(find.descendant(of: firstBadge, matching: find.text('86')),
        findsOneWidget);
    expect(firstLevel, findsOneWidget);
    expect(find.descendant(of: firstLevel, matching: find.text('A1')),
        findsOneWidget);
    expect(secondBadge, findsOneWidget);
    expect(find.descendant(of: secondBadge, matching: find.text('74')),
        findsOneWidget);
    expect(secondLevel, findsOneWidget);
    expect(find.descendant(of: secondLevel, matching: find.text('A2')),
        findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_page(
      home: const BoardPage(board: BoardId.oral),
      bundle: bundle,
      settings: settings,
      learning: learning,
    ));
    await tester.pump();
    final Finder oralRow =
        find.byKey(const ValueKey<String>('oral.row.qa.001'));
    expect(oralRow, findsOneWidget);
    expect(
      find.descendant(
        of: oralRow,
        matching: find.byKey(const ValueKey<String>('score.badge.qa.001')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: oralRow,
        matching: find.byKey(const ValueKey<String>('audience.tag.qa.001')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: oralRow,
        matching: find.byIcon(Icons.chevron_right_rounded),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_page(
      home: ContentDetailPage.expression(
        item: bundle.expressions.groups.first.items.first,
      ),
      bundle: bundle,
      settings: settings,
      learning: learning,
    ));
    await _pumpTransition(tester);
    final Finder relatedLevel =
        find.byKey(const ValueKey<String>('level.tag.exp.greet.02'));
    expect(relatedLevel, findsOneWidget);
    expect(find.descendant(of: relatedLevel, matching: find.text('A2')),
        findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('score.badge.exp.greet.02')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('表达库可按中文、无声调拼音、英文、马来文与分类查找，并可清除', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final SettingsController settings = _settings();
    final LearningController learning = LearningController();
    addTearDown(settings.dispose);
    addTearDown(learning.dispose);
    await tester.pumpWidget(_page(
      home: const BoardPage(board: BoardId.expressions),
      bundle: _catalogBundle(),
      settings: settings,
      learning: learning,
    ));
    await tester.pump();

    final Finder field =
        find.byKey(const ValueKey<String>('expression.searchField'));
    expect(field, findsOneWidget);
    expect(find.text('你好'), findsOneWidget);
    expect(find.text('欢迎光临'), findsOneWidget);
    expect(find.text('请问去双子塔怎么走？'), findsOneWidget);

    await tester.enterText(field, 'huanying');
    await tester.pump();
    expect(find.text('欢迎光临'), findsOneWidget);
    expect(find.text('你好'), findsNothing);
    expect(find.text('请问去双子塔怎么走？'), findsNothing);
    expect(find.text('1 组 · 1 句'), findsOneWidget);

    await tester.enterText(field, 'PETRONAS');
    await tester.pump();
    expect(find.text('请问去双子塔怎么走？'), findsOneWidget);
    expect(find.text('欢迎光临'), findsNothing);
    expect(find.text('1 组 · 1 句'), findsOneWidget);

    await tester.enterText(field, 'selamat');
    await tester.pump();
    expect(find.text('欢迎光临'), findsOneWidget);
    expect(find.text('问路与方向'), findsNothing);

    await tester.enterText(field, '方向');
    await tester.pump();
    expect(find.text('问路与方向'), findsOneWidget);
    expect(find.text('请问去双子塔怎么走？'), findsOneWidget);
    expect(find.text('问候与接待'), findsNothing);

    await tester.enterText(field, 'zzzz');
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('expression.searchEmpty')),
      findsOneWidget,
    );
    expect(find.text('没有找到匹配的表达'), findsOneWidget);
    expect(find.text('问候与接待'), findsNothing);
    expect(find.text('问路与方向'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('expression.searchClear')),
    );
    await tester.pump();
    expect(find.text('你好'), findsOneWidget);
    expect(find.text('欢迎光临'), findsOneWidget);
    expect(find.text('请问去双子塔怎么走？'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('expression.searchEmpty')),
      findsNothing,
    );
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('进度页待巩固聚合错题、生词与低分开口，并只列低于 80 分的可回练项', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final SettingsController settings = _settings();
    final LearningController learning = LearningController();
    final AcademyController academy = AcademyController();
    addTearDown(settings.dispose);
    addTearDown(learning.dispose);
    addTearDown(academy.dispose);
    final DateTime now = DateTime.now();
    academy.recordMistake(
      ReviewItem(
        id: 'review.test.1',
        category: ReviewCategory.pronunciation,
        format: ReviewFormat.listeningMeaning,
        prompt: '哪一句是「请跟我走」？',
        options: const <String>['请跟我走。', '请慢走。'],
        correctIndex: 0,
        explanation: '要请别人跟着自己走时这样说。',
        dueAt: now,
        createdAt: now,
        answer: '请跟我走。',
      ),
      at: now.subtract(const Duration(days: 3)),
    );
    learning.saveVocab('vocab.shuangfengta');
    _scoreRecord(learning, 'exp.greet.01', 86);
    learning.recordFollowScore('exp.greet.02', 62);
    learning.recordFollowScore('exp.directions.01', 79);
    learning.recordFollowScore('qa.001', 80);
    learning.recordFollowScore('qa.002', 58);

    await tester.pumpWidget(_page(
      home: const ProgressPage(),
      bundle: _catalogBundle(),
      settings: settings,
      learning: learning,
      academy: academy,
    ));
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('review.hub')), findsOneWidget);
    final Finder mistakes =
        find.byKey(const ValueKey<String>('review.hub.mistakes'));
    final Finder vocab = find.byKey(const ValueKey<String>('review.hub.vocab'));
    final Finder speaking =
        find.byKey(const ValueKey<String>('review.hub.speaking'));
    expect(mistakes, findsOneWidget);
    expect(vocab, findsOneWidget);
    expect(speaking, findsOneWidget);
    expect(find.textContaining('1 道到期，趁记忆还热接住它'), findsOneWidget);
    expect(find.textContaining('1 个生词到期，按计划复习一遍'), findsOneWidget);
    expect(find.textContaining('3 条低于 80 分，挑一条再开口'), findsOneWidget);

    await tester.ensureVisible(speaking);
    await tester.pump();
    await tester.tap(speaking);
    await _pumpTransition(tester);
    expect(
      find.byKey(const ValueKey<String>('review.speaking.page')),
      findsOneWidget,
    );
    expect(find.text('3 条低于 80 分'), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey<String>('review.speaking.item.exp.greet.02'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey<String>('review.speaking.item.exp.directions.01'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('review.speaking.item.qa.002')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('review.speaking.item.exp.greet.01')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('review.speaking.item.qa.001')),
      findsNothing,
      reason: '80 分达到回练阈值，不应进入低分列表',
    );
    expect(
      find.byKey(const ValueKey<String>('review.speaking.item.qa.003')),
      findsNothing,
      reason: '没有出分记录的任务不显示 0 分或假分数',
    );
    expect(
      find.descendant(
        of: find.byKey(
          const ValueKey<String>('review.speaking.score.exp.greet.02'),
        ),
        matching: find.text('62'),
      ),
      findsOneWidget,
    );
    expect(find.text('你好'), findsNothing);

    // 回练到 80 分及以上后，离开列表并刷新数量。
    learning.recordFollowScore('exp.greet.02', 85);
    await tester.pump();
    expect(
      find.byKey(
        const ValueKey<String>('review.speaking.item.exp.greet.02'),
      ),
      findsNothing,
    );
    expect(find.text('2 条低于 80 分'), findsOneWidget);

    final Finder lowExpression = find.byKey(
      const ValueKey<String>('review.speaking.item.exp.directions.01'),
    );
    await tester.ensureVisible(lowExpression);
    await tester.pump();
    await tester.tap(lowExpression);
    await _pumpTransition(tester);
    expect(find.byType(ContentDetailPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('待巩固为空时给出明确说明，不显示不可点的空分类', (
    WidgetTester tester,
  ) async {
    final SettingsController settings = _settings();
    final LearningController learning = LearningController();
    addTearDown(settings.dispose);
    addTearDown(learning.dispose);
    await tester.pumpWidget(_page(
      home: const ProgressPage(),
      bundle: _catalogBundle(),
      settings: settings,
      learning: learning,
    ));
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('review.hub')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('review.hub.empty')),
      findsOneWidget,
    );
    expect(
      find.text('今天没有待巩固的内容，完成练习后这里会自动汇总。'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('review.hub.mistakes')),
      findsNothing,
    );
    expect(
        find.byKey(const ValueKey<String>('review.hub.vocab')), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('review.hub.speaking')),
      findsNothing,
    );
  });
}
