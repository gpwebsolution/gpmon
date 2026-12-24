/// Sistema de scripts de eventos (assets/scripts/gen1/*.json).
///
/// Comandos suportados: text, choice, yesNo, setFlag, clearFlag, ifFlag,
/// ifBadge, ifBadgeBit, ifItem, ifSpecies, ifMoney, ifFacing, ifRandom,
/// ifDexOwned, ifTextId, giveItem, takeItem, takeSpecies, giveCreature,
/// giveMoney, takeMoney, battle, warp, heal, playBgm, playSfx, playJingle,
/// cry, face, starterDex, emote, wait, shop, pc, dex, badgeMenu, diploma,
/// fadeOut, fadeIn, end.
library;

import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import '../data/models.dart' show DataException;

class ScriptChoice {
  final String label;
  final List<ScriptCommand> commands;

  /// Pergunta SIM/NÃO exibida depois de escolher esta opção (vazio = sem).
  /// Responder NÃO volta para a lista de opções.
  final List<String> confirm;

  /// Id da criatura cuja arte aparece ao lado da confirmação.
  final String? portrait;

  const ScriptChoice(
    this.label,
    this.commands, {
    this.confirm = const [],
    this.portrait,
  });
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

  /// Como [showChoice], mas com a arte de uma criatura ao lado do diálogo.
  /// Hosts sem suporte a imagem usam a escolha simples.
  Future<int> showChoiceWith(
    List<String> pages,
    List<String> labels, {
    String? portrait,
  }) =>
      showChoice(pages, labels);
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

/// Capacidades opcionais para hosts de teste que não implementam a interface
/// completa do jogo. O controlador real registra todas.
abstract class StarterDexHost {
  Future<void> showStarterDex(String species);
}

abstract class NpcFaceHost {
  void faceNpc(String npcId, String dir);
}

abstract class JingleHost {
  void playJingle(String asset);
}

abstract class YesNoHost {
  Future<bool> showYesNo(List<String> pages, List<String> labels);
}

abstract class CryHost {
  Future<void> playCry(String species);
}

abstract class FacingHost {
  /// Direção atual do jogador: `up`, `down`, `left` ou `right`.
  String get playerFacing;
}

abstract class RandomHost {
  /// Próximo byte do gerador do jogo (0..255).
  int nextRandomByte();
}

abstract class BadgeBitHost {
  bool hasBadgeBit(int bit);
}

abstract class DexCountHost {
  /// Total de espécies marcadas como vistas/capturadas na Pokédex.
  int get dexOwnedCount;
}

abstract class DexAtHost {
  Future<void> openDexAt(String species);
}

abstract class TextIdHost {
  /// `textId` da placa/NPC que iniciou o script atual.
  String get currentTextId;
}

abstract class BadgeMenuHost {
  Future<void> showBadgeMenu({
    required List<String> intro,
    required List<String> prompt,
    required List<String> labels,
    required List<List<String>> descriptions,
    required List<String> farewell,
  });
}

abstract class DiplomaHost {
  Future<void> showDiploma();
}

// Executa comandos de script contra um host do jogo.
class ScriptEngine {
  final Map<String, ScriptDef> scripts;
  ScriptEngine(this.scripts);

  ScriptDef? get(String id) => scripts[id];

  // Byte sorteado uma vez por script, como no Red.
  int? _randomByte;

  Future<bool> run(String id, ScriptHost host) async {
    final script = scripts[id];
    if (script == null) {
      throw DataException('Script desconhecido: $id');
    }
    _randomByte = null;
    try {
      return await _run(script.commands, host);
    } finally {
      _randomByte = null;
    }
  }

  // Executa comandos em sequência até um retorno falso.
  Future<bool> _run(List<ScriptCommand> commands, ScriptHost host) async {
    for (final command in commands) {
      final cont = await _runOne(command, host);
      if (!cont) return false;
    }
    return true;
  }

  // Despacha um comando individual e decide se continua.
  Future<bool> _runOne(ScriptCommand c, ScriptHost host) async {
    switch (c.cmd) {
      case 'text':
        await host.showText(_stringList(c.args['text']));
        return true;
      case 'choice':
        final pages = _stringList(c.args['text']);
        final labels = [for (final o in c.options) o.label];
        while (true) {
          final index = await host.showChoice(pages, labels);
          if (index < 0 || index >= c.options.length) return false;
          final option = c.options[index];
          if (option.confirm.isNotEmpty) {
            // SIM = 0, NÃO = 1; B também cancela. Cancelar volta à lista.
            final answer = await host.showChoiceWith(
              option.confirm,
              const ['SIM', 'NÃO'],
              portrait: option.portrait,
            );
            if (answer != 0) continue;
          }
          return _run(option.commands, host);
        }
      case 'yesNo':
        final pages = _stringList(c.args['text']);
        final labels = _stringList(c.args['labels']);
        if (labels.length != 2) {
          throw DataException('yesNo precisa de dois rótulos');
        }
        final yes = host is YesNoHost
            ? await (host as YesNoHost).showYesNo(pages, labels)
            : await host.showChoice(pages, labels) == 0;
        return _run(yes ? c.thenCommands : c.elseCommands, host);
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
      case 'ifBadgeBit':
        final bit = _int(c.args['bit'], -1);
        if (bit < 0 || bit > 7) {
          throw DataException('ifBadgeBit: bit deve ficar entre 0 e 7');
        }
        final has = host is BadgeBitHost
            ? (host as BadgeBitHost).hasBadgeBit(bit)
            : host.badgeCount > bit;
        return _run(has ? c.thenCommands : c.elseCommands, host);
      case 'ifFacing':
        final dir = c.args['dir']?.toString() ?? '';
        if (!const {'up', 'down', 'left', 'right'}.contains(dir)) {
          throw DataException('ifFacing: direção inválida');
        }
        final facing =
            host is FacingHost ? (host as FacingHost).playerFacing : '';
        return _run(facing == dir ? c.thenCommands : c.elseCommands, host);
      case 'ifRandom':
        // Sorteia um byte sob demanda e reaproveita no script.
        final op = c.args['op']?.toString() ?? 'ge';
        final value = _int(c.args['value']);
        final byte = _randomByte ??= host is RandomHost
            ? (host as RandomHost).nextRandomByte() & 0xff
            : 0;
        final ok = switch (op) {
          'ge' => byte >= value,
          'lt' => byte < value,
          'eq' => byte == value,
          'bit' => (byte & (1 << value)) != 0,
          _ => throw DataException('ifRandom: operação inválida'),
        };
        return _run(ok ? c.thenCommands : c.elseCommands, host);
      case 'ifDexOwned':
        final need = _int(c.args['count']);
        if (need < 0 || need > 151) {
          throw DataException('ifDexOwned: count deve ficar entre 0 e 151');
        }
        final owned =
            host is DexCountHost ? (host as DexCountHost).dexOwnedCount : 0;
        return _run(owned >= need ? c.thenCommands : c.elseCommands, host);
      case 'ifTextId':
        final id = c.args['textId']?.toString() ?? '';
        if (id.isEmpty) throw DataException('ifTextId sem textId');
        final current =
            host is TextIdHost ? (host as TextIdHost).currentTextId : '';
        return _run(current == id ? c.thenCommands : c.elseCommands, host);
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
      case 'playJingle':
        final asset = c.args['asset']?.toString() ?? '';
        if (asset.isEmpty) throw DataException('playJingle sem asset');
        if (host is JingleHost) (host as JingleHost).playJingle(asset);
        return true;
      case 'face':
        final npc = c.args['npc']?.toString() ?? '';
        final dir = c.args['dir']?.toString() ?? 'down';
        if (npc.isEmpty) throw DataException('face sem npc');
        if (host is NpcFaceHost) (host as NpcFaceHost).faceNpc(npc, dir);
        return true;
      case 'cry':
        final species = c.args['species']?.toString() ?? '';
        if (species.isEmpty) throw DataException('cry sem species');
        if (host is CryHost) await (host as CryHost).playCry(species);
        return true;
      case 'starterDex':
        final species = c.args['species']?.toString() ?? '';
        if (species.isEmpty) throw DataException('starterDex sem species');
        if (host is StarterDexHost) {
          await (host as StarterDexHost).showStarterDex(species);
        }
        return true;
      case 'emote':
        host.emote(c.args['npc']?.toString() ?? '',
            c.args['emote']?.toString() ?? '!');
        return true;
      case 'wait':
        // Converte frames de 60 Hz em milissegundos de espera.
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
        final species = c.args['species']?.toString() ?? '';
        if (species.isNotEmpty && host is DexAtHost) {
          await (host as DexAtHost).openDexAt(species);
        } else {
          host.openDex();
        }
        return true;
      case 'badgeMenu':
        final intro = _stringList(c.args['intro']);
        final prompt = _stringList(c.args['prompt']);
        final labels = _stringList(c.args['labels']);
        final farewell = _stringList(c.args['farewell']);
        final descriptions = [
          for (final raw in (c.args['descriptions'] as List? ?? const []))
            _stringList(raw),
        ];
        if (host is BadgeMenuHost) {
          await (host as BadgeMenuHost).showBadgeMenu(
            intro: intro,
            prompt: prompt,
            labels: labels,
            descriptions: descriptions,
            farewell: farewell,
          );
        } else {
          // Hosts sem suporte usam texto e escolha simples.
          await host.showText(intro);
          await host.showText(prompt);
          final picked = await host.showChoice(prompt, labels);
          if (picked >= 0 && picked < descriptions.length) {
            await host.showText(descriptions[picked]);
          }
          await host.showText(farewell);
        }
        return true;
      case 'diploma':
        if (host is DiplomaHost) await (host as DiplomaHost).showDiploma();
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

// Lê e valida arquivos JSON de scripts do bundle.
class ScriptLoader {
  final AssetBundle bundle;
  final String base;
  ScriptLoader({AssetBundle? bundle, this.base = 'assets/scripts/gen1'})
      : bundle = bundle ?? rootBundle;

  // Lista fechada de comandos aceitos pelo carregador.
  static const _commands = {
    'text',
    'choice',
    'yesNo',
    'setFlag',
    'clearFlag',
    'ifFlag',
    'ifBadge',
    'ifBadgeBit',
    'ifItem',
    'ifSpecies',
    'ifMoney',
    'ifFacing',
    'ifRandom',
    'ifDexOwned',
    'ifTextId',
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
    'playJingle',
    'cry',
    'face',
    'starterDex',
    'emote',
    'wait',
    'shop',
    'pc',
    'dex',
    'badgeMenu',
    'diploma',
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

  // Converte a árvore JSON em comandos tipados.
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
          final confirm = om['confirm'];
          options.add(ScriptChoice(
            om['label']?.toString() ?? '',
            _parseCommands(om['commands'] ?? const [], '$where.$cmd.choice'),
            confirm: confirm == null
                ? const []
                : [
                    for (final e in (confirm is List ? confirm : [confirm]))
                      e.toString()
                  ],
            portrait: om['portrait']?.toString(),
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
