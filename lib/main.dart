import 'dart:async';

import 'package:flutter/material.dart';

import 'design/app_design.dart';
import 'screens/api_key_dialog.dart';
import 'screens/home_shell.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  await DatabaseService.instance.init();
  final AppState state = AppState();
  await state.load();
  await state.rescheduleReminders();
  unawaited(state.ensureDailyTip());
  runApp(MedAiApp(state: state));
}

class MedAiApp extends StatefulWidget {
  const MedAiApp({super.key, this.state});

  /// When provided (from [main]) the app reuses an already-loaded state.
  /// Widget tests can omit it and run against in-memory defaults.
  final AppState? state;

  @override
  State<MedAiApp> createState() => _MedAiAppState();
}

class _MedAiAppState extends State<MedAiApp> {
  late final AppState _state = widget.state ?? AppState();
  bool _promptedForApiKey = false;

  @override
  void initState() {
    super.initState();
    if (widget.state == null) {
      // Widget tests run against in-memory defaults; only the fully
      // initialised app (from main) asks for an API key.
      _state.load();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _promptForApiKey());
    }
  }

  Future<void> _promptForApiKey() async {
    if (!mounted || _promptedForApiKey || _state.hasApiKey) return;
    _promptedForApiKey = true;
    final String? key = await showApiKeyDialog(context, currentKey: null);
    if (key == null || key.isEmpty || !mounted) return;
    try {
      await _state.setApiKey(key);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save the API key. ($error)')),
      );
    }
  }

  @override
  void dispose() {
    if (widget.state == null) _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      // Rebuilds the whole theme whenever the design preset changes.
      child: ListenableBuilder(
        listenable: AppDesign.instance,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp(
            title: 'MedAI',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.build(AppDesign.instance.config),
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}
