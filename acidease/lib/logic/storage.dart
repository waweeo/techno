import 'dart:math' as math;

import 'package:flutter/services.dart';

/// Real storage figures for the Me screen (spec §11: true figures, not "Model 512 MB").
class StorageSizes {
  /// Installed app (APK + splits), bytes.
  final int app;

  /// Everything the app keeps on the phone (database, saved reports, caches), bytes.
  final int data;

  /// The log database alone, bytes.
  final int log;
  const StorageSizes(this.app, this.data, this.log);
  int get total => app + data;

  /// The app's other files on the phone (caches, saved reports, engine files): everything but the log.
  int get files => math.max(0, data - log);
}

const _channel = MethodChannel('acidease/storage');

Future<StorageSizes> readStorage(int logBytes) async {
  try {
    final m = await _channel.invokeMapMethod<String, dynamic>('sizes');
    return StorageSizes((m?['app'] as num?)?.toInt() ?? 0, (m?['data'] as num?)?.toInt() ?? logBytes, logBytes);
  } catch (_) {
    // Not on Android (tests, desktop): only the log size is known.
    return StorageSizes(0, logBytes, logBytes);
  }
}

/// "516 MB", "4.2 MB", "96 KB".
String formatBytes(int b) {
  if (b >= 1024 * 1024 * 100) return '${(b / (1024 * 1024)).round()} MB';
  if (b >= 1024 * 1024) return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
  if (b >= 1024) return '${(b / 1024).round()} KB';
  return '$b B';
}
