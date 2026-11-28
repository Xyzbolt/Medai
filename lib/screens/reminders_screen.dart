import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../design/app_components.dart';
import '../design/app_design.dart';
import '../models/habit.dart';
import '../models/location_reminder.dart';
import '../models/reminder.dart';
import '../models/sleep_entry.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import 'location_picker_screen.dart';

/// Reminders page — reminders plus the two health-tracking elements the AI
/// also writes to: sleep hours and habit consistency.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  Future<void> _addReminder(AppState state) async {
    final ({String title, TimeOfDay time})? result =
        await _showReminderDialog();
    if (result == null) return;
    await NotificationService.requestPermission();
    await state.addReminder(result.title, result.time.hour, result.time.minute);
  }

  Future<({String title, TimeOfDay time})?> _showReminderDialog() {
    final TextEditingController controller = TextEditingController();
    TimeOfDay time = const TimeOfDay(hour: 9, minute: 0);
    return showDialog<({String title, TimeOfDay time})>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setInner) {
            return AlertDialog(
              title: const Text('New reminder'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(hintText: 'Title'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Time'),
                    trailing: Text(time.format(context)),
                    onTap: () async {
                      final TimeOfDay? picked = await showTimePicker(
                        context: context,
                        initialTime: time,
                      );
                      if (picked != null) setInner(() => time = picked);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    final String title = controller.text.trim();
                    if (title.isEmpty) return;
                    Navigator.pop(context, (title: title, time: time));
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteReminder(AppState state, Reminder reminder) async {
    final bool confirmed = await _confirm(
      title: 'Delete reminder?',
      message: '"${reminder.title}" will stop notifying you.',
    );
    if (confirmed) await state.deleteReminder(reminder);
  }

  Future<void> _addLocationReminder(AppState state) async {
    final bool granted = await LocationReminderService.instance
        .ensurePermission();
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location access is needed for place reminders.'),
        ),
      );
      return;
    }

    final ({String name, double lat, double lng, double radius, int dwell})?
    result = await _showLocationDialog();
    if (result == null) return;

    await NotificationService.requestPermission();
    await state.addLocationReminder(
      LocationReminder()
        ..name = result.name
        ..lat = result.lat
        ..lng = result.lng
        ..radiusMeters = result.radius
        ..dwellMinutes = result.dwell,
    );
  }

  Future<({String name, double lat, double lng, double radius, int dwell})?>
  _showLocationDialog() {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController dwellController = TextEditingController(
      text: '15',
    );
    double? lat;
    double? lng;
    double radius = 150;

    return showDialog<
      ({String name, double lat, double lng, double radius, int dwell})
    >(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setInner) {
            final bool located = lat != null && lng != null;
            return AlertDialog(
              title: const Text('New location reminder'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Place name, e.g. Café',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: dwellController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Dwell time (minutes)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        located ? Icons.place_rounded : Icons.map_outlined,
                        color: located
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                      title: Text(
                        located
                            ? '${lat!.toStringAsFixed(4)}, '
                                  '${lng!.toStringAsFixed(4)}'
                            : 'Pick on map',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      subtitle: located
                          ? Text(
                              '${radius.round()} m radius',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textMuted),
                            )
                          : null,
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                      onTap: () async {
                        final PickedPlace? picked =
                            await Navigator.push<PickedPlace>(
                              context,
                              MaterialPageRoute<PickedPlace>(
                                builder: (_) => LocationPickerScreen(
                                  initial: located ? LatLng(lat!, lng!) : null,
                                  initialRadius: radius,
                                ),
                              ),
                            );
                        if (picked == null) return;
                        setInner(() {
                          lat = picked.lat;
                          lng = picked.lng;
                          radius = picked.radius;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: !located
                      ? null
                      : () {
                          final String name = nameController.text.trim();
                          if (name.isEmpty) return;
                          final int dwell =
                              int.tryParse(dwellController.text.trim()) ?? 15;
                          Navigator.pop(context, (
                            name: name,
                            lat: lat!,
                            lng: lng!,
                            radius: radius,
                            dwell: dwell,
                          ));
                        },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteLocation(
    AppState state,
    LocationReminder reminder,
  ) async {
    final bool confirmed = await _confirm(
      title: 'Delete place?',
      message: '"${reminder.name}" will stop notifying you.',
    );
    if (confirmed) await state.deleteLocationReminder(reminder);
  }

  Future<void> _confirmDeleteHabit(AppState state, Habit habit) async {
    final bool confirmed = await _confirm(
      title: 'Delete habit?',
      message: '"${habit.name}" and its history will be removed.',
    );
    if (confirmed) await state.deleteHabit(habit);
  }

  Future<bool> _confirm({
    required String title,
    required String message,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  Future<void> _logSleep(AppState state) async {
    final TextEditingController controller = TextEditingController();
    final double? hours = await showDialog<double>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Log sleep'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(hintText: 'Hours, e.g. 7.5'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(
                context,
                double.tryParse(controller.text.trim()),
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    if (hours != null) await state.logSleep(hours);
  }

  Future<void> _addHabit(AppState state) async {
    final TextEditingController controller = TextEditingController();
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('New habit'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'e.g. Walk 20 minutes'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
    if (name != null && name.isNotEmpty) await state.addHabit(name);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AppState state = AppScope.of(context);
    final int active = state.reminders.where((Reminder r) => r.enabled).length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
        children: [
          Text('Reminders', style: text.displaySmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            state.reminders.isEmpty
                ? 'No reminders yet'
                : '$active of ${state.reminders.length} active',
            style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.lg),

          if (state.reminders.isEmpty)
            const EmptyNote('Add a reminder to nudge yourself')
          else
            for (int i = 0; i < state.reminders.length; i++) ...[
              if (i > 0) const Divider(),
              _ReminderRow(
                reminder: state.reminders[i],
                onToggle: (_) => state.toggleReminder(state.reminders[i]),
                onDelete: () =>
                    _confirmDeleteReminder(state, state.reminders[i]),
              ),
            ],
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Add reminder',
            icon: Icons.add_rounded,
            onPressed: () => _addReminder(state),
          ),

          const SizedBox(height: AppSpacing.xxl),
          _SectionTitle('Location reminders'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pings you after you have stayed within a place for a while.',
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          if (state.locationReminders.isEmpty)
            const EmptyNote('No places yet — add one below')
          else
            for (int i = 0; i < state.locationReminders.length; i++) ...[
              if (i > 0) const Divider(),
              _LocationRow(
                reminder: state.locationReminders[i],
                onToggle: (_) =>
                    state.toggleLocationReminder(state.locationReminders[i]),
                onDelete: () =>
                    _confirmDeleteLocation(state, state.locationReminders[i]),
              ),
            ],
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Add location reminder',
            icon: Icons.place_outlined,
            onPressed: () => _addLocationReminder(state),
          ),

          const SizedBox(height: AppSpacing.xxl),
          _SectionTitle('Sleep'),
          const SizedBox(height: AppSpacing.md),
          _SleepSummary(state: state),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Log sleep',
            icon: Icons.bedtime_outlined,
            onPressed: () => _logSleep(state),
          ),
          if (state.sleep.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            for (final SleepEntry entry in state.sleep.take(5))
              _SleepRow(entry: entry),
          ],

          const SizedBox(height: AppSpacing.xxl),
          _SectionTitle('Habits'),
          const SizedBox(height: AppSpacing.md),
          if (state.habits.isEmpty)
            const EmptyNote('No habits yet — add one or tell MedAI')
          else
            for (int i = 0; i < state.habits.length; i++) ...[
              if (i > 0) const Divider(),
              _HabitRow(
                habit: state.habits[i],
                onToggleDay: (DateTime day) =>
                    state.toggleHabit(state.habits[i], day: day),
                onDelete: () => _confirmDeleteHabit(state, state.habits[i]),
              ),
            ],
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Add habit',
            icon: Icons.add_rounded,
            onPressed: () => _addHabit(state),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge);
  }
}

class _SleepSummary extends StatelessWidget {
  const _SleepSummary({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final bool empty = state.sleep.isEmpty;
    final double average = empty ? 0 : state.averageSleep;
    final double consistency = empty ? 0 : _consistency(state.sleep);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Stat(
            value: empty ? '—' : '${average.toStringAsFixed(1)} h',
            label: 'average',
          ),
        ),
        Container(
          width: 1,
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          color: AppColors.border,
        ),
        Expanded(
          child: _Stat(
            value: empty ? '—' : '${(consistency * 100).round()}%',
            label: 'within 7–9 h',
          ),
        ),
      ],
    );
  }

  /// Share of nights the user slept between 7 and 9 hours.
  static double _consistency(List<SleepEntry> sleep) {
    if (sleep.isEmpty) return 0;
    final int good = sleep
        .where((SleepEntry s) => s.hours >= 7 && s.hours <= 9)
        .length;
    return good / sleep.length;
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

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

class _SleepRow extends StatelessWidget {
  const _SleepRow({required this.entry});

  final SleepEntry entry;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              entry.dateString,
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Text('${entry.hours.toStringAsFixed(1)} h', style: text.bodyMedium),
        ],
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.habit,
    required this.onToggleDay,
    required this.onDelete,
  });

  final Habit habit;
  final ValueChanged<DateTime> onToggleDay;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();
    final int percent = (habit.consistency * 100).round();
    final bool done = habit.doneToday;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  habit.name,
                  style: text.titleMedium?.copyWith(
                    color: done
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.close_rounded, size: 18),
                color: AppColors.textMuted,
                visualDensity: VisualDensity.compact,
                tooltip: 'Delete habit',
              ),
            ],
          ),
          Text(
            '$percent% this week  ·  ${habit.schedule}',
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (int i = 6; i >= 0; i--)
                _DayDot(
                  done: habit.isDoneOn(now.subtract(Duration(days: i))),
                  isToday: i == 0,
                  onTap: () => onToggleDay(now.subtract(Duration(days: i))),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A single tappable day square in the habit's week strip. Old days can be
/// tapped too, so a missed day can still be filled in.
class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.done,
    required this.isToday,
    required this.onTap,
  });

  final bool done;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: done ? AppColors.success : Colors.transparent,
              border: Border.all(
                color: done
                    ? AppColors.success
                    : (isToday ? AppColors.primary : AppColors.border),
                width: isToday ? 1.4 : 1,
              ),
              borderRadius: context.tokens.borderSm,
            ),
            child: done
                ? const Icon(
                    Icons.check_rounded,
                    size: 15,
                    color: AppColors.textOnBrand,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.reminder,
    required this.onToggle,
    required this.onDelete,
  });

  final Reminder reminder;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            child: Text(
              reminder.timeLabel,
              style: text.titleMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  style: text.titleMedium?.copyWith(
                    color: reminder.enabled
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reminder.repeat,
                  style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.close_rounded, size: 18),
            color: AppColors.textMuted,
            visualDensity: VisualDensity.compact,
            tooltip: 'Delete reminder',
          ),
          Switch(value: reminder.enabled, onChanged: onToggle),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({
    required this.reminder,
    required this.onToggle,
    required this.onDelete,
  });

  final LocationReminder reminder;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          const Icon(
            Icons.place_rounded,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.name,
                  style: text.titleMedium?.copyWith(
                    color: reminder.enabled
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reminder.summary,
                  style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.close_rounded, size: 18),
            color: AppColors.textMuted,
            visualDensity: VisualDensity.compact,
            tooltip: 'Delete place',
          ),
          Switch(value: reminder.enabled, onChanged: onToggle),
        ],
      ),
    );
  }
}
