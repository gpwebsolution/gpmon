/// Armazenamento de saves.
///
/// O app usa arquivos com escrita atômica (arquivo temporário + rename).
/// Testes usam um armazenamento em memória, sem plugins de plataforma.
library;

import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class SaveStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String data);
  Future<void> delete(String key);
  Future<List<String>> keys();
}

/// Armazenamento simples em SharedPreferences (fallback e testes).
class SharedPreferencesSaveStorage implements SaveStorage {
  static const _prefix = 'gpmon_store_';

  @override
  Future<String?> read(String key) async {
    final p = await SharedPreferences.getInstance();
    return p.getString('$_prefix$key');
  }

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
class MemorySaveStorage implements SaveStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String data) async => _data[key] = data;

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<List<String>> keys() async => _data.keys.toList();
}

/// Arquivos em disco com gravação atômica.
class FileSaveStorage implements SaveStorage {
  final Directory directory;
  FileSaveStorage(this.directory);

  static Future<FileSaveStorage> create() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/saves');
    if (!await dir.exists()) await dir.create(recursive: true);
    return FileSaveStorage(dir);
  }

  File _file(String key) => File('${directory.path}/$key.json');
  File _temp(String key) => File('${directory.path}/$key.tmp');

  @override
  Future<String?> read(String key) async {
    final f = _file(key);
    if (!await f.exists()) return null;
    return f.readAsString();
  }

  @override
  Future<void> write(String key, String data) async {
    final tmp = _temp(key);
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(_file(key).path);
  }

  @override
  Future<void> delete(String key) async {
    final f = _file(key);
    if (await f.exists()) await f.delete();
  }

  @override
  Future<List<String>> keys() async {
    if (!await directory.exists()) return const [];
    return [
      for (final e in await directory.list().toList())
        if (e is File && e.path.endsWith('.json'))
          e.uri.pathSegments.last.replaceAll('.json', '')
    ];
  }
}
