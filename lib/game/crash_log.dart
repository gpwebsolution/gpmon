/// Registro de falhas em `crash.log` (arquivo de apoio, nunca no save).
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

// Grava erros e avisos em um arquivo separado do save.
class CrashLog {
  CrashLog._();

  static const String fileName = 'crash.log';
  static const String oldFileName = 'crash.old.log';
  static const int maxBytes = 256 * 1024;
  static const Duration dedupeWindow = Duration(seconds: 2);

  /// Diretório alternativo (testes); em produção usa o suporte do app.
  static Directory? overrideDir;

  /// Chamado quando uma falha de UI pode ter deixado a interface presa.
  static void Function()? onRecoverError;

  static bool _writing = false;
  static String? _lastNoteKey;
  static DateTime? _lastNoteAt;
  static int _suppressedNotes = 0;

  // Monta o texto completo de uma falha com data e stack.
  static String format(Object error, StackTrace? stack, {DateTime? at}) {
    final ts = (at ?? DateTime.now()).toIso8601String();
    return '[$ts] GPMON crash\n$error\n${stack ?? StackTrace.empty}\n\n';
  }

  static String formatNote(String message, StackTrace? stack, {DateTime? at}) {
    final ts = (at ?? DateTime.now()).toIso8601String();
    return '[$ts] [AVISO] GPMON\n$message\n${stack ?? StackTrace.empty}\n\n';
  }

  static String _firstStackLine(StackTrace? stack) {
    if (stack == null) return '';
    final text = stack.toString().trim();
    if (text.isEmpty) return '';
    return text.split('\n').first.trim();
  }

  /// Aviso recuperável (não é crash): aparece no log com prefixo [AVISO].
  ///
  /// Avisos idênticos (mensagem + primeira linha da stack) dentro de
  /// [dedupeWindow] são agrupados para não inundar o arquivo.
  static Future<File?> note(
    String message, {
    StackTrace? stack,
    DateTime? at,
  }) async {
    final now = at ?? DateTime.now();
    final key = '$message\n${_firstStackLine(stack)}';
    if (key == _lastNoteKey &&
        _lastNoteAt != null &&
        now.difference(_lastNoteAt!).abs() < dedupeWindow) {
      _suppressedNotes++;
      return null;
    }
    final suppressed = _suppressedNotes;
    _lastNoteKey = key;
    _lastNoteAt = now;
    _suppressedNotes = 0;
    final entry = formatNote(message, stack, at: at);
    final prefix = suppressed > 0
        ? '[$suppressed aviso(s) idêntico(s) suprimido(s)]\n'
        : '';
    return _write('$prefix$entry');
  }

  static Future<File?> record(
    Object error,
    StackTrace? stack, {
    DateTime? at,
  }) async {
    return _write(format(error, stack, at: at));
  }

  // Mantém só os últimos 256 KB e limita gravações simultâneas.
  static Future<File?> _write(String entry) async {
    if (_writing) return null;
    _writing = true;
    try {
      final dir = overrideDir ?? await getApplicationSupportDirectory();
      final file = File('${dir.path}/$fileName');
      await file.parent.create(recursive: true);
      var content = entry;
      if (await file.exists()) {
        final old = await file.readAsString();
        content = '$old$entry';
      }
      if (content.length > maxBytes) {
        final overflow = content.substring(0, content.length - maxBytes);
        final keepFrom =
            overflow.length > maxBytes ? overflow.length - maxBytes : 0;
        final oldFile = File('${dir.path}/$oldFileName');
        await oldFile.writeAsString(overflow.substring(keepFrom), flush: true);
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

  // Lê o conteúdo atual do log, ou nulo se não existir.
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
    onRecoverError = null;
    _writing = false;
    _lastNoteKey = null;
    _lastNoteAt = null;
    _suppressedNotes = 0;
  }
}
