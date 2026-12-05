/// Motor de batalha por turnos. Lógica pura: não depende de Flutter.
/// Cada ação devolve uma lista de [BattleEvent] que a UI reproduz em sequência.
library;
import 'dart:math';
import 'data.dart';
import 'models.dart';

enum Side { player, enemy }

enum BattleResult { win, lose, run, caught }

enum EvKind { msg, hp, faint, sendOut, xp, levelUp, shake, caught, needSwitch, end }

class BattleEvent {
  final EvKind kind;
  final String text;
  final Side? side;
  final int hp;
  final int maxHp;
  final int level;
  final String species;
  final String name;
  final int value; // xp% ou número de balanços
  final bool ok;
  final BattleResult? result;

  const BattleEvent._(
    this.kind, {
    this.text = '',
    this.side,
    this.hp = 0,
    this.maxHp = 0,
    this.level = 0,
    this.species = '',
    this.name = '',
    this.value = 0,
    this.ok = false,
    this.result,
  });

  factory BattleEvent.msg(String t) => BattleEvent._(EvKind.msg, text: t);
  factory BattleEvent.hp(Side s, int hp, int maxHp) =>
      BattleEvent._(EvKind.hp, side: s, hp: hp, maxHp: maxHp);
  factory BattleEvent.faint(Side s) => BattleEvent._(EvKind.faint, side: s);
  factory BattleEvent.sendOut(Side s, Creature c) => BattleEvent._(EvKind.sendOut,
      side: s,
      hp: c.hp,
      maxHp: c.maxHp,
      level: c.level,
      species: c.speciesId,
      name: c.name,
      value: c.xpPercent);
  factory BattleEvent.xp(int pct) => BattleEvent._(EvKind.xp, value: pct);
  factory BattleEvent.levelUp(Creature c) => BattleEvent._(EvKind.levelUp,
      side: Side.player,
      hp: c.hp,
      maxHp: c.maxHp,
      level: c.level,
      species: c.speciesId,
      name: c.name,
      value: c.xpPercent);
  factory BattleEvent.shake(int n, bool caught) =>
      BattleEvent._(EvKind.shake, value: n, ok: caught);
  factory BattleEvent.caught() => const BattleEvent._(EvKind.caught);
  factory BattleEvent.needSwitch() => const BattleEvent._(EvKind.needSwitch);
  factory BattleEvent.end(BattleResult r) => BattleEvent._(EvKind.end, result: r);
}

class Battle {
  final List<Creature> playerTeam;
  final List<Creature> enemyTeam;
  final GameState state;
  final bool isTrainer;
  final String trainerName;
  final Random rng;

  int playerIdx = 0;
  int enemyIdx = 0;
  bool over = false;
  int _runAttempts = 0;
  Creature? captured;

  Battle({
    required this.playerTeam,
    required this.enemyTeam,
    required this.state,
    this.isTrainer = false,
    this.trainerName = '',
    Random? rng,
  }) : rng = rng ?? Random() {
    final i = playerTeam.indexWhere((c) => !c.fainted);
    playerIdx = i < 0 ? 0 : i;
  }

  Creature get player => playerTeam[playerIdx];
  Creature get enemy => enemyTeam[enemyIdx];

  String _label(Side s) =>
      s == Side.player ? player.name : (isTrainer ? enemy.name : '${enemy.name} selvagem');

  // ------------------------------------------------------------ início
  List<BattleEvent> start() {
    final ev = <BattleEvent>[];
    if (isTrainer) {
      ev.add(BattleEvent.msg('$trainerName quer lutar!'));
      ev.add(BattleEvent.msg('$trainerName enviou ${enemy.name}!'));
    } else {
      ev.add(BattleEvent.msg('Um ${enemy.name} selvagem apareceu!'));
    }
    ev.add(BattleEvent.sendOut(Side.enemy, enemy));
    ev.add(BattleEvent.msg('Vai, ${player.name}!'));
    ev.add(BattleEvent.sendOut(Side.player, player));
    return ev;
  }

  // ------------------------------------------------------------ ações
  /// [moveIdx] == -1 usa "Esforço" (sem PP).
  List<BattleEvent> fight(int moveIdx) {
    final ev = <BattleEvent>[];
    Move move;
    if (moveIdx < 0 || moveIdx >= player.moves.length) {
      move = Data.struggle;
    } else {
      final slot = player.moves[moveIdx];
      if (slot.pp > 0) slot.pp--;
      move = slot.move;
    }
    _round(ev, move);
    return ev;
  }

  List<BattleEvent> usePotion(int idx) {
    final c = playerTeam[idx];
    if (c.fainted || c.hp >= c.maxHp || state.itemCount('potion') <= 0) {
      return [BattleEvent.msg('Não terá efeito.')];
    }
    state.useItem('potion');
    c.hp = min(c.maxHp, c.hp + 20);
    final ev = <BattleEvent>[BattleEvent.msg('Você usou Poção em ${c.name}!')];
    if (idx == playerIdx) ev.add(BattleEvent.hp(Side.player, c.hp, c.maxHp));
    _round(ev, null);
    return ev;
  }

  List<BattleEvent> useBall() {
    if (isTrainer) {
      return [BattleEvent.msg('Não dá para capturar a criatura de outro treinador!')];
    }
    if (state.itemCount('ball') <= 0) {
      return [BattleEvent.msg('Você não tem Esferas!')];
    }
    state.useItem('ball');
    final ev = <BattleEvent>[BattleEvent.msg('Você lançou uma Esfera!')];
    final e = enemy;
    final a = ((3 * e.maxHp - 2 * e.hp) * 180) / (3 * e.maxHp);
    final p = min(1.0, a * 1.5 / 255);
    final caught = rng.nextDouble() < p;
    final shakes = caught ? 3 : rng.nextInt(3) + 1;
    ev.add(BattleEvent.shake(shakes, caught));
    if (caught) {
      ev.add(BattleEvent.caught());
      ev.add(BattleEvent.msg('${e.name} foi capturado!'));
      captured = e;
      over = true;
      ev.add(BattleEvent.end(BattleResult.caught));
    } else {
      ev.add(BattleEvent.msg('Ah não! ${e.name} escapou!'));
      _round(ev, null);
    }
    return ev;
  }

  List<BattleEvent> switchTo(int idx) {
    final ev = <BattleEvent>[BattleEvent.msg('Volta, ${player.name}!')];
    playerIdx = idx;
    ev.add(BattleEvent.msg('Vai, ${player.name}!'));
    ev.add(BattleEvent.sendOut(Side.player, player));
    _round(ev, null);
    return ev;
  }

  /// Troca obrigatória após desmaio (o inimigo não ataca).
  List<BattleEvent> forceSwitch(int idx) {
    playerIdx = idx;
    return [
      BattleEvent.msg('Vai, ${player.name}!'),
      BattleEvent.sendOut(Side.player, player),
    ];
  }

  List<BattleEvent> run() {
    if (isTrainer) {
      return [BattleEvent.msg('Não dá para fugir de um treinador!')];
    }
    _runAttempts++;
    final a = player.speed * 128 ~/ max(1, enemy.speed) + 30 * _runAttempts;
    if (a >= 256 || rng.nextInt(256) < a) {
      over = true;
      return [
        BattleEvent.msg('Você fugiu em segurança!'),
        BattleEvent.end(BattleResult.run),
      ];
    }
    final ev = <BattleEvent>[BattleEvent.msg('Não conseguiu fugir!')];
    _round(ev, null);
    return ev;
  }

  // ------------------------------------------------------------ rodada
  void _round(List<BattleEvent> ev, Move? pMove) {
    final eMove = _pickEnemyMove();
    if (pMove == null) {
      _act(Side.enemy, eMove, ev);
      _checkPlayerFaint(ev);
      return;
    }
    final playerFirst = player.speed > enemy.speed ||
        (player.speed == enemy.speed && rng.nextBool());
    if (playerFirst) {
      _act(Side.player, pMove, ev);
      if (_checkEnemyFaint(ev)) return;
      _act(Side.enemy, eMove, ev);
      _checkPlayerFaint(ev);
    } else {
      _act(Side.enemy, eMove, ev);
      if (_checkPlayerFaint(ev)) return;
      _act(Side.player, pMove, ev);
      _checkEnemyFaint(ev);
    }
  }

  Move _pickEnemyMove() {
    final moves = enemy.moves.map((m) => m.move).toList();
    if (moves.isEmpty) return Data.struggle;
    if (rng.nextDouble() < 0.6) {
      moves.sort((a, b) => (b.power * typeMultiplier(b.type, player.type))
          .compareTo(a.power * typeMultiplier(a.type, player.type)));
      return moves.first;
    }
    return moves[rng.nextInt(moves.length)];
  }

  void _act(Side side, Move move, List<BattleEvent> ev) {
    final atk = side == Side.player ? player : enemy;
    final def = side == Side.player ? enemy : player;
    final defSide = side == Side.player ? Side.enemy : Side.player;
    ev.add(BattleEvent.msg('${_label(side)} usou ${move.name}!'));
    if (rng.nextInt(100) >= move.accuracy) {
      ev.add(BattleEvent.msg('Mas errou!'));
      return;
    }
    final eff = typeMultiplier(move.type, def.type);
    var dmg = ((2 * atk.level / 5 + 2) * move.power * atk.attack / def.defense) / 50 + 2;
    if (move.type == atk.type) dmg *= 1.5;
    dmg *= eff * (0.85 + rng.nextDouble() * 0.15);
    final d = max(1, dmg.floor());
    def.hp = max(0, def.hp - d);
    ev.add(BattleEvent.hp(defSide, def.hp, def.maxHp));
    if (eff > 1) ev.add(BattleEvent.msg('É super efetivo!'));
    if (eff < 1) ev.add(BattleEvent.msg('Não é muito efetivo...'));
  }

  /// Retorna true se a rodada deve terminar.
  bool _checkEnemyFaint(List<BattleEvent> ev) {
    if (!enemy.fainted) return false;
    ev.add(BattleEvent.faint(Side.enemy));
    ev.add(BattleEvent.msg('${_label(Side.enemy)} foi derrotado!'));
    final gain = max(1, (enemy.species.xpYield * enemy.level * (isTrainer ? 1.5 : 1.0) / 7).floor());
    if (!player.fainted) _giveXp(player, gain, ev);
    final next = enemyTeam.indexWhere((c) => !c.fainted);
    if (next >= 0) {
      enemyIdx = next;
      ev.add(BattleEvent.msg('$trainerName enviou ${enemy.name}!'));
      ev.add(BattleEvent.sendOut(Side.enemy, enemy));
      return true;
    }
    over = true;
    ev.add(BattleEvent.end(BattleResult.win));
    return true;
  }

  bool _checkPlayerFaint(List<BattleEvent> ev) {
    if (!player.fainted) return false;
    ev.add(BattleEvent.faint(Side.player));
    ev.add(BattleEvent.msg('${player.name} desmaiou!'));
    if (playerTeam.any((c) => !c.fainted)) {
      ev.add(BattleEvent.needSwitch());
      return true;
    }
    over = true;
    ev.add(BattleEvent.msg('Você não tem mais criaturas aptas!'));
    ev.add(BattleEvent.end(BattleResult.lose));
    return true;
  }

  // ------------------------------------------------------------ XP / nível
  void _giveXp(Creature c, int gain, List<BattleEvent> ev) {
    ev.add(BattleEvent.msg('${c.name} ganhou $gain XP!'));
    c.xp += gain;
    while (c.level < 100 && c.xp >= Data.xpForLevel(c.level + 1)) {
      final oldMax = c.maxHp;
      c.level++;
      c.hp += c.maxHp - oldMax;
      ev.add(BattleEvent.msg('${c.name} subiu para o nível ${c.level}!'));
      for (final l in c.species.learnset) {
        if (l.level == c.level) _learn(c, l.move, ev);
      }
      final evo = c.species.evolvesTo;
      if (evo != null && c.level >= c.species.evolveLevel) {
        final before = c.name;
        final oldMax2 = c.maxHp;
        ev.add(BattleEvent.msg('O que? $before está evoluindo!'));
        c.speciesId = evo;
        c.hp += c.maxHp - oldMax2;
        ev.add(BattleEvent.msg('$before evoluiu para ${c.name}!'));
        // Aprende golpes que a nova espécie conheça neste nível ou abaixo.
        for (final l in c.species.learnset) {
          if (l.level == c.level) _learn(c, l.move, ev);
        }
      }
      ev.add(BattleEvent.levelUp(c));
    }
    ev.add(BattleEvent.xp(c.xpPercent));
  }

  void _learn(Creature c, String id, List<BattleEvent> ev) {
    if (c.moves.any((m) => m.id == id)) return;
    final m = Data.moves[id]!;
    if (c.moves.length < 4) {
      c.moves.add(MoveSlot(id, m.pp));
      ev.add(BattleEvent.msg('${c.name} aprendeu ${m.name}!'));
    } else {
      final old = c.moves.removeAt(0);
      c.moves.add(MoveSlot(id, m.pp));
      ev.add(BattleEvent.msg('${c.name} esqueceu ${old.move.name} e aprendeu ${m.name}!'));
    }
  }
}
