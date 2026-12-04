import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/widgets.dart';

/// The daily quote as a pep talk from the user's chronotype mascot:
/// who speaks → the quote, large → a line tied to today's state → a button
/// that plays the hooray, popup and confetti.
class QuoteCard extends StatelessWidget {
  const QuoteCard({
    super.key,
    required this.text,
    this.onTap,
    this.animal = MascotAnimal.bear,
    this.nudge,
  });

  static const String fallbackText = 'Ngủ đủ cũng là một phần của việc học.';

  final String text;
  final VoidCallback? onTap;

  /// Who "sends" the message: the chronotype mascot (bear without a profile).
  final MascotAnimal animal;

  /// Why this matters right now, e.g. "Năng lượng đang thấp: nghỉ 15 phút…".
  final String? nudge;

  @override
  Widget build(BuildContext context) {
    final nudge = this.nudge;
    final onTap = this.onTap;
    final card = BrutalCard(
      color: AppColors.slate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimalMascot(animal: animal, size: 52),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '${animal.displayName} nhắn bạn',
                  style: AppTypography.label.copyWith(color: AppColors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '“$text”',
            style: AppTypography.title.copyWith(
              fontSize: 21,
              height: 1.3,
              color: AppColors.white,
            ),
          ),
          if (nudge != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              nudge,
              style: AppTypography.body.copyWith(
                color: AppColors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerRight,
              child: BrutalButton(
                label: 'Nhận năng lượng',
                icon: Icons.auto_awesome_rounded,
                leadingIcon: true,
                color: AppColors.yellow,
                expanded: false,
                onPressed: onTap,
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      hint: 'Xem tiến độ tuần này',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: card,
      ),
    );
  }
}
