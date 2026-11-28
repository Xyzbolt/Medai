import 'package:flutter/material.dart';

import '../design/app_design.dart';

/// Sentinel returned by [showApiKeyDialog] when the user removes a key.
const String removeApiKey = '';

/// Prompts for the user's own Gemini API key.
///
/// Returns `null` when dismissed, [removeApiKey] when the stored key should be
/// removed, or the entered key when saved.
Future<String?> showApiKeyDialog(
  BuildContext context, {
  required String? currentKey,
}) {
  final TextEditingController controller = TextEditingController(
    text: currentKey ?? '',
  );
  bool obscure = true;
  String? error;

  return showDialog<String>(
    context: context,
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialogState) {
          return AlertDialog(
            title: const Text('Gemini API key'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MedAI uses your own Gemini API key for chat and the daily '
                  'tip. Get one free from Google AI Studio, then paste it here.',
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: controller,
                  autofocus: true,
                  obscureText: obscure,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    hintText: 'AIza…',
                    labelText: 'API key',
                    errorText: error,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: obscure ? 'Show key' : 'Hide key',
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setDialogState(() => obscure = !obscure),
                    ),
                  ),
                  onChanged: (_) {
                    if (error != null) setDialogState(() => error = null);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Stored only on this device. Never uploaded or shared.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
              ],
            ),
            actions: [
              if (currentKey != null && currentKey.isNotEmpty)
                TextButton(
                  onPressed: () => Navigator.pop(context, removeApiKey),
                  child: const Text('Remove'),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Not now'),
              ),
              TextButton(
                onPressed: () {
                  final String key = controller.text.trim();
                  if (key.isEmpty) {
                    setDialogState(() => error = 'Enter a key to continue.');
                    return;
                  }
                  Navigator.pop(context, key);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    },
  );
}
