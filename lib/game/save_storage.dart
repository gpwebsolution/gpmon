/// Armazenamento de saves.
///
/// O app usa arquivos com escrita atômica (arquivo temporário + rename).
/// Testes usam um armazenamento em memória, sem plugins de plataforma.
library;

import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Interface comum para ler e gravar saves.
abstract class SaveStorage {
  Future<String?> read(String key);

  /// Conteúdo do backup (`.bak`), usado quando o principal está ausente ou
  /// corrompido. Armazenamentos sem backup retornam `null`.
  Future<String?> readBackup(String key) async => null;

  Future<void> write(String key, String data);
  Future<void> delete(String key);
  Future<List<String>> keys();
}

/// Armazenamento simples em SharedPreferences (fallback e testes).
// Usa preferências do sistema como armazenamento simples.
class SharedPreferencesSaveStorage implements SaveStorage {
  static const _prefix = 'gpmon_store_';

  @override
  Future<String?> read(String key) async {
    final p = await SharedPreferences.getInstance();
    return p.getString('$_prefix$key');
  }

  @override
  Future<String?> readBackup(String key) async => null;

  @override
  Future<void> write(String key, String data) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('$_prefix$key', data);
  }

  @override
  Future<void> delete(String key) async {
    final p = await SharedPreferences.getInstance();
    await p.remove('$_prefix$key');
  }

  @override
  Future<List<String>> keys() async {
    final p = await SharedPreferences.getInstance();
    return [
      for (final k in p.getKeys())
        if (k.startsWith(_prefix)) k.substring(_prefix.length)
    ];
  }
}

/// Armazenamento em memória para testes puros.
// Guarda tudo na memória para testes rápidos.
class MemorySaveStorage implements SaveStorage {
  final Map<String, String> _data = {};
  final Map<String, String> _backup = {};

  @override
  Future<String?> read(String key) async => _data[key] ?? _backup[key];

  @override
  Future<String?> readBackup(String key) async => _backup[key];

  @override
  Future<void> write(String key, String data) async {
    final previous = _data[key];
    if (previous != null) _backup[key] = previous;
    _data[key] = data;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
    _backup.remove(key);
  }

  @override
  Future<List<String>> keys() async => _data.keys.toList();
}

/// Arquivos em disco com gravação atômica.
// Salva arquivos no disco com segurança contra corrupção.
class FileSaveStorage implements SaveStorage {
  final Directory directory;
  FileSaveStorage(this.directory);

  // Cria a pasta de saves no diretório do aplicativo.
  static Future<FileSaveStorage> create() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/saves');
    if (!await dir.exists()) await dir.create(recursive: true);
    return FileSaveStorage(dir);
  }

  File _file(String key) => File('${directory.path}/$key.json');
  File _temp(String key) => File('${directory.path}/$key.tmp');
  File _backupFile(String key) => File('${directory.path}/$key.bak');

  @override
  Future<String?> read(String key) async {
    final f = _file(key);
    if (await f.exists()) return f.readAsString();
    final bak = _backupFile(key);
    if (await bak.exists()) return bak.readAsString();
    return null;
  }

  @override
  Future<String?> readBackup(String key) async {
    final bak = _backupFile(key);
    if (!await bak.exists()) return null;
    return bak.readAsString();
  }

  @override
  Future<void> write(String key, String data) async {
    final tmp = _temp(key);
    await tmp.writeAsString(data, flush: true);
    final target = _file(key);
    // Preserva a versão anterior antes de substituir o arquivo principal.
    if (await target.exists()) {
      await target.copy(_backupFile(key).path);
    }
    await tmp.rename(target.path);
  }

  @override
  Future<void> delete(String key) async {
    final f = _file(key);
    if (await f.exists()) await f.delete();
    final bak = _backupFile(key);
    if (await bak.exists()) await bak.delete();
  }

  @override
  // Lista apenas os arquivos .json da pasta de saves.
  Future<List<String>> keys() async {
    if (!await directory.exists()) return const [];
    return [
      for (final e in await directory.list().toList())
        if (e is File && e.path.endsWith('.json'))
          e.uri.pathSegments.last.replaceAll('.json', '')
    ];
  }
}
