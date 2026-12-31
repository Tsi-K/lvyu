import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/level_guide.dart';

import '../../content/content_models.dart';
import '../../content/place_names.dart';
import '../../content/content_purpose.dart';
import '../../content/guide_photo.dart';
import '../../content/content_schema.dart';
import '../../content/content_scope.dart';
import '../../audio/scoring/oral_scorer.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/content_audience_tag.dart';
import '../../design/widgets/purpose_note.dart';
import '../../design/widgets/app_hover_scale.dart';
import '../courses/scenario_browser_page.dart';
import '../follow_read/follow_score_badge.dart';
import 'course_module_chrome.dart';

/// 板块页：一个板块 = 一组同类练习。
///
/// 页首是这一站的「封面」：编号、口号、一段导语与完成进度；
/// 下面把内容按主题分组列出来，页尾指到下一站，形成
/// 「先声夺人 → 循声入胜 → 对答如流 → 声入人心」的学习路径。
class BoardPage extends StatelessWidget {
  const BoardPage({super.key, required this.board});

  final BoardId board;

  @override
  Widget build(BuildContext context) {
    // 情景对话有唯一的独立浏览器页；即使旧代码直接构造 BoardPage(dialogue)，
    // 也落到同一个页面，绝不重新渲染旧的按等级列表。
    if (board == BoardId.dialogue) {
      return const ScenarioBrowserPage();
    }
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final LearningController learning = context.learning;
    final CourseModuleProgress progress = courseModuleProgress(context, board);
    return Scaffold(
      backgroundColor: context.palette.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            // 页首封面自带标题，这里只留返回键。
            const AppTopBar(back: true, border: false),
            Expanded(
              child: AppScrollView(
                children: <Widget>[
                  CourseModuleHero(
                    board: board,
                    countLine: courseModuleCountLine(context, bundle, board),
                    done: progress.done,
                    total: progress.total,
                  ),
                  const SizedBox(height: AppSpace.md),
                  PurposeNote(courseModulePurpose(context, board)),
                  const SizedBox(height: AppSpace.xl),
                  ..._sections(context, bundle, learning),
                  const SizedBox(height: AppSpace.xl),
                  CourseNextStepCard(board: board),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(
    BuildContext context,
    ContentBundle bundle,
    LearningController learning,
  ) {
    switch (board) {
      case BoardId.expressions:
        return <Widget>[_expressions(context, bundle.expressions, learning)];
      case BoardId.guide:
        return <Widget>[_guide(context, bundle.guide)];
      case BoardId.dialogue:
        return const <Widget>[];
      case BoardId.oral:
        return _oral(context, bundle.oral);
    }
  }

  // --- 先声夺人 -------------------------------------------------------------

  Widget _expressions(
    BuildContext context,
    ExpressionModule module,
    LearningController learning,
  ) {
    final String currentRole =
        context.account.account?.roleId.trim().isNotEmpty == true
            ? context.account.account!.roleId.trim()
            : context.settings.onboardingRoleId;
    final List<ExpressionGroup> ordered = module.groups.toList(growable: false)
      ..sort((ExpressionGroup a, ExpressionGroup b) {
        final int ra = contentAudienceRank(a.audience, a.roleId, currentRole);
        final int rb = contentAudienceRank(b.audience, b.roleId, currentRole);
        return ra != rb ? ra - rb : a.order - b.order;
      });
    final List<ExpressionGroup> groups = ordered;
    return _ExpressionBrowser(
      groups: groups,
      numbers: <String, int>{
        for (int i = 0; i < groups.length; i++) groups[i].id: i + 1,
      },
      completed: <String, int>{
        for (final ExpressionGroup group in groups)
          group.id: group.items
              .where((ContentItem it) => learning.isItemDone(it.id))
              .length,
      },
    );
  }

  // --- 循声入胜 -------------------------------------------------------------

  Widget _guide(BuildContext context, GuideModule module) {
    final List<GuideScript> scripts = module.scripts.toList(growable: false)
      ..sort((GuideScript a, GuideScript b) => a.order - b.order);
    const List<String> kindOrder = <String>[
      'attraction',
      'specialty',
      'food',
      'craft',
      'service',
    ];
    final List<String> kinds = <String>[
      ...kindOrder
          .where((String k) => scripts.any((GuideScript s) => s.kind == k)),
      ...scripts
          .map((GuideScript s) => s.kind)
          .where((String k) => !kindOrder.contains(k))
          .toSet(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int k = 0; k < kinds.length; k++) ...<Widget>[
          if (k > 0) const SizedBox(height: AppSpace.lg),
          _GroupHeader(
            title: _guideKindLabel(context, kinds[k]),
            trailing:
                '${scripts.where((GuideScript s) => s.kind == kinds[k]).length} '
                '${context.t('board.unit.scripts')}',
          ),
          const SizedBox(height: AppSpace.sm),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
            child: Column(
              children: <Widget>[
                for (final (int i, GuideScript script) in scripts
                    .where((GuideScript s) => s.kind == kinds[k])
                    .indexed)
                  _GuideRow(
                    script: script,
                    showDivider: i <
                        scripts
                                .where((GuideScript s) => s.kind == kinds[k])
                                .length -
                            1,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // --- 声入人心 -------------------------------------------------------------

  List<Widget> _oral(BuildContext context, OralModule module) {
    final List<OralTask> random = module.byType('randomQa');
    final List<OralTask> guide = module.byType('guidePractice');
    final List<OralTask> itinerary = module.byType('itinerary');

    return <Widget>[
      _GroupHeader(
        title: context.t('oral.random'),
        trailing: '${random.length} ${context.t('board.unit.tasks')}',
      ),
      const SizedBox(height: AppSpace.sm),
      _OralCard(tasks: random),
      const SizedBox(height: AppSpace.lg),
      _GroupHeader(
        title: context.t('oral.guide'),
        trailing: '${guide.length} ${context.t('board.unit.tasks')}',
      ),
      const SizedBox(height: AppSpace.sm),
      _OralCard(tasks: guide),
      const SizedBox(height: AppSpace.lg),
      _GroupHeader(
        title: context.t('oral.itinerary'),
        trailing: '${itinerary.length} ${context.t('board.unit.tasks')}',
      ),
      const SizedBox(height: AppSpace.sm),
      _OralCard(tasks: itinerary),
    ];
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.tt.titleSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Container(height: 1, color: p.lineSoft),
        ),
        const SizedBox(width: AppSpace.sm),
        Text(
          trailing,
          style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 表达组
// ---------------------------------------------------------------------------

/// 表达库的本地搜索面板：不带网络请求，也不改动内容文件中的排序。
class _ExpressionBrowser extends StatefulWidget {
  const _ExpressionBrowser({
    required this.groups,
    required this.numbers,
    required this.completed,
  });

  final List<ExpressionGroup> groups;
  final Map<String, int> numbers;
  final Map<String, int> completed;

  @override
  State<_ExpressionBrowser> createState() => _ExpressionBrowserState();
}

class _ExpressionBrowserState extends State<_ExpressionBrowser> {
  final TextEditingController _queryController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _clear() {
    _queryController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String query = _query.trim();
    final List<_ExpressionMatch> matches = <_ExpressionMatch>[];
    for (final ExpressionGroup group in widget.groups) {
      final List<ContentItem> items = group.items.toList(growable: false)
        ..sort((ContentItem a, ContentItem b) => a.order - b.order);
      final bool groupMatches = _matchesExpressionQuery(
        query,
        <String>[
          localizedContentText(group.title, context.language),
          group.title.zh,
          group.title.en,
          group.title.ms,
          group.id,
        ],
      );
      final List<ContentItem> filtered = query.isEmpty || groupMatches
          ? items
          : items
              .where(
                (ContentItem item) => _matchesExpressionQuery(
                  query,
                  _expressionSearchFields(item),
                ),
              )
              .toList(growable: false);
      if (filtered.isNotEmpty) {
        matches.add(_ExpressionMatch(group: group, items: filtered));
      }
    }
    final int itemCount = matches.fold<int>(
      0,
      (int total, _ExpressionMatch match) => total + match.items.length,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('expression.searchField'),
          controller: _queryController,
          onChanged: (String value) => setState(() => _query = value),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: context.t('expression.searchHint'),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 20,
              color: p.inkMuted,
            ),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    key: const ValueKey<String>('expression.searchClear'),
                    tooltip: context.t('expression.searchClear'),
                    onPressed: _clear,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: p.inkMuted,
                    ),
                  ),
            filled: true,
            fillColor: p.surfaceMuted,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(color: fade(p.primary, 0.45)),
            ),
          ),
        ),
        if (query.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpace.sm,
              left: AppSpace.xs,
            ),
            child: Text(
              context.tn('expression.searchCount', <String, String>{
                'groups': '${matches.length}',
                'items': '$itemCount',
              }),
              key: const ValueKey<String>('expression.searchCount'),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ),
        const SizedBox(height: AppSpace.md),
        if (matches.isEmpty)
          AppCard(
            key: const ValueKey<String>('expression.searchEmpty'),
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.search_off_rounded,
                  size: 22,
                  color: p.inkMuted,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.t('expression.searchEmptyTitle'),
                        style: context.tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        context.t('expression.searchEmptyBody'),
                        style: context.tt.bodySmall?.copyWith(
                          color: p.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          for (int i = 0; i < matches.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSpace.md),
            _ExpressionGroupCard(
              index: widget.numbers[matches[i].group.id] ?? i + 1,
              group: matches[i].group,
              visibleItems: matches[i].items,
              done: widget.completed[matches[i].group.id] ?? 0,
            ),
          ],
      ],
    );
  }
}

class _ExpressionMatch {
  const _ExpressionMatch({required this.group, required this.items});

  final ExpressionGroup group;
  final List<ContentItem> items;
}

List<String> _expressionSearchFields(ContentItem item) => <String>[
      item.id,
      item.level,
      item.text.zh,
      item.text.pinyin,
      item.text.en,
      item.text.ms,
    ];

/// 折叠音调、大小写与空白后做子串匹配，输入无声调拼音也能搜到。
bool _matchesExpressionQuery(String query, List<String> fields) {
  final String needle = _foldSearchText(query);
  if (needle.isEmpty) {
    return true;
  }
  return fields.any((String field) => _foldSearchText(field).contains(needle));
}

const Map<String, String> _toneFolds = <String, String>{
  'ā': 'a',
  'á': 'a',
  'ǎ': 'a',
  'à': 'a',
  'ē': 'e',
  'é': 'e',
  'ě': 'e',
  'è': 'e',
  'ī': 'i',
  'í': 'i',
  'ǐ': 'i',
  'ì': 'i',
  'ō': 'o',
  'ó': 'o',
  'ǒ': 'o',
  'ò': 'o',
  'ū': 'u',
  'ú': 'u',
  'ǔ': 'u',
  'ù': 'u',
  'ǖ': 'v',
  'ǘ': 'v',
  'ǚ': 'v',
  'ǜ': 'v',
  'ü': 'v',
};

String _foldSearchText(String value) {
  final StringBuffer out = StringBuffer();
  for (final int rune in value.toLowerCase().runes) {
    if (rune == 0x20 || rune == 0x09 || rune == 0x0a || rune == 0x0d) {
      continue;
    }
    final String char = String.fromCharCode(rune);
    out.write(_toneFolds[char] ?? char);
  }
  return out.toString();
}

class _ExpressionGroupCard extends StatelessWidget {
  const _ExpressionGroupCard({
    required this.index,
    required this.group,
    required this.done,
    this.visibleItems,
  });

  final int index;
  final ExpressionGroup group;
  final int done;
  final List<ContentItem>? visibleItems;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<ContentItem> items = (visibleItems ?? group.items)
        .toList(growable: false)
      ..sort((ContentItem a, ContentItem b) => a.order - b.order);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '$index'.padLeft(2, '0'),
                style: context.tt.labelSmall?.copyWith(
                  color: p.inkMuted,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  localizedContentText(group.title, context.language),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              ContentAudienceTag(
                audience: group.audience,
                roleId: group.roleId,
              ),
              const SizedBox(width: AppSpace.xs),
              AppTag(
                label: levelRangeLabel(
                  context,
                  items.map((ContentItem it) => it.level),
                ),
                dense: true,
              ),
              const SizedBox(width: AppSpace.xs),
              Text(
                done > 0
                    ? '$done/${items.length}'
                    : '${items.length} ${context.t('board.unit.items')}',
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          for (int i = 0; i < items.length; i++)
            _ExpressionRow(
              item: items[i],
              showDivider: i < items.length - 1,
            ),
        ],
      ),
    );
  }
}

class _ExpressionRow extends StatelessWidget {
  const _ExpressionRow({required this.item, required this.showDivider});

  final ContentItem item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int? score = context.learning.recordingScoreFor(item.id);
    return AppHoverScale(
      hoverScale: 1.008,
      pressedScale: 0.994,
      child: InkWell(
        onTap: () => Routes.openExpression(context, item),
        borderRadius: BorderRadius.circular(AppRadius.md),
        focusColor: Colors.transparent,
        hoverColor: fade(p.primary, 0.035),
        splashColor: fade(p.primary, 0.08),
        highlightColor: fade(p.primary, 0.05),
        child: Container(
          decoration: BoxDecoration(
            border: showDivider
                ? Border(
                    bottom:
                        BorderSide(color: p.lineSoft, width: AppStroke.hair),
                  )
                : null,
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(item.text.zh, style: context.tt.titleMedium),
                    if (item.text.pinyin.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        item.text.pinyin,
                        style: context.tt.bodySmall?.copyWith(
                          color: p.inkMuted,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              AppTag(
                key: ValueKey<String>('level.tag.${item.id}'),
                label: item.level,
                dense: true,
              ),
              if (score != null) ...<Widget>[
                const SizedBox(width: AppSpace.xs),
                FollowScoreBadge(
                  key: ValueKey<String>('score.badge.${item.id}'),
                  score: score,
                ),
              ],
              const SizedBox(width: AppSpace.xxs),
              Icon(Icons.chevron_right_rounded, size: 18, color: p.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 讲解与对话行
// ---------------------------------------------------------------------------

class _GuideRow extends StatelessWidget {
  const _GuideRow({required this.script, required this.showDivider});

  final GuideScript script;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final List<String> parts = <String>[
      if (localizedPlaceName(script.city, context.language).isNotEmpty)
        localizedPlaceName(script.city, context.language),
      '${script.sentences.length} ${context.t('board.unit.items')}',
      if (script.level.isNotEmpty) script.level,
    ];
    return AppListTile(
      title: localizedContentText(script.title, context.language),
      subtitle: parts.join(' · '),
      showDivider: showDivider,
      leading: GuideThumb(id: script.id, size: 48),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ContentAudienceTag(
            audience: script.audience,
            roleId: script.roleId,
          ),
          const SizedBox(width: AppSpace.xs),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: context.palette.inkMuted,
          ),
        ],
      ),
      onTap: () => Routes.openGuide(context, script),
    );
  }
}

String _guideKindLabel(BuildContext context, String kind) {
  switch (kind) {
    case 'attraction':
    case 'specialty':
    case 'food':
    case 'craft':
    case 'service':
      return context.t('guide.kind.$kind');
    default:
      return kind;
  }
}

// ---------------------------------------------------------------------------
// 口语任务
// ---------------------------------------------------------------------------

class _OralCard extends StatelessWidget {
  const _OralCard({required this.tasks});

  final List<OralTask> tasks;

  @override
  Widget build(BuildContext context) {
    final String currentRole = currentContentRole(context);
    final List<OralTask> sorted = tasks.toList(growable: false)
      ..sort((OralTask a, OralTask b) {
        final int ra = contentAudienceRank(a.audience, a.roleId, currentRole);
        final int rb = contentAudienceRank(b.audience, b.roleId, currentRole);
        return ra != rb ? ra - rb : a.order - b.order;
      });
    if (sorted.isEmpty) {
      return const SizedBox.shrink();
    }
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < sorted.length; i++)
            AppListTile(
              key: ValueKey<String>('oral.row.${sorted[i].id}'),
              title: sorted[i].prompt.zh,
              subtitle: _subtitle(context, sorted[i]),
              showDivider: i < sorted.length - 1,
              leading: Text(
                '${sorted[i].order}'.padLeft(2, '0'),
                style: context.tt.labelSmall?.copyWith(
                  color: context.palette.inkMuted,
                  letterSpacing: 1.2,
                ),
              ),
              trailing: Builder(
                builder: (BuildContext context) {
                  final int? score =
                      context.learning.recordingScoreFor(sorted[i].id);
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      ContentAudienceTag(
                        key: ValueKey<String>(
                          'audience.tag.${sorted[i].id}',
                        ),
                        audience: sorted[i].audience,
                        roleId: sorted[i].roleId,
                      ),
                      if (score != null) ...<Widget>[
                        const SizedBox(width: AppSpace.xs),
                        FollowScoreBadge(
                          key: ValueKey<String>(
                            'score.badge.${sorted[i].id}',
                          ),
                          score: score,
                        ),
                      ],
                      const SizedBox(width: AppSpace.xs),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: context.palette.inkMuted,
                      ),
                    ],
                  );
                },
              ),
              onTap: () => Routes.openOralTask(context, sorted[i]),
            ),
        ],
      ),
    );
  }

  String _subtitle(BuildContext context, OralTask task) {
    final List<String> parts = <String>[
      '${OralScorer.expectedSeconds(task)} ${context.t('oral.second')}',
    ];
    if (task.level.isNotEmpty) {
      parts.add(task.level);
    }
    if (!task.constraints.isEmpty) {
      parts.add(
        '${task.constraints.days} ${context.localized('天', 'days', 'hari')} · '
        '${task.constraints.pax} ${context.localized('人', 'people', 'orang')}',
      );
    }
    return parts.join(' · ');
  }
}

/// 板块底部的说明卡：图标 + 标题 + 一段话，用来交代这一块怎么用。
