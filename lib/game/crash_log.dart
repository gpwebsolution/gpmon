/// Registro de falhas em `crash.log` (arquivo de apoio, nunca no save).
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class CrashLog {
  CrashLog._();

  static const String fileName = 'crash.log';
  static const int maxBytes = 64 * 1024;

  /// Diretório alternativo (testes); em produção usa o suporte do app.
  static Directory? overrideDir;

  static bool _writing = false;

  static String format(Object error, StackTrace? stack, {DateTime? at}) {
    final ts = (at ?? DateTime.now()).toIso8601String();
    return '[$ts] GPMON crash\n$error\n${stack ?? StackTrace.empty}\n\n';
  }

  static Future<File?> record(
    Object error,
    StackTrace? stack, {
    DateTime? at,
  }) async {
    if (_writing) return null;
    _writing = true;
    try {
      final dir = overrideDir ?? await getApplicationSupportDirectory();
      final file = File('${dir.path}/$fileName');
      await file.parent.create(recursive: true);
      final entry = format(error, stack, at: at);
      var content = entry;
      if (await file.exists()) {
        final old = await file.readAsString();
        content = '$old$entry';
      }
      if (content.length > maxBytes) {
        content = content.substring(content.length - maxBytes);
      }
      await file.writeAsString(content, flush: true);
      return file;
    } catch (_) {
      return null;
    } finally {
      _writing = false;
    }
  }

  static Future<String?> read() async {
    try {
      final dir = overrideDir ?? await getApplicationSupportDirectory();
      final file = File('${dir.path}/$fileName');
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  static void reset() {
    overrideDir = null;
    _writing = false;
  }
}
