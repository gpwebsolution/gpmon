/// Sistema de scripts de eventos (assets/scripts/gen1/*.json).
///
/// Comandos suportados: text, choice, setFlag, clearFlag, ifFlag, ifBadge,
/// ifItem, ifSpecies, ifMoney, giveItem, takeItem, takeSpecies,
/// giveCreature, giveMoney, takeMoney, battle, warp, heal, playBgm, playSfx,
/// emote, wait, shop, pc,
/// dex, fadeOut, fadeIn, end.
library;

import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import '../data/models.dart' show DataException;

class ScriptChoice {
  final String label;
  final List<ScriptCommand> commands;
  const ScriptChoice(this.label, this.commands);
}

class ScriptCommand {
  final String cmd;
  final Map<String, dynamic> args;
  final List<ScriptCommand> thenCommands;
  final List<ScriptCommand> elseCommands;
  final List<ScriptChoice> options;
  const ScriptCommand(
    this.cmd,
    this.args, {
    this.thenCommands = const [],
    this.elseCommands = const [],
    this.options = const [],
  });
}

class ScriptDef {
  final String id;
  final List<ScriptCommand> commands;
  const ScriptDef(this.id, this.commands);
}

abstract class ScriptHost {
  Future<void> showText(List<String> pages);
  Future<int> showChoice(List<String> pages, List<String> labels);
  Future<bool> runBattle(String trainerId);
  void setFlag(String flag);
  void clearFlag(String flag);
  bool hasFlag(String flag);
  int get badgeCount;
  int itemCount(String itemId);
  bool hasSpecies(String speciesId);
  void giveItem(String itemId, int count);
  bool takeItem(String itemId, int count);
  bool takeSpecies(String speciesId);
  void giveCreature(String species, int level);
  void giveMoney(int amount);
  int get moneyCount;
  void takeMoney(int amount);
  void healParty();
  Future<void> warp(String mapId, int x, int y, String dir);
  void playSfx(String asset);
  void playBgm(String asset);
  void emote(String npcId, String emote);
  void openShop(String shopId);
  void openPc();
  void openDex();
  Future<void> fade(bool out);
}

class ScriptEngine {
  final Map<String, ScriptDef> scripts;
  ScriptEngine(this.scripts);

  ScriptDef? get(String id) => scripts[id];

  Future<bool> run(String id, ScriptHost host) async {
    final script = scripts[id];
    if (script == null) {
      throw DataException('Script desconhecido: $id');
    }
    return _run(script.commands, host);
  }

  Future<bool> _run(List<ScriptCommand> commands, ScriptHost host) async {
    for (final command in commands) {
      final cont = await _runOne(command, host);
      if (!cont) return false;
    }
    return true;
  }

  Future<bool> _runOne(ScriptCommand c, ScriptHost host) async {
    switch (c.cmd) {
      case 'text':
        await host.showText(_stringList(c.args['text']));
        return true;
      case 'choice':
        final pages = _stringList(c.args['text']);
        final labels = [for (final o in c.options) o.label];
        final index = await host.showChoice(pages, labels);
        if (index < 0 || index >= c.options.length) return false;
        return _run(c.options[index].commands, host);
      case 'ifFlag':
        final flag = c.args['flag']?.toString() ?? '';
        if (flag.isEmpty) throw DataException('ifFlag sem flag');
        final branch = host.hasFlag(flag) ? c.thenCommands : c.elseCommands;
        return _run(branch, host);
      case 'ifBadge':
        final count = _int(c.args['count']);
        if (count < 0 || count > 8) {
          throw DataException('ifBadge: count deve ficar entre 0 e 8');
        }
        final branch =
            host.badgeCount >= count ? c.thenCommands : c.elseCommands;
        return _run(branch, host);
      case 'ifItem':
        final item = c.args['item']?.toString() ?? '';
        if (item.isEmpty) throw DataException('ifItem sem item');
        final need = _int(c.args['count'], 1);
        final branch =
            host.itemCount(item) >= need ? c.thenCommands : c.elseCommands;
        return _run(branch, host);
      case 'ifSpecies':
        final species = c.args['species']?.toString() ?? '';
        if (species.isEmpty) throw DataException('ifSpecies sem species');
        final branch =
            host.hasSpecies(species) ? c.thenCommands : c.elseCommands;
        return _run(branch, host);
      case 'ifMoney':
        final amount = _int(c.args['amount']);
        if (amount < 0) throw DataException('ifMoney sem amount');
        final branch =
            host.moneyCount >= amount ? c.thenCommands : c.elseCommands;
        return _run(branch, host);
      case 'takeItem':
        final item = c.args['item']?.toString() ?? '';
        if (item.isEmpty) throw DataException('takeItem sem item');
        host.takeItem(item, _int(c.args['count'], 1));
        return true;
      case 'takeSpecies':
        final species = c.args['species']?.toString() ?? '';
        if (species.isEmpty) throw DataException('takeSpecies sem species');
        host.takeSpecies(species);
        return true;
      case 'setFlag':
        host.setFlag(c.args['flag']?.toString() ?? '');
        return true;
      case 'clearFlag':
        host.clearFlag(c.args['flag']?.toString() ?? '');
        return true;
      case 'giveItem':
        final item = c.args['item']?.toString() ?? '';
        if (item.isEmpty) throw DataException('giveItem sem item');
        host.giveItem(item, _int(c.args['count'], 1));
        return true;
      case 'giveCreature':
        final species = c.args['species']?.toString() ?? '';
        if (species.isEmpty) throw DataException('giveCreature sem species');
        host.giveCreature(species, _int(c.args['level'], 5));
        return true;
      case 'giveMoney':
        host.giveMoney(_int(c.args['amount']));
        return true;
      case 'takeMoney':
        final amount = _int(c.args['amount']);
        if (amount < 0) throw DataException('takeMoney sem amount');
        host.takeMoney(amount);
        return true;
      case 'battle':
        final trainer = c.args['trainer']?.toString() ?? '';
        if (trainer.isEmpty) throw DataException('battle sem trainer');
        return host.runBattle(trainer);
      case 'warp':
        final map = c.args['map']?.toString() ?? '';
        if (map.isEmpty) throw DataException('warp sem map');
        await host.warp(
          map,
          _int(c.args['x']),
          _int(c.args['y']),
          c.args['dir']?.toString() ?? 'down',
        );
        return true;
      case 'heal':
        host.healParty();
        return true;
      case 'playSfx':
        host.playSfx(c.args['asset']?.toString() ?? '');
        return true;
      case 'playBgm':
        host.playBgm(c.args['asset']?.toString() ?? '');
        return true;
      case 'emote':
        host.emote(c.args['npc']?.toString() ?? '',
            c.args['emote']?.toString() ?? '!');
        return true;
      case 'wait':
        final frames = _int(c.args['frames'], 30);
        await Future<void>.delayed(
            Duration(milliseconds: (frames * 1000) ~/ 60));
        return true;
      case 'shop':
        host.openShop(c.args['id']?.toString() ?? '');
        return true;
      case 'pc':
        host.openPc();
        return true;
      case 'dex':
        host.openDex();
        return true;
      case 'fadeOut':
        await host.fade(true);
        return true;
      case 'fadeIn':
        await host.fade(false);
        return true;
      case 'end':
        return false;
      default:
        throw DataException('Comando de script desconhecido: ${c.cmd}');
    }
  }

  int _int(Object? v, [int fallback = 0]) {
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  List<String> _stringList(Object? v) {
    if (v is List) return [for (final e in v) e.toString()];
    if (v is String) return [v];
    return const [];
  }
}

class ScriptLoader {
  final AssetBundle bundle;
  final String base;
  ScriptLoader({AssetBundle? bundle, this.base = 'assets/scripts/gen1'})
      : bundle = bundle ?? rootBundle;

  static const _commands = {
    'text',
    'choice',
    'setFlag',
    'clearFlag',
    'ifFlag',
    'ifBadge',
    'ifItem',
    'ifSpecies',
    'ifMoney',
    'giveItem',
    'takeItem',
    'takeSpecies',
    'giveCreature',
    'giveMoney',
    'takeMoney',
    'battle',
    'warp',
    'heal',
    'playBgm',
    'playSfx',
    'emote',
    'wait',
    'shop',
    'pc',
    'dex',
    'fadeOut',
    'fadeIn',
    'end',
  };

  Future<Map<String, ScriptDef>> loadAll() async {
    final ids = await _loadIndex();
    final out = <String, ScriptDef>{};
    for (final id in ids) {
      out[id] = await _loadOne(id);
    }
    return out;
  }

  Future<List<String>> _loadIndex() async {
    try {
      final raw = await bundle.loadString('$base/index.json');
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw DataException('$base/index.json deve ser uma lista');
      }
      return [for (final id in decoded) id.toString()];
    } on DataException {
      rethrow;
    } catch (e) {
      throw DataException('Falha ao ler $base/index.json: $e');
    }
  }

  Future<ScriptDef> _loadOne(String id) async {
    final path = '$base/$id.json';
    try {
      final raw = await bundle.loadString(path);
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw DataException('$path não contém um objeto JSON');
      }
      final json = Map<String, dynamic>.from(decoded);
      final commands = _parseCommands(json['commands'], path);
      return ScriptDef(json['id']?.toString() ?? id, commands);
    } on DataException {
      rethrow;
    } catch (e) {
      throw DataException('Falha ao ler $path: $e');
    }
  }

  List<ScriptCommand> _parseCommands(Object? raw, String where) {
    if (raw is! List) throw DataException('$where.commands deve ser uma lista');
    final out = <ScriptCommand>[];
    for (final value in raw) {
      if (value is! Map) throw DataException('$where: comando inválido');
      final map = Map<String, dynamic>.from(value);
      final cmd = map.remove('cmd')?.toString() ?? '';
      if (!_commands.contains(cmd)) {
        throw DataException('$where: comando desconhecido "$cmd"');
      }
      final thenRaw = map.remove('then');
      final elseRaw = map.remove('else');
      final optionsRaw = map.remove('options');
      final options = <ScriptChoice>[];
      if (optionsRaw is List) {
        for (final o in optionsRaw) {
          if (o is! Map) throw DataException('$where: opção inválida');
          final om = Map<String, dynamic>.from(o);
          options.add(ScriptChoice(
            om['label']?.toString() ?? '',
            _parseCommands(om['commands'] ?? const [], '$where.$cmd.choice'),
          ));
        }
      }
      out.add(ScriptCommand(
        cmd,
        map,
        thenCommands: thenRaw == null
            ? const []
            : _parseCommands(thenRaw, '$where.$cmd.then'),
        elseCommands: elseRaw == null
            ? const []
            : _parseCommands(elseRaw, '$where.$cmd.else'),
        options: options,
      ));
    }
    return out;
  }
}
