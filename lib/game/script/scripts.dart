/// Registro dos scripts de evento carregados de assets/scripts.
library;

import 'package:flutter/services.dart' show AssetBundle;
import '../data.dart';
import '../maps.dart';
import 'script_engine.dart';

class Scripts {
  Scripts._();

  static ScriptEngine? _engine;

  static bool get isLoaded => _engine != null;

  static ScriptEngine get engine {
    final e = _engine;
    if (e == null) {
      throw StateError('Scripts não carregados. Chame await Scripts.load().');
    }
    return e;
  }

  static Future<void> load({AssetBundle? bundle}) async {
    final scripts = await ScriptLoader(bundle: bundle).loadAll();
    if (Data.isLoaded && Maps.isLoaded) _validate(scripts);
    _engine = ScriptEngine(scripts);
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
