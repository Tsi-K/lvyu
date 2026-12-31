import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/section_header.dart';
import '../follow_read/follow_score_badge.dart';

/// 低于该分数的开口练习进入待巩固；再练到该分数即自动移出。
const int kReviewLowScoreThreshold = 80;

/// 进度页里的待巩固入口：错题、生词与低分开口从一个地方接着练。
class ReviewHubCard extends StatelessWidget {
  const ReviewHubCard({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int mistakes = context.academy.dueReviewCount();
    final int vocab = context.learning.dueVocabCount;
    final int speaking = lowScorePracticeItems(context).length;
    final bool empty = mistakes == 0 && vocab == 0 && speaking == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(title: context.t('review.hub.title')),
        if (empty)
          AppCard(
            key: const ValueKey<String>('review.hub'),
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 20,
                  color: p.success,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    context.t('review.hub.empty'),
                    key: const ValueKey<String>('review.hub.empty'),
                    style: context.tt.bodyMedium?.copyWith(
                      color: p.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          AppCard(
            key: const ValueKey<String>('review.hub'),
            padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
            child: Column(
              children: <Widget>[
                if (mistakes > 0)
                  _ReviewHubRow(
                    key: const ValueKey<String>('review.hub.mistakes'),
                    icon: Icons.history_edu_rounded,
                    title: context.t('review.hub.mistakes'),
                    subtitle:
                        context.tn('review.hub.mistakesSub', <String, String>{
                      'count': '$mistakes',
                    }),
                    onTap: () => Routes.openReview(context),
                  ),
                if (vocab > 0)
                  _ReviewHubRow(
                    key: const ValueKey<String>('review.hub.vocab'),
                    icon: Icons.menu_book_rounded,
                    title: context.t('review.hub.vocab'),
                    subtitle:
                        context.tn('review.hub.vocabSub', <String, String>{
                      'count': '$vocab',
                    }),
                    showDivider: mistakes > 0,
                    onTap: () => Routes.openVocabReview(context),
                  ),
                if (speaking > 0)
                  _ReviewHubRow(
                    key: const ValueKey<String>('review.hub.speaking'),
                    icon: Icons.mic_rounded,
                    title: context.t('review.hub.speaking'),
                    subtitle:
                        context.tn('review.hub.speakingSub', <String, String>{
                      'count': '$speaking',
                    }),
                    showDivider: mistakes > 0 || vocab > 0,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const LowScorePracticePage(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ReviewHubRow extends StatelessWidget {
  const _ReviewHubRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return AppListTile(
      title: title,
      subtitle: subtitle,
      leading: AppTileGlyph(icon: icon, size: 36),
      showDivider: showDivider,
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: context.palette.inkMuted,
      ),
      onTap: onTap,
    );
  }
}

/// 开口复练清单：只列本机已经出分、且低于 80 分的条目。
class LowScorePracticePage extends StatelessWidget {
  const LowScorePracticePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<LowScorePracticeItem> items = lowScorePracticeItems(context);
    return Scaffold(
      key: const ValueKey<String>('review.speaking.page'),
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('review.speaking.title'),
              subtitle: context.tn('review.speaking.subtitle', <String, String>{
                'count': '${items.length}',
              }),
              back: true,
              border: false,
            ),
            Expanded(
              child: AppScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppSpace.x3l,
                ),
                children: <Widget>[
                  Text(
                    context.t('review.speaking.note'),
                    style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
                  ),
                  const SizedBox(height: AppSpace.md),
                  if (items.isEmpty)
                    AppCard(
                      key: const ValueKey<String>('review.speaking.empty'),
                      padding: const EdgeInsets.all(AppSpace.lg),
                      child: Text(
                        context.t('review.speaking.empty'),
                        style: context.tt.bodyMedium?.copyWith(
                          color: p.inkMuted,
                        ),
                      ),
                    )
                  else
                    AppCard(
                      padding:
                          const EdgeInsets.symmetric(vertical: AppSpace.xs),
                      child: Column(
                        children: <Widget>[
                          for (int i = 0; i < items.length; i++)
                            _LowScoreRow(
                              item: items[i],
                              showDivider: i < items.length - 1,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LowScoreRow extends StatelessWidget {
  const _LowScoreRow({required this.item, required this.showDivider});

  final LowScorePracticeItem item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final String kind = context.t(
      item.isOral
          ? 'review.speaking.kind.oral'
          : 'review.speaking.kind.expression',
    );
    final List<String> subtitleParts = <String>[
      kind,
      if (item.subtitle.isNotEmpty) item.subtitle,
      if (item.level.isNotEmpty) item.level,
    ];
    return AppListTile(
      key: ValueKey<String>('review.speaking.item.${item.id}'),
      title: item.title,
      subtitle: subtitleParts.join(' · '),
      showDivider: showDivider,
      leading: AppTileGlyph(icon: item.icon, size: 36),
      trailing: SizedBox(
        key: ValueKey<String>('review.speaking.score.${item.id}'),
        child: FollowScoreBadge(score: item.score),
      ),
      onTap: () {
        final ContentItem? expression = item.expression;
        if (expression != null) {
          Routes.openExpression(context, expression);
          return;
        }
        final OralTask? oralTask = item.oralTask;
        if (oralTask != null) {
          Routes.openOralTask(context, oralTask);
        }
      },
    );
  }
}

/// 只读当前本机记录汇总低分开口，不创建新记录，也不修改历史最高分。
List<LowScorePracticeItem> lowScorePracticeItems(BuildContext context) {
  final AppScope scope = AppScope.of(context);
  final LearningController learning = scope.learning;
  final ContentBundle bundle = ContentScope.of(context).bundle;
  final List<LowScorePracticeItem> result = <LowScorePracticeItem>[];
  final Set<String> seen = <String>{};

  for (final ExpressionGroup group in bundle.expressions.groups) {
    for (final ContentItem item in group.items) {
      final int? score = learning.recordingScoreFor(item.id);
      if (score == null ||
          score >= kReviewLowScoreThreshold ||
          !seen.add(item.id)) {
        continue;
      }
      result.add(
        LowScorePracticeItem(
          id: item.id,
          title: item.text.zh,
          subtitle: item.text.pinyin,
          level: item.level,
          score: score,
          icon: Icons.record_voice_over_rounded,
          expression: item,
        ),
      );
    }
  }
  for (final String type in const <String>[
    'randomQa',
    'guidePractice',
    'itinerary',
  ]) {
    for (final OralTask task in bundle.oral.byType(type)) {
      final int? score = learning.recordingScoreFor(task.id);
      if (score == null ||
          score >= kReviewLowScoreThreshold ||
          !seen.add(task.id)) {
        continue;
      }
      result.add(
        LowScorePracticeItem(
          id: task.id,
          title: task.prompt.zh,
          subtitle: task.prompt.pinyin,
          level: task.level,
          score: score,
          icon: Icons.mic_rounded,
          oralTask: task,
        ),
      );
    }
  }
  result.sort((LowScorePracticeItem a, LowScorePracticeItem b) {
    final int byScore = a.score.compareTo(b.score);
    return byScore != 0 ? byScore : a.id.compareTo(b.id);
  });
  return result;
}

/// 一条可回练的低分开口；表达与口语任务共用展示模型，导航目标各自保留。
class LowScorePracticeItem {
  const LowScorePracticeItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.level,
    required this.score,
    required this.icon,
    this.expression,
    this.oralTask,
  });

  final String id;
  final String title;
  final String subtitle;
  final String level;
  final int score;
  final IconData icon;
  final ContentItem? expression;
  final OralTask? oralTask;

  bool get isOral => oralTask != null;
}
