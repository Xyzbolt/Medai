import 'package:flutter/material.dart';

import '../design/app_design.dart';
import '../models/meal_entry.dart';

/// Expanded view of a single logged meal, opened from Analytics history.
class MealDetailScreen extends StatelessWidget {
  const MealDetailScreen({super.key, required this.meal});

  final MealEntry meal;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Meal')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
          children: [
            Text(meal.title, style: text.displaySmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              meal.when,
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xxl),

            // Calories.
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('${meal.kcal.round()}', style: text.displaySmall),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'kcal',
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // Macros.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Macro(
                    value: '${meal.protein.round()} g',
                    label: 'protein',
                  ),
                ),
                const _Rule(),
                Expanded(
                  child: _Macro(
                    value: '${meal.carbs.round()} g',
                    label: 'carbs',
                  ),
                ),
                const _Rule(),
                Expanded(
                  child: _Macro(value: '${meal.fat.round()} g', label: 'fat'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            Text('Items', style: text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            for (int i = 0; i < meal.items.length; i++) ...[
              if (i > 0) const Divider(),
              _ItemRow(item: meal.items[i]),
            ],

            if (meal.note.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxl),
              Text('Note', style: text.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Text(
                meal.note,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  const _Macro({required this.value, required this.label});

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

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final MealItem item;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Expanded(child: Text(item.name, style: text.bodyLarge)),
          Text(
            item.portion,
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(width: AppSpacing.lg),
          Text(
            '${item.kcal.round()}',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
