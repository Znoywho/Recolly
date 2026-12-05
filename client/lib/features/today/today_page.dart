import 'package:client/features/sounds/app_sounds.dart';
import 'package:flutter/material.dart';

import '../../core/di/repository_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/widgets.dart';
import 'biorhythm_page.dart';
import 'today_data.dart';
import 'today_format.dart';
import 'widgets/alertness_score_card.dart';
import 'widgets/confetti_burst.dart';
import 'widgets/load_error_card.dart';
import 'widgets/motivation_dialog.dart';
import 'widgets/quote_card.dart';
import 'widgets/sleep_debt_card.dart';
import 'widgets/today_header.dart';
import 'widgets/today_skeleton.dart';
import 'widgets/today_timeline.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({super.key, this.onProfilePressed, this.reloadSignal = 0});

  final VoidCallback? onProfilePressed;

  /// Changes whenever the user comes back to this tab, so a sleep log or todo
  /// saved on another tab shows up without a manual pull-to-refresh.
  final int reloadSignal;

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  Future<TodayData>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data == null) MotivationDialog.precacheTrophy(context);
    _data ??= _load();
  }

  @override
  void didUpdateWidget(TodayPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadSignal != oldWidget.reloadSignal) _refresh();
  }

  Future<TodayData> _load() => TodayData.load(RepositoryScope.of(context));

  Future<void> _refresh() {
    final next = _load();
    // Block body: an arrow would return the Future and trip setState's assert,
    // which in debug builds skipped the rebuild entirely.
    setState(() {
      _data = next;
    });
    return next.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<TodayData>(
        future: _data,
        builder: (context, snapshot) {
          final Widget content;
          final loading = snapshot.connectionState != ConnectionState.done;
          // While refreshing, FutureBuilder keeps the previous data: show it
          // instead of the skeleton, so a refresh does not blank the page.
          if (loading && !snapshot.hasData) {
            content = const TodaySkeleton();
          } else if (!loading && snapshot.hasError) {
            content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TodayHeader(
                  greeting: TodayFormat.greeting(DateTime.now()),
                  name: 'bạn',
                  onProfilePressed: widget.onProfilePressed,
                ),
                const SizedBox(height: AppSpacing.lg),
                LoadErrorCard(error: snapshot.error!, onRetry: _refresh),
              ],
            );
          } else {
            content = _TodayContent(
              data: snapshot.requireData,
              onProfilePressed: widget.onProfilePressed,
            );
          }
          return RefreshIndicator(
            color: AppColors.ink,
            backgroundColor: AppColors.white,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              children: [content],
            ),
          );
        },
      ),
    );
  }
}

class _TodayContent extends StatelessWidget {
  const _TodayContent({required this.data, this.onProfilePressed});

  final TodayData data;
  final VoidCallback? onProfilePressed;

  @override
  Widget build(BuildContext context) {
    final overview = data.overview;
    final displayName = data.user?.displayName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TodayHeader(
          greeting: TodayFormat.greeting(overview.now.time),
          name: displayName == null || displayName.isEmpty
              ? 'bạn'
              : displayName,
          onProfilePressed: onProfilePressed,
        ),
        const SizedBox(height: AppSpacing.md),
        // How you are → what Recolly says about it → what today holds.
        // Alertness and sleep side by side, same height and same order.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AlertnessScoreCard(
                  snapshot: alertnessSnapshotOf(
                    overview,
                    points: data.biorhythm?.points ?? const [],
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BiorhythmPage(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SleepDebtCard(
                  totalDebtMinutes: overview.sleepDebt7dMinutes,
                  nights: data.sleepDebt?.daily ?? const [],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        QuoteCard(
          text: data.quote?.text ?? QuoteCard.fallbackText,
          animal: switch (data.chronotype) {
            final chronotype? => MascotAnimal.of(chronotype),
            null => MascotAnimal.bear,
          },
          nudge: TodayFormat.motivationNudge(
            level: switch (overview.now.alertnessScore) {
              final score? => TodayFormat.alertnessLevel(score),
              null => null,
            },
            asleep: overview.now.asleep,
            debtMinutes: overview.sleepDebt7dMinutes,
            now: overview.now.time,
          ),
          onTap: () {
            AppSounds.playHooray();
            MotivationDialog.show(context);
            // After the dialog, so the confetti falls on top of it.
            ConfettiBurst.show(context);
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Lịch hôm nay', style: AppTypography.subtitle),
        const SizedBox(height: AppSpacing.md),
        TodayTimeline(entries: TimelineEntry.forDay(overview)),
      ],
    );
  }
}
