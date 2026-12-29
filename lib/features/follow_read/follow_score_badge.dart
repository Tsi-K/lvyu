import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/tokens.dart';

/// 目录／列表里的录音评分外显：麦克风图标 + 数字，点进去前即可看到。
///
/// 只是展示既有记录，不产生分数、不修改数据；没有记录时调用方不渲染它。
class FollowScoreBadge extends StatelessWidget {
  const FollowScoreBadge({super.key, required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      label: context.localized(
        '录音评分 $score 分',
        'Recording score $score out of 100',
        'Skor rakaman $score daripada 100',
      ),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: p.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: fade(p.primary, 0.24), width: AppStroke.hair),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.mic_rounded, size: 13, color: p.primary),
            const SizedBox(width: 3),
            Text(
              '$score',
              style: context.tt.labelSmall?.copyWith(
                color: p.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                height: 1.1,
                fontFeatures: const <FontFeature>[
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
