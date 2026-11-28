import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design/app_components.dart';
import '../design/app_design.dart';
import '../models/meal_entry.dart';
import '../models/user_profile.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import 'meal_detail_screen.dart';

/// Analytics page — quiet typography, thin rules and a single chart, all fed
/// from the locally stored meals and sleep.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  static const double _chartHeight = 150;
  static const List<String> _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final UserProfile profile = state.profile;
    final TextTheme text = Theme.of(context).textTheme;
    final String baseline = _baseline(profile);

    final double kcalGoal = state.dailyCalorieGoal;
    final _WeekChart? chart = _weeklyKcal(state.meals, kcalGoal);
    final List<_Insight> insights = _buildInsights(state);
    final double kcalToday = _todayTotal(state.meals, (MealEntry m) => m.kcal);
    final double proteinToday = _todayTotal(
      state.meals,
      (MealEntry m) => m.protein,
    );
    final int waterGlasses = state.waterToday;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
        children: [
          Text('Analytics', style: text.displaySmall),
          if (baseline.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              baseline,
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),

          // Headline numbers.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Metric(
                  value: kcalToday == 0 ? '—' : _round(kcalToday),
                  label: 'kcal today',
                ),
              ),
              const _Rule(),
              Expanded(
                child: _Metric(
                  value: proteinToday == 0 ? '—' : '${_round(proteinToday)} g',
                  label: 'protein today',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Metric(
                  value: state.sleep.isEmpty
                      ? '—'
                      : '${state.averageSleep.toStringAsFixed(1)} h',
                  label: 'avg sleep',
                ),
              ),
              const _Rule(),
              Expanded(
                child: _Metric(
                  value: waterGlasses == 0
                      ? '—'
                      : '${(waterGlasses * 0.25).toStringAsFixed(1)} L',
                  label: 'water today',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),

          // Trend.
          if (chart == null)
            const EmptyNote('No meals logged yet')
          else ...[
            SizedBox(
              height: _chartHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final double value in chart.values)
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 6,
                                height: (_chartHeight * value).clamp(
                                  2,
                                  _chartHeight,
                                ),
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: (_chartHeight * chart.goalLine).clamp(
                      0,
                      _chartHeight - 1,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(height: 1, color: AppColors.accent),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${kcalGoal.round()} kcal goal',
                          style: text.labelSmall?.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final String day in _days)
                  Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),

          Text('Insights', style: text.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          if (insights.isEmpty)
            const EmptyNote('No insights yet')
          else
            for (int i = 0; i < insights.length; i++) ...[
              if (i > 0) const Divider(),
              _InsightRow(
                insight: insights[i],
                onRefreshTip: insights[i].isTip
                    ? () => state.refreshDailyTip()
                    : null,
              ),
            ],

          const SizedBox(height: AppSpacing.xxl),

          Text('History', style: text.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          if (state.meals.isEmpty)
            const EmptyNote('No meals logged yet')
          else
            for (int i = 0; i < state.meals.length; i++) ...[
              if (i > 0) const Divider(),
              _HistoryRow(meal: state.meals[i]),
            ],
        ],
      ),
    );
  }

  static String _round(double value) => value.round().toString();

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static double _todayTotal(
    List<MealEntry> meals,
    double Function(MealEntry) field,
  ) {
    final DateTime now = DateTime.now();
    return meals
        .where((MealEntry m) => _sameDay(m.dateTime, now))
        .fold(0.0, (double sum, MealEntry m) => sum + field(m));
  }

  /// Calories per day for the last seven days, oldest first, scaled against
  /// the larger of the busiest day and [goal] so the goal line always fits.
  static _WeekChart? _weeklyKcal(List<MealEntry> meals, double goal) {
    if (meals.isEmpty) return null;
    final DateTime now = DateTime.now();
    final List<double> totals = [];
    for (int i = 6; i >= 0; i--) {
      final DateTime day = now.subtract(Duration(days: i));
      totals.add(
        meals
            .where((MealEntry m) => _sameDay(m.dateTime, day))
            .fold(0.0, (double sum, MealEntry m) => sum + m.kcal),
      );
    }
    final double busiest = totals.fold(
      0.0,
      (double a, double b) => math.max(a, b),
    );
    final double scale = math.max(busiest, goal);
    if (scale <= 0) return null;
    return _WeekChart(
      values: totals.map((double t) => t / scale).toList(),
      goalLine: goal / scale,
    );
  }

  static List<_Insight> _buildInsights(AppState state) {
    final List<_Insight> insights = [];

    if (state.meals.isNotEmpty) {
      final DateTime now = DateTime.now();
      final Set<String> days = {};
      double kcal = 0;
      double protein = 0;
      for (final MealEntry m in state.meals) {
        if (now.difference(m.dateTime).inDays < 7) {
          kcal += m.kcal;
          protein += m.protein;
          days.add(m.dateString);
        }
      }
      if (days.isNotEmpty) {
        final double avgKcal = kcal / days.length;
        final double avgProtein = protein / days.length;
        insights.add(
          _Insight(
            color: AppColors.success,
            title: 'Eating about ${_round(avgKcal)} kcal a day',
            body:
                'Based on ${days.length} logged ${days.length == 1 ? 'day' : 'days'} in the last week.',
          ),
        );
        insights.add(
          _Insight(
            color: AppColors.accent,
            title: 'Protein averages ${_round(avgProtein)} g a day',
            body: 'Aim for roughly 1 g per kg of body weight.',
          ),
        );
      }
    }

    final String? tip = state.dailyTip;
    if (tip != null && tip.isNotEmpty) {
      insights.add(
        _Insight(
          color: AppColors.warning,
          title: 'Tip of the day',
          body: tip,
          isTip: true,
        ),
      );
    }

    return insights;
  }

  static String _baseline(UserProfile profile) {
    final List<String> parts = [];
    if (profile.age != null) parts.add('Age ${profile.age}');
    if (profile.heightCm != null) {
      parts.add('${profile.heightCm!.toStringAsFixed(0)} cm');
    }
    if (profile.weightKg != null) {
      parts.add('${profile.weightKg!.toStringAsFixed(0)} kg');
    }
    if (profile.bmi != null) {
      parts.add('BMI ${profile.bmi!.toStringAsFixed(1)}');
    }
    return parts.join('  ·  ');
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: text.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 34,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      color: AppColors.border,
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.insight, this.onRefreshTip});

  final _Insight insight;
  final VoidCallback? onRefreshTip;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 2, height: 38, color: insight.color),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(insight.title, style: text.titleMedium),
                    ),
                    if (onRefreshTip != null)
                      IconButton(
                        onPressed: onRefreshTip,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        color: AppColors.textMuted,
                        visualDensity: VisualDensity.compact,
                        tooltip: 'New tip',
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  insight.body,
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.meal});

  final MealEntry meal;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => MealDetailScreen(meal: meal)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${meal.dateString} · ${meal.slot}',
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(meal.title, style: text.titleMedium),
                ],
              ),
            ),
            Text(
              '${meal.kcal.round()} kcal',
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(width: AppSpacing.xs),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _Insight {
  const _Insight({
    required this.color,
    required this.title,
    required this.body,
    this.isTip = false,
  });

  final Color color;
  final String title;
  final String body;
  final bool isTip;
}

/// Weekly bar values (0–1, oldest first) plus the goal line position (0–1).
class _WeekChart {
  const _WeekChart({required this.values, required this.goalLine});

  final List<double> values;
  final double goalLine;
}
