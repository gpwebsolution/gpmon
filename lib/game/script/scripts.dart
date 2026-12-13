/// Registro dos scripts de evento carregados de assets/scripts.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import '../data.dart';
import '../maps.dart';
import 'script_engine.dart';

class Scripts {
  Scripts._();

  static ScriptEngine? _engine;
  static Map<String, String> _bindings = const {};

  static bool get isLoaded => _engine != null;

  static ScriptEngine get engine {
    final e = _engine;
    if (e == null) {
      throw StateError('Scripts não carregados. Chame await Scripts.load().');
    }
    return e;
  }

  /// Mapa `textId` (do objeto de mapa) → id do script com efeito.
  static Map<String, String> get bindings => Map.unmodifiable(_bindings);

  /// Script associado a um `textId`, se houver.
  static String? scriptForTextId(String? textId) {
    if (textId == null || textId.isEmpty) return null;
    return _bindings[textId];
  }

  static Future<void> load({
    AssetBundle? bundle,
    String base = 'assets/scripts',
    String? bindingsPath,
  }) async {
    final assetBundle = bundle ?? rootBundle;
    final scripts = await ScriptLoader(bundle: bundle, base: base).loadAll();
    final bindings = bindingsPath == null
        ? const <String, String>{}
        : await _loadBindings(assetBundle, bindingsPath, scripts);
    if (Data.isLoaded && Maps.isLoaded) _validate(scripts);
    _bindings = bindings;
    _engine = ScriptEngine(scripts);
  }

  /// Scripts gerados dos mapas Gen 1 (`assets/scripts/gen1/`).
  static Future<void> loadGen1({AssetBundle? bundle}) => load(
        bundle: bundle,
        base: 'assets/scripts/gen1',
        bindingsPath: 'assets/data/gen1/script_bindings.json',
      );

  static Future<Map<String, String>> _loadBindings(
    AssetBundle bundle,
    String path,
    Map<String, ScriptDef> scripts,
  ) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(await bundle.loadString(path));
    } catch (e) {
      throw DataException('Falha ao ler $path: $e');
    }
    if (decoded is! Map) {
      throw DataException('$path deve conter um objeto JSON');
    }
    final raw = decoded['bindings'];
    if (raw is! Map) {
      throw DataException('$path: "bindings" deve ser um objeto');
    }
    final out = <String, String>{};
    raw.forEach((key, value) {
      final textId = key.toString();
      final scriptId = value.toString();
      if (textId.isEmpty) {
        throw DataException('$path: textId vazio');
      }
      if (!scripts.containsKey(scriptId)) {
        throw DataException('$path: script "$scriptId" não existe');
      }
      out[textId] = scriptId;
    });
    return out;
  }

  static void _validate(Map<String, ScriptDef> all) {
    for (final script in all.values) {
      _walk(script.commands, 'script ${script.id}');
    }
  }

  static void _walk(List<ScriptCommand> commands, String where) {
    for (final c in commands) {
      String arg(String key) => c.args[key]?.toString() ?? '';
      switch (c.cmd) {
        case 'ifBadge':
          final count = int.tryParse(arg('count')) ?? 0;
          if (count < 0 || count > 8) {
            throw DataException('$where: ifBadge count fora de 0..8');
          }
        case 'giveItem':
          final id = arg('item');
          if (!Data.items.containsKey(id)) {
            throw DataException('$where: item "$id" não existe');
          }
        case 'giveCreature':
          final id = arg('species');
          if (!Data.species.containsKey(id)) {
            throw DataException('$where: espécie "$id" não existe');
          }
        case 'battle':
          final id = arg('trainer');
          if (!Data.trainers.containsKey(id)) {
            throw DataException('$where: treinador "$id" não existe');
          }
        case 'warp':
          final id = arg('map');
          if (!Maps.all.containsKey(id)) {
            throw DataException('$where: mapa "$id" não existe');
          }
      }
      _walk(c.thenCommands, where);
      _walk(c.elseCommands, where);
      for (final o in c.options) {
        _walk(o.commands, where);
      }
    }
  }

  static Future<bool> run(String id, ScriptHost host) => engine.run(id, host);
}
