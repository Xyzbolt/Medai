import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Persists the user's own Gemini API key on the device.
///
/// The key is never compiled into the app or checked into the repository. It
/// lives in a file inside the app's private documents directory, so uninstalling
/// the app removes it along with the rest of the app data.
class ApiKeyService {
  ApiKeyService._();

  static final ApiKeyService instance = ApiKeyService._();

  static const String _fileName = 'gemini_api_key.txt';

  Future<File> _keyFile() async {
    final Directory directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_fileName');
  }

  /// Returns the saved key, or `null` when none has been set (or storage is
  /// unavailable, e.g. in widget tests).
  Future<String?> read() async {
    try {
      final File file = await _keyFile();
      if (!await file.exists()) return null;
      final String key = (await file.readAsString()).trim();
      return key.isEmpty ? null : key;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String key) async {
    final File file = await _keyFile();
    await file.writeAsString(key.trim());
  }

  Future<void> clear() async {
    try {
      final File file = await _keyFile();
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Nothing to clear when storage is unavailable.
    }
  }
}
