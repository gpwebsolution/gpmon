/// Registro dos scripts de evento carregados de assets/scripts/gen1.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import '../data.dart';
import '../maps.dart';
import 'script_engine.dart';

// Ponto de acesso global aos scripts Gen 1 carregados.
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

  static Future<void> load({AssetBundle? bundle}) async {
    // Carrega scripts e bindings antes de iniciar o jogo.
    final scripts = await ScriptLoader(bundle: bundle).loadAll();
    final bindings = await _loadBindings(
      bundle ?? rootBundle,
      'assets/data/gen1/script_bindings.json',
      scripts,
    );
    if (Data.isLoaded && Maps.isLoaded) _validate(scripts);
    _bindings = bindings;
    _engine = ScriptEngine(scripts);
  }

  static Future<Map<String, String>> _loadBindings(
    AssetBundle bundle,
    String path,
    Map<String, ScriptDef> scripts,
  ) async {
    // Lê e valida o mapa de textId para script.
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
    // Confere referências dos scripts contra dados carregados.
    for (final script in all.values) {
      _walk(script.commands, 'script ${script.id}');
    }
  }

  static void _walk(List<ScriptCommand> commands, String where) {
    // Percorre comandos recursivamente validando argumentos.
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
        case 'starterDex':
        case 'cry':
          final id = arg('species');
          if (!Data.species.containsKey(id)) {
            throw DataException('$where: espécie "$id" não existe');
          }
        case 'dex':
          final id = arg('species');
          if (id.isNotEmpty && !Data.species.containsKey(id)) {
            throw DataException('$where: espécie "$id" não existe');
          }
        case 'ifFacing':
          if (!const {'up', 'down', 'left', 'right'}.contains(arg('dir'))) {
            throw DataException('$where: ifFacing direção inválida');
          }
        case 'ifBadgeBit':
          final bit = int.tryParse(arg('bit')) ?? -1;
          if (bit < 0 || bit > 7) {
            throw DataException('$where: ifBadgeBit bit fora de 0..7');
          }
        case 'ifRandom':
          final op = arg('op');
          if (!const {'ge', 'lt', 'eq', 'bit'}.contains(op)) {
            throw DataException('$where: ifRandom operação inválida');
          }
        case 'badgeMenu':
          final labels = c.args['labels'];
          if (labels is! List || labels.isEmpty) {
            throw DataException('$where: badgeMenu sem rótulos');
          }
          final descriptions = c.args['descriptions'];
          if (descriptions is! List || descriptions.length != labels.length) {
            throw DataException('$where: badgeMenu descrições inválidas');
          }
        case 'playJingle':
          final id = arg('asset');
          if (id.isEmpty) {
            throw DataException('$where: playJingle sem asset');
          }
        case 'face':
          final id = arg('npc');
          if (id.isEmpty) {
            throw DataException('$where: face sem npc');
          }
          final dir = arg('dir');
          if (!const {'up', 'down', 'left', 'right'}.contains(dir)) {
            throw DataException('$where: face direção inválida "$dir"');
          }
        case 'yesNo':
          if (arg('text').isEmpty && c.args['text'] is! List) {
            throw DataException('$where: yesNo sem texto');
          }
          final labels = c.args['labels'];
          if (labels is! List || labels.length != 2) {
            throw DataException('$where: yesNo precisa de dois rótulos');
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

  // Executa script pelo id usando o host informado.
  static Future<bool> run(String id, ScriptHost host) => engine.run(id, host);
}
