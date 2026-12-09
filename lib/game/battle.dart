/// Motor de batalha por turnos. Lógica pura: não depende de Flutter.
/// Cada ação devolve uma lista de [BattleEvent] que a UI reproduz em sequência.
///
/// Mecânicas: crítico, status (veneno/queimadura/paralisia/sono/congelamento),
/// estágios de atributo, precisão/evasão, prioridade, golpes múltiplos,
/// recuo/dreno, DV/EV, curvas de XP, divisão de XP e IA de troca de treinador.
library;

import 'dart:math';
import 'data.dart';
import 'models.dart';
import 'ruleset.dart';

enum Side { player, enemy }

enum BattleResult { win, lose, run, caught }

enum EvKind {
  msg,
  useMove,
  hp,
  crit,
  miss,
  statusChange,
  statChange,
  effectiveness,
  statusTick,
  statusBlock,
  lowHp,
  multiHitCount,
  recoil,
  drain,
  cry,
  faint,
  sendOut,
  shiny,
  trainerIn,
  recall,
  xp,
  levelUp,
  evolve,
  learnPrompt,
  shake,
  ballThrow,
  ballBlocked,
  ballBreak,
  caught,
  needSwitch,
  end,
}

class BattleEvent {
  final EvKind kind;
  final String text;
  final Side? side;
  final int hp;
  final int maxHp;
  final int level;
  final String species;
  final String name;
  final String sprite;
  final String anim;
  final String moveId;
  final double multiplier;
  final int value; // xp%, número de balanços ou dano/cura
  final bool ok;
  final bool self;
  final bool shiny;
  final bool drain;
  final BattleResult? result;
  final Status status;
  final StatKind? stat;
  final ElementType? moveType;

  const BattleEvent._(
    this.kind, {
    this.text = '',
    this.side,
    this.hp = 0,
    this.maxHp = 0,
    this.level = 0,
    this.species = '',
    this.name = '',
    this.sprite = '',
    this.anim = 'contact',
    this.moveId = '',
    this.multiplier = 1,
    this.value = 0,
    this.ok = false,
    this.self = false,
    this.shiny = false,
    this.drain = false,
    this.result,
    this.status = Status.none,
    this.stat,
    this.moveType,
  });

  factory BattleEvent.msg(String t) => BattleEvent._(EvKind.msg, text: t);
  factory BattleEvent.useMove(Side s, Move m) => BattleEvent._(EvKind.useMove,
      side: s,
      name: m.name,
      moveId: m.id,
      value: m.power,
      moveType: m.type,
      anim: m.anim,
      self: m.targetSelf,
      drain: m.drain > 0);
  factory BattleEvent.hp(Side s, int hp, int maxHp, {int amount = 0}) =>
      BattleEvent._(EvKind.hp, side: s, hp: hp, maxHp: maxHp, value: amount);
  factory BattleEvent.crit(Side s) => BattleEvent._(EvKind.crit, side: s);
  factory BattleEvent.miss(Side s, {bool avoided = true}) =>
      BattleEvent._(EvKind.miss, side: s, ok: avoided);
  factory BattleEvent.statusChange(Side s, Status status) =>
      BattleEvent._(EvKind.statusChange, side: s, status: status);
  factory BattleEvent.statChange(Side s, StatKind stat, int delta) =>
      BattleEvent._(EvKind.statChange, side: s, stat: stat, value: delta);
  factory BattleEvent.effectiveness(Side s, double mult) =>
      BattleEvent._(EvKind.effectiveness,
          side: s, multiplier: mult, value: (mult * 100).round());
  factory BattleEvent.statusTick(Side s, Status status, int damage) =>
      BattleEvent._(EvKind.statusTick, side: s, status: status, value: damage);
  factory BattleEvent.statusBlock(Side s, Status status) =>
      BattleEvent._(EvKind.statusBlock, side: s, status: status);
  factory BattleEvent.lowHp(Side s, int hp, int maxHp) =>
      BattleEvent._(EvKind.lowHp, side: s, hp: hp, maxHp: maxHp);
  factory BattleEvent.multiHitCount(int hits) =>
      BattleEvent._(EvKind.multiHitCount, value: hits);
  factory BattleEvent.recoil(Side s, int damage) =>
      BattleEvent._(EvKind.recoil, side: s, value: damage);
  factory BattleEvent.drain(Side s, int heal) =>
      BattleEvent._(EvKind.drain, side: s, value: heal);
  factory BattleEvent.cry(Side s, String species) =>
      BattleEvent._(EvKind.cry, side: s, species: species);
  factory BattleEvent.faint(Side s, [String species = '']) =>
      BattleEvent._(EvKind.faint, side: s, species: species);
  factory BattleEvent.sendOut(Side s, Creature c) =>
      BattleEvent._(EvKind.sendOut,
          side: s,
          hp: c.hp,
          maxHp: c.maxHp,
          level: c.level,
          species: c.speciesId,
          name: c.name,
          value: c.xpPercent,
          status: c.status,
          shiny: c.shiny);
  factory BattleEvent.shiny() => const BattleEvent._(EvKind.shiny);
  factory BattleEvent.trainerIn(String sprite) =>
      BattleEvent._(EvKind.trainerIn, sprite: sprite);
  factory BattleEvent.recall(Side s) => BattleEvent._(EvKind.recall, side: s);
  factory BattleEvent.xp(int pct) => BattleEvent._(EvKind.xp, value: pct);
  factory BattleEvent.levelUp(Creature c) => BattleEvent._(EvKind.levelUp,
      side: Side.player,
      hp: c.hp,
      maxHp: c.maxHp,
      level: c.level,
      species: c.speciesId,
      name: c.name,
      value: c.xpPercent,
      status: c.status);
  factory BattleEvent.evolve(Creature c) => BattleEvent._(EvKind.evolve,
      side: Side.player,
      hp: c.hp,
      maxHp: c.maxHp,
      level: c.level,
      species: c.speciesId,
      name: c.name,
      value: c.xpPercent,
      status: c.status);
  factory BattleEvent.learnPrompt(Creature c, Move m) =>
      BattleEvent._(EvKind.learnPrompt,
          side: Side.player,
          name: c.name,
          moveId: m.id,
          level: c.level,
          text: m.name,
          species: c.speciesId);
  factory BattleEvent.shake(int n, bool caught) =>
      BattleEvent._(EvKind.shake, value: n, ok: caught);
  factory BattleEvent.ballThrow() => const BattleEvent._(EvKind.ballThrow);
  factory BattleEvent.ballBlocked() => const BattleEvent._(EvKind.ballBlocked);
  factory BattleEvent.ballBreak() => const BattleEvent._(EvKind.ballBreak);
  factory BattleEvent.caught() => const BattleEvent._(EvKind.caught);
  factory BattleEvent.needSwitch() => const BattleEvent._(EvKind.needSwitch);
  factory BattleEvent.end(BattleResult r) =>
      BattleEvent._(EvKind.end, result: r);
}

class Battle {
  final List<Creature> playerTeam;
  final List<Creature> enemyTeam;
  final GameState state;
  final bool isTrainer;
  final String trainerName;
  final String trainerSprite;
  final bool rareWild;
  final String battleBg;

  /// Clima no início da batalha (`none`, `rain`, `snow`).
  final String battleWeather;

  /// Fase do dia no início da batalha (`dawn`, `day`, `dusk`, `night`).
  final String battleDayPhase;

  final Random rng;

  /// Regras de atributos/categoria/crítico (padrão Gen 1 para compatibilidade;
  /// o jogo passa `gen3Ruleset` explicitamente).
  final Ruleset ruleset;

  int playerIdx = 0;
  int enemyIdx = 0;
  bool over = false;
  int _runAttempts = 0;
  Creature? captured;

  /// Última esfera usada (para a UI escolher a arte certa).
  String ballUsed = 'ball';

  final Map<Side, Map<StatKind, int>> _stages = {
    Side.player: {for (final k in StatKind.values) k: 0},
    Side.enemy: {for (final k in StatKind.values) k: 0},
  };

  /// Turnos restantes de confusão (volátil; zera ao trocar de criatura).
  final Map<Side, int> _confusion = {Side.player: 0, Side.enemy: 0};

  /// Contador de dano do toxic (1/16, 2/16...). Zera ao trocar.
  final Map<Side, int> _toxic = {Side.player: 0, Side.enemy: 0};

  /// Criaturas do jogador que participaram (dividem o XP).
  final Set<Creature> _participants = {};

  /// Aprendizados aguardando o jogador escolher qual golpe esquecer.
  final List<({Creature creature, String moveId})> _pendingLearns = [];

  bool get hasPendingLearn => _pendingLearns.isNotEmpty;
  Creature? get pendingLearnCreature =>
      _pendingLearns.isEmpty ? null : _pendingLearns.first.creature;
  Move? get pendingLearnMove {
    if (_pendingLearns.isEmpty) return null;
    return Data.moves[_pendingLearns.first.moveId];
  }

  List<MoveSlot> get pendingLearnMoves =>
      List.unmodifiable(pendingLearnCreature?.moves ?? const <MoveSlot>[]);

  /// Resolve o aprendizado pendente. [index] < 0 descarta o golpe novo.
  String resolveForget(int index) {
    if (_pendingLearns.isEmpty) return '';
    final pending = _pendingLearns.removeAt(0);
    final c = pending.creature;
    final m = Data.moves[pending.moveId]!;
    if (index < 0 || c.moves.isEmpty) {
      return '${c.name} não aprendeu ${m.name}.';
    }
    final old = c.moves.removeAt(index.clamp(0, c.moves.length - 1));
    c.moves.add(MoveSlot(pending.moveId, m.pp));
    return '${c.name} esqueceu ${old.move.name} e aprendeu ${m.name}!';
  }

  Battle({
    required this.playerTeam,
    required this.enemyTeam,
    required this.state,
    this.isTrainer = false,
    this.trainerName = '',
    this.trainerSprite = '',
    this.rareWild = false,
    this.battleBg = 'grass',
    this.battleWeather = 'none',
    this.battleDayPhase = 'day',
    this.ruleset = gen1Ruleset,
    Random? rng,
  }) : rng = rng ?? Random() {
    final i = playerTeam.indexWhere((c) => !c.fainted);
    playerIdx = i < 0 ? 0 : i;
    _participants.add(playerTeam[playerIdx]);
  }

  /// Um novo inimigo em campo zera a divisão de XP: só quem está lutando
  /// contra ELE participa (antes, todos que já lutaram na batalha dividiam).
  void _resetParticipants() {
    _participants
      ..clear()
      ..add(player);
  }

  Creature get player => playerTeam[playerIdx];
  Creature get enemy => enemyTeam[enemyIdx];

  Creature _creature(Side s) => s == Side.player ? player : enemy;

  String _label(Side s) => s == Side.player
      ? player.name
      : (isTrainer ? enemy.name : '${enemy.name} selvagem');

  // ------------------------------------------------------------ estágios
  int stage(Side s, StatKind k) => _stages[s]![k]!;

  /// Turnos restantes de confusão do lado (0 = lúcido).
  int confusionTurns(Side side) => _confusion[side]!;

  /// Multiplicador clássico dos estágios: -6..+6.
  double _stageMul(int s) => s >= 0 ? (2 + s) / 2 : 2 / (2 - s);

  void _resetStages(Side s) {
    for (final k in StatKind.values) {
      _stages[s]![k] = 0;
    }
    _confusion[s] = 0;
    _toxic[s] = 0;
  }

  int _effectiveSpeed(Side s) {
    final c = _creature(s);
    var spd = _applyBadge(ruleset.speed(c), s, StatKind.speed) *
        _stageMul(stage(s, StatKind.speed));
    if (c.status == Status.paralysis) spd *= 0.25;
    return max(1, spd.round());
  }

  /// Bônus de insígnia da Geração 1: ×1,125 (9/8) no atributo indicado.
  ///
  /// No Red, Boulder sobe Ataque, Thunder Defesa, Soul Velocidade e
  /// Marsh/Volcano o Especial. O bônus não acumula entre insígnias.
  bool _badgeBoosts(Side side, StatKind kind) {
    if (side != Side.player) return false;
    return switch (kind) {
      StatKind.attack => state.hasBadge(0),
      StatKind.defense => state.hasBadge(2),
      StatKind.speed => state.hasBadge(4),
      StatKind.special => state.hasBadge(5) || state.hasBadge(6),
      _ => false,
    };
  }

  int _applyBadge(int value, Side side, StatKind kind) =>
      _badgeBoosts(side, kind) ? value * 9 ~/ 8 : value;

  bool get _gen3 => ruleset.kind == RulesetKind.gen3;

  Ability? _ability(Creature c) {
    if (!_gen3) return null;
    final id = c.species.ability;
    if (id.isEmpty) return null;
    return Data.abilities[id];
  }

  void _onSwitchIn(Side side, List<BattleEvent> ev) {
    final c = _creature(side);
    final ability = _ability(c);
    if (ability?.kind != 'intimidate') return;
    final targetSide = side == Side.player ? Side.enemy : Side.player;
    final target = _creature(targetSide);
    if (target.fainted) return;
    final cur = stage(targetSide, StatKind.attack);
    final next = (cur - 1).clamp(-6, 6);
    if (next == cur) return;
    _stages[targetSide]![StatKind.attack] = next;
    ev.add(BattleEvent.statChange(targetSide, StatKind.attack, -1));
    ev.add(BattleEvent.msg(
        '${ability!.name} de ${_label(side)} baixou o Ataque de ${_label(targetSide)}!'));
  }

  // ------------------------------------------------------------ início
  List<BattleEvent> start() {
    final ev = <BattleEvent>[];
    if (isTrainer) {
      ev.add(BattleEvent.trainerIn(trainerSprite));
      ev.add(BattleEvent.msg('$trainerName quer lutar!'));
      ev.add(BattleEvent.msg('$trainerName enviou ${enemy.name}!'));
      ev.add(BattleEvent.sendOut(Side.enemy, enemy));
      _onSwitchIn(Side.enemy, ev);
    } else {
      // No Red, o selvagem aparece (com cry) antes do texto de entrada.
      ev.add(BattleEvent.sendOut(Side.enemy, enemy));
      _onSwitchIn(Side.enemy, ev);
      if (rareWild) ev.add(BattleEvent.msg('CRIATURA RARA!'));
      if (enemy.shiny) {
        ev.add(BattleEvent.shiny());
        ev.add(BattleEvent.msg('CRIATURA BRILHANTE!'));
      }
      ev.add(BattleEvent.msg('Um ${enemy.name} selvagem apareceu!'));
    }
    ev.add(BattleEvent.msg('Vai, ${player.name}!'));
    ev.add(BattleEvent.sendOut(Side.player, player));
    _onSwitchIn(Side.player, ev);
    return ev;
  }

  // ------------------------------------------------------------ ações
  /// [moveIdx] == -1 usa "Esforço" (sem PP).
  List<BattleEvent> fight(int moveIdx) {
    if (over) return [BattleEvent.msg('A batalha já terminou.')];
    Move move;
    if (moveIdx < 0 || moveIdx >= player.moves.length) {
      move = Data.struggle;
    } else {
      final slot = player.moves[moveIdx];
      if (slot.pp > 0) slot.pp--;
      move = slot.move;
    }
    final ev = <BattleEvent>[];
    _round(ev, move);
    return ev;
  }

  List<BattleEvent> usePotion(int idx, [String itemId = 'potion']) =>
      useMedicine(idx, itemId);

  /// Usa um item de medicina (cura, status ou revive) em [idx].
  List<BattleEvent> useMedicine(int idx, String itemId) {
    final item = Data.items[itemId];
    final name = item?.name ?? 'Item';
    if (state.itemCount(itemId) <= 0) {
      return [BattleEvent.msg('Você não tem $name!')];
    }
    final c = playerTeam[idx];
    final kind = item?.effect['kind'] as String? ?? 'heal';
    final ev = <BattleEvent>[];
    var used = false;

    switch (kind) {
      case 'heal':
        {
          final cure = item?.effect['cureStatus'] == true;
          if (!c.fainted &&
              (c.hp < c.maxHp || (cure && c.status != Status.none))) {
            final amount = item?.effectInt('amount', 20) ?? 20;
            c.hp = min(c.maxHp, c.hp + amount);
            final cured = cure && c.status != Status.none;
            if (cured) {
              c.status = Status.none;
              c.sleepTurns = 0;
              if (idx == playerIdx) _toxic[Side.player] = 0;
            }
            ev.add(BattleEvent.msg('Você usou $name em ${c.name}!'));
            if (idx == playerIdx) {
              ev.add(BattleEvent.hp(Side.player, c.hp, c.maxHp));
              if (cured) {
                ev.add(BattleEvent.statusChange(Side.player, Status.none));
              }
            }
            used = true;
          }
        }
      case 'status':
        {
          final curesAll = item?.effect['curesAll'] == true;
          final cures = (item?.effect['cures'] as List?)?.cast<String>() ??
              const <String>[];
          final s = c.status;
          if (!c.fainted &&
              s != Status.none &&
              (curesAll || cures.any((name) => _statusMatches(name, s)))) {
            c.status = Status.none;
            c.sleepTurns = 0;
            if (idx == playerIdx) _toxic[Side.player] = 0;
            ev.add(BattleEvent.msg('Você usou $name em ${c.name}!'));
            ev.add(BattleEvent.msg('${c.name} ficou curado!'));
            if (idx == playerIdx) {
              ev.add(BattleEvent.statusChange(Side.player, Status.none));
            }
            used = true;
          }
        }
      case 'revive':
        {
          if (c.fainted) {
            final frac = (item?.effect['fraction'] as num?)?.toDouble() ?? 0.5;
            c.hp = frac >= 1 ? c.maxHp : max(1, (c.maxHp * frac).round());
            c.status = Status.none;
            c.sleepTurns = 0;
            if (idx == playerIdx) _toxic[Side.player] = 0;
            ev.add(BattleEvent.msg('Você usou $name em ${c.name}!'));
            ev.add(BattleEvent.msg('${c.name} foi revivido!'));
            if (idx == playerIdx) {
              ev.add(BattleEvent.hp(Side.player, c.hp, c.maxHp));
            }
            used = true;
          }
        }
    }

    if (!used) return [BattleEvent.msg('Não terá efeito.')];
    state.useItem(itemId);
    _round(ev, null);
    return ev;
  }

  List<BattleEvent> useBall([String ballId = 'ball']) {
    final item = Data.items[ballId];
    final name = item?.name ?? 'Esfera';
    if (state.itemCount(ballId) <= 0) {
      return [BattleEvent.msg('Você não tem $name!')];
    }
    ballUsed = ballId;
    if (isTrainer) {
      // Red: a esfera é gasta, o treinador a desvia e o turno passa.
      state.useItem(ballId);
      final ev = <BattleEvent>[
        BattleEvent.ballThrow(),
        BattleEvent.ballBlocked(),
        BattleEvent.msg('O treinador bloqueou a $name!'),
        BattleEvent.msg('Não seja um ladrão!'),
      ];
      _round(ev, null);
      return ev;
    }
    state.useItem(ballId);
    final ev = <BattleEvent>[
      BattleEvent.msg('Você lançou uma $name!'),
      BattleEvent.ballThrow(),
    ];
    final e = enemy;
    // O divisor da esfera vem dos dados (12/8/6; 1 = Mestra).
    final factor = max(1, item?.effectInt('ballFactor', 12) ?? 12);
    final guaranteed = item?.effect['guaranteed'] == true;
    final bool caught;
    final int shakes;
    if (guaranteed) {
      caught = true;
      shakes = 3;
    } else if (_gen3) {
      final result = _captureGen3(e, factor);
      caught = result.caught;
      shakes = result.shakes;
    } else {
      final statusBonus = switch (e.status) {
        Status.sleep || Status.freeze => 25,
        Status.poison || Status.toxic || Status.paralysis || Status.burn => 12,
        Status.none => 0,
      };
      final r1 = rng.nextInt(256);
      final f =
          (((e.maxHp * 255) ~/ factor) ~/ max(1, e.hp ~/ 4)).clamp(1, 255);
      caught = r1 < statusBonus ||
          (r1 - statusBonus <= e.captureRate && rng.nextInt(256) <= f);
      shakes = caught ? 3 : _captureShakes(e, f);
    }
    ev.add(BattleEvent.shake(shakes, caught));
    if (caught) {
      ev.add(BattleEvent.caught());
      ev.add(BattleEvent.msg('${e.name} foi capturado!'));
      captured = e;
      over = true;
      ev.add(BattleEvent.end(BattleResult.caught));
    } else {
      ev.add(BattleEvent.ballBreak());
      ev.add(BattleEvent.msg('Ah não! ${e.name} escapou!'));
      _round(ev, null);
    }
    return ev;
  }

  /// Captura da Geração 3: bônus de esfera/status e 4 checagens de 0..65535.
  ({bool caught, int shakes}) _captureGen3(Creature e, int factor) {
    final maxHp = max(1, e.maxHp);
    final hp = e.hp.clamp(0, maxHp);
    final ballBonus = 12 / factor;
    var a = (((3 * maxHp - 2 * hp) * e.captureRate * ballBonus) / (3 * maxHp))
        .floor();
    final statusBonus = switch (e.status) {
      Status.sleep || Status.freeze => 2.0,
      Status.poison || Status.toxic || Status.burn || Status.paralysis => 1.5,
      Status.none => 1.0,
    };
    a = (a * statusBonus).floor();
    if (a >= 255) return (caught: true, shakes: 3);
    a = max(1, a);
    final b = (65536 / pow(255 / a, 0.25)).floor();
    var shakes = 0;
    for (var i = 0; i < 4; i++) {
      if (rng.nextInt(65536) >= b) break;
      shakes++;
    }
    final caught = shakes == 4;
    return (caught: caught, shakes: caught ? 3 : shakes);
  }

  /// Número de balanços da esfera quando a captura falha (Geração 1).
  int _captureShakes(Creature e, int f) {
    final d = (e.captureRate * 100) ~/ 255;
    if (d >= 256) return 3;
    final s = switch (e.status) {
      Status.sleep || Status.freeze => 10,
      Status.poison || Status.toxic || Status.paralysis || Status.burn => 5,
      Status.none => 0,
    };
    final x = (d * f) ~/ 255 + s;
    if (x < 10) return 0;
    if (x < 30) return 1;
    if (x < 70) return 2;
    return 3;
  }

  List<BattleEvent> switchTo(int idx) {
    final ev = <BattleEvent>[
      BattleEvent.recall(Side.player),
      BattleEvent.msg('Volta, ${player.name}!'),
    ];
    _resetStages(Side.player);
    playerIdx = idx;
    _participants.add(player);
    ev.add(BattleEvent.msg('Vai, ${player.name}!'));
    ev.add(BattleEvent.sendOut(Side.player, player));
    _onSwitchIn(Side.player, ev);
    _round(ev, null);
    return ev;
  }

  /// Troca obrigatória após desmaio (o inimigo não ataca).
  List<BattleEvent> forceSwitch(int idx) {
    _resetStages(Side.player);
    playerIdx = idx;
    _participants.add(player);
    final ev = [
      BattleEvent.msg('Vai, ${player.name}!'),
      BattleEvent.sendOut(Side.player, player),
    ];
    _onSwitchIn(Side.player, ev);
    return ev;
  }

  List<BattleEvent> run() {
    if (isTrainer) {
      return [BattleEvent.msg('Não dá para fugir de um treinador!')];
    }
    _runAttempts++;
    final ps = _effectiveSpeed(Side.player);
    final es = _effectiveSpeed(Side.enemy);
    // Fórmula de fuga da Geração 1.
    var escaped = ps >= es;
    if (!escaped) {
      final denom = max(1, (es ~/ 4) % 256);
      final f = ps * 32 ~/ denom + 30 * _runAttempts;
      escaped = f > 255 || rng.nextInt(256) < f;
    }
    if (escaped) {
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
    if (over) return;

    final switchIdx = _maybeEnemySwitch();
    if (switchIdx != null) {
      _enemySwitch(switchIdx, ev);
      if (pMove != null) {
        _act(Side.player, pMove, ev);
        if (_resolveFaints(ev)) return;
      }
      if (!over) _endOfRound(ev);
      return;
    }

    final eMove = _pickEnemyMove();
    if (pMove == null) {
      _act(Side.enemy, eMove, ev);
      if (_resolveFaints(ev)) return;
      if (!over) _endOfRound(ev);
      return;
    }

    final playerFirst = _goesFirst(pMove, eMove);
    if (playerFirst) {
      _act(Side.player, pMove, ev);
      if (_resolveFaints(ev)) return;
      _act(Side.enemy, eMove, ev);
      if (_resolveFaints(ev)) return;
    } else {
      _act(Side.enemy, eMove, ev);
      if (_resolveFaints(ev)) return;
      _act(Side.player, pMove, ev);
      if (_resolveFaints(ev)) return;
    }
    if (!over) _endOfRound(ev);
  }

  bool _goesFirst(Move pMove, Move eMove) {
    if (pMove.priority != eMove.priority) {
      return pMove.priority > eMove.priority;
    }
    final ps = _effectiveSpeed(Side.player);
    final es = _effectiveSpeed(Side.enemy);
    if (ps != es) return ps > es;
    return rng.nextBool();
  }

  Move _pickEnemyMove() {
    final slots = enemy.moves.where((m) => m.pp > 0).toList();
    if (slots.isEmpty) return Data.struggle;
    Move scoreOf(MoveSlot slot) => slot.move;
    final chosen = <Move>[];
    for (final s in slots) {
      chosen.add(scoreOf(s));
    }
    double score(Move m) {
      final eff = typeMultiplierAgainst(m.type, player.types);
      var v = (m.power == 0 ? 20 : m.power) * eff;
      if (m.inflicts != null && player.status == Status.none) v += 35;
      if (m.stat != null) v += 18;
      v += m.priority * 8;
      if (m.power == 0 && m.inflicts == null && m.stat == null) v -= 40;
      return v;
    }

    if (rng.nextDouble() < 0.65) {
      chosen.sort((a, b) => score(b).compareTo(score(a)));
      return chosen.first;
    }
    return chosen[rng.nextInt(chosen.length)];
  }

  // ------------------------------------------------------------ IA de troca
  int? _maybeEnemySwitch() {
    if (!isTrainer || enemy.fainted) return null;
    final bench = <int>[];
    for (var i = 0; i < enemyTeam.length; i++) {
      if (i != enemyIdx && !enemyTeam[i].fainted) bench.add(i);
    }
    if (bench.isEmpty) return null;
    // Congelado/sem PP: a IA troca para não ficar travada a batalha toda.
    final trapped =
        enemy.status == Status.freeze || enemy.moves.every((m) => m.pp <= 0);
    if (!trapped && rng.nextDouble() >= 0.3) return null;

    final currentScore = _matchupScore(enemy);
    var bestIdx = -1;
    var bestScore = currentScore;
    for (final i in bench) {
      final s = _matchupScore(enemyTeam[i]);
      if (s > bestScore + 1) {
        bestScore = s;
        bestIdx = i;
      }
    }
    if (bestIdx < 0 && trapped) {
      // Mesmo sem vantagem clara, sair do congelamento é melhor que não agir.
      return bench.first;
    }
    return bestIdx < 0 ? null : bestIdx;
  }

  double _matchupScore(Creature c) {
    var best = 0.0;
    for (final m in c.moves) {
      final eff = typeMultiplierAgainst(m.move.type, player.types);
      final power = m.move.power == 0 ? 20 : m.move.power;
      final v = eff * power;
      if (v > best) best = v;
    }
    // Quanto o tipo do jogador machuca esta criatura.
    final weakness = typeMultiplierAgainst(player.type, c.types);
    return best - weakness * 45;
  }

  void _enemySwitch(int idx, List<BattleEvent> ev) {
    ev.add(BattleEvent.recall(Side.enemy));
    ev.add(BattleEvent.msg('$trainerName recolheu ${enemy.name}!'));
    enemyIdx = idx;
    _resetStages(Side.enemy);
    _resetParticipants();
    ev.add(BattleEvent.msg('$trainerName enviou ${enemy.name}!'));
    ev.add(BattleEvent.sendOut(Side.enemy, enemy));
    _onSwitchIn(Side.enemy, ev);
  }

  // ------------------------------------------------------------ ações
  void _act(Side side, Move move, List<BattleEvent> ev) {
    if (over) return;
    final atk = _creature(side);
    final defSide = side == Side.player ? Side.enemy : Side.player;
    final def = _creature(defSide);
    if (atk.fainted || def.fainted) return;
    if (!_canAct(side, ev)) return;
    if (_confusionBlocks(side, ev)) return;

    // Ordem do Red: texto "usou o golpe", depois animação/som do golpe.
    ev.add(BattleEvent.msg('${_label(side)} usou ${move.name}!'));
    ev.add(BattleEvent.useMove(side, move));

    final checksAccuracy = move.damaging || !move.targetSelf;
    if (checksAccuracy && !_hits(move, side, defSide)) {
      ev.add(BattleEvent.miss(side));
      ev.add(BattleEvent.msg('Mas errou!'));
      return;
    }

    var totalDealt = 0;
    if (move.damaging) {
      final defAbility = _ability(def);
      var eff = typeMultiplierAgainst(move.type, def.types);
      if (defAbility?.kind == 'levitate' && move.type == ElementType.ground) {
        eff = 0;
      }
      if (eff <= 0) {
        ev.add(BattleEvent.effectiveness(defSide, 0));
        ev.add(BattleEvent.msg('Não afeta ${_label(defSide)}!'));
        return;
      }
      if (defAbility?.kind == 'absorb' &&
          move.type.name == defAbility!.stringParam('type')) {
        final before = def.hp;
        final heal =
            max(1, def.maxHp ~/ max(1, defAbility.intParam('fraction', 4)));
        def.hp = min(def.maxHp, def.hp + heal);
        final gained = def.hp - before;
        if (gained > 0) {
          ev.add(BattleEvent.hp(defSide, def.hp, def.maxHp, amount: -gained));
          ev.add(BattleEvent.msg(
              '${_label(defSide)} absorveu o golpe com ${defAbility.name}!'));
        }
        ev.add(BattleEvent.effectiveness(defSide, 0));
        return;
      }
      final hits = move.multiHit
          ? move.minHits + rng.nextInt(move.maxHits - move.minHits + 1)
          : 1;
      final crit = ruleset.rollCrit(rng, atk, move);
      if (hits > 1) ev.add(BattleEvent.multiHitCount(hits));
      for (var i = 0; i < hits; i++) {
        if (def.fainted) break;
        final before = def.hp;
        final dealt = _damage(atk, def, move, crit: crit);
        def.hp = max(0, def.hp - dealt);
        totalDealt += dealt;
        _emitHp(ev, defSide, def, before, dealt);
        if (def.fainted) break;
      }
      // Um golpe de Fogo descongela o alvo na Geração 1.
      if (!def.fainted &&
          def.status == Status.freeze &&
          move.type == ElementType.fire) {
        def.status = Status.none;
        ev.add(BattleEvent.statusChange(defSide, Status.none));
        ev.add(BattleEvent.msg('${_label(defSide)} descongelou!'));
      }
      // Crítico e efetividade vêm depois da barra de HP, como no Red.
      if (crit) {
        ev.add(BattleEvent.crit(side));
        ev.add(BattleEvent.msg('Golpe crítico!'));
      }
      ev.add(BattleEvent.effectiveness(defSide, eff));

      if (!def.fainted) {
        _tryInflict(defSide, move, ev);
        _tryConfuse(defSide, move, ev);
        // Golpes como Cristal/Psico sobem o atributo de QUEM USOU (target: self);
        // antes o bônus ia para o alvo atingido.
        _applyStat(move.targetSelf ? side : defSide, move, ev);
        _tryContactStatus(defSide, move, ev);
      }
    } else {
      // Golpe de status / atributo.
      _tryInflict(defSide, move, ev);
      _tryConfuse(defSide, move, ev);
      _applyStat(move.targetSelf ? side : defSide, move, ev);
    }

    // Dreno / recuo.
    if (move.drain > 0 && totalDealt > 0 && !atk.fainted) {
      final heal = max(1, totalDealt * move.drain ~/ 100);
      final before = atk.hp;
      atk.hp = min(atk.maxHp, atk.hp + heal);
      final gained = atk.hp - before;
      if (gained > 0) {
        ev.add(BattleEvent.hp(side, atk.hp, atk.maxHp, amount: -gained));
        ev.add(BattleEvent.drain(side, gained));
        ev.add(BattleEvent.msg('${_label(side)} recuperou energia!'));
      }
    }
    if (move.recoil > 0 && totalDealt > 0 && !atk.fainted) {
      final rec = max(1, totalDealt * move.recoil ~/ 100);
      final before = atk.hp;
      atk.hp = max(0, atk.hp - rec);
      _emitHp(ev, side, atk, before, rec);
      ev.add(BattleEvent.recoil(side, rec));
      ev.add(BattleEvent.msg('${_label(side)} sofreu dano de recuo!'));
    }
  }

  /// Emite HP e, quando cruza 1/5 do máximo, o evento [EvKind.lowHp].
  void _emitHp(
      List<BattleEvent> ev, Side side, Creature c, int before, int delta) {
    ev.add(BattleEvent.hp(side, c.hp, c.maxHp, amount: delta));
    final threshold = max(1, c.maxHp ~/ 5);
    if (delta > 0 && c.hp > 0 && before > threshold && c.hp <= threshold) {
      ev.add(BattleEvent.lowHp(side, c.hp, c.maxHp));
    }
  }

  bool _canAct(Side side, List<BattleEvent> ev) {
    final c = _creature(side);
    switch (c.status) {
      case Status.sleep:
        if (c.sleepTurns > 0) c.sleepTurns--;
        if (c.sleepTurns > 0) {
          ev.add(BattleEvent.statusBlock(side, Status.sleep));
          ev.add(BattleEvent.msg('${_label(side)} está dormindo...'));
          return false;
        }
        ev.add(BattleEvent.msg('${_label(side)} acordou!'));
        c.status = Status.none;
        ev.add(BattleEvent.statusChange(side, Status.none));
        // Na Geração 1, acordar consome o turno; na Gen 3 já age.
        return _gen3;
      case Status.freeze:
        // Na Geração 1 o congelamento não termina sozinho.
        if (_gen3 && rng.nextInt(100) < 20) {
          c.status = Status.none;
          ev.add(BattleEvent.statusChange(side, Status.none));
          ev.add(BattleEvent.msg('${_label(side)} descongelou!'));
          return true;
        }
        ev.add(BattleEvent.statusBlock(side, Status.freeze));
        ev.add(BattleEvent.msg('${_label(side)} está congelado!'));
        return false;
      case Status.paralysis:
        if (rng.nextDouble() < 0.25) {
          ev.add(BattleEvent.statusBlock(side, Status.paralysis));
          ev.add(BattleEvent.msg(
              '${_label(side)} está paralisado e não conseguiu agir!'));
          return false;
        }
        return true;
      case Status.none:
      case Status.poison:
      case Status.toxic:
      case Status.burn:
        return true;
    }
  }

  bool _confusionBlocks(Side side, List<BattleEvent> ev) {
    if (!_gen3) return false;
    var turns = _confusion[side]!;
    if (turns <= 0) return false;
    turns--;
    _confusion[side] = turns;
    if (turns <= 0) {
      ev.add(BattleEvent.msg('${_label(side)} ficou lúcido!'));
      return false;
    }
    ev.add(BattleEvent.msg('${_label(side)} está confuso!'));
    if (rng.nextDouble() >= 0.5) return false;
    final c = _creature(side);
    final before = c.hp;
    final dmg = _confusionDamage(side);
    c.hp = max(0, c.hp - dmg);
    _emitHp(ev, side, c, before, dmg);
    ev.add(BattleEvent.msg('${_label(side)} bateu em si mesmo!'));
    return true;
  }

  int _confusionDamage(Side side) {
    final c = _creature(side);
    final a = _applyBadge(ruleset.attack(c), side, StatKind.attack);
    final d = _applyBadge(ruleset.defense(c), side, StatKind.defense);
    var dmg = ((2 * c.level ~/ 5 + 2) * 40 * max(1, a) ~/ max(1, d)) ~/ 50 + 2;
    dmg = dmg * ruleset.damageRoll(rng) ~/ ruleset.damageRollDivisor;
    return min(997, max(1, dmg));
  }

  bool _hits(Move move, Side atkSide, Side defSide) {
    final acc = stage(atkSide, StatKind.accuracy);
    final eva = stage(defSide, StatKind.evasion);
    final chance =
        (move.accuracy * _stageMul(acc) / _stageMul(eva)).clamp(0, 100);
    // Bug de 1/256 da Geração 1: 100% vira 255/256.
    final threshold = (chance * 255 / 100).floor();
    return rng.nextInt(256) < threshold;
  }

  /// Crítico da Geração 1: chance tirada da Velocidade-base da espécie.
  ///
  /// Normal: `base ~/ 2`. Golpe de crítico alto: `min(255, (base ~/ 2) * 8)`.
  static int critThreshold(int baseSpeed, {required bool highCrit}) {
    final normal = baseSpeed ~/ 2;
    return highCrit ? min(255, normal * 8) : normal;
  }

  /// Aplica a efetividade de tipo em sequência, truncando a cada tipo do
  /// defensor como na Geração 1 (não é o produto com um único floor no fim).
  static int applyTypeMultipliers(
      int damage, ElementType attack, List<ElementType> defenseTypes) {
    var d = damage;
    for (final t in defenseTypes) {
      d = (d * typeMultiplier(attack, t)).floor();
    }
    return d;
  }

  int _damage(Creature atk, Creature def, Move move, {required bool crit}) {
    final gen3 = ruleset.kind == RulesetKind.gen3;
    final atkSide = _sideOf(atk);
    final defSide = _sideOf(def);
    final category = ruleset.categoryOf(move);
    final special = category == MoveCategory.special;
    final aKind = special ? StatKind.special : StatKind.attack;
    final dKind = special ? StatKind.special : StatKind.defense;
    final aStage = stage(atkSide, aKind);
    final dStage = stage(defSide, dKind);

    var a = special ? ruleset.specialAttack(atk) : ruleset.attack(atk);
    var d = special ? ruleset.specialDefense(def) : ruleset.defense(def);
    final atkAbility = _ability(atk);
    final defAbility = _ability(def);
    if ((atkAbility?.kind == 'guts') && !special && atk.status != Status.none) {
      a = (a * atkAbility!.doubleParam('multiplier', 1.5)).floor();
    }
    a = _applyBadge(a, atkSide, aKind);
    d = _applyBadge(d, defSide, dKind);
    var level = atk.level;
    if (crit && !gen3) {
      // Crítico da Gen 1 dobra o nível e ignora estágios/queimadura.
      level *= 2;
    } else {
      if (!crit) {
        a = (a * _stageMul(aStage)).floor();
        d = (d * _stageMul(dStage)).floor();
        if (!special && atk.status == Status.burn) a = (a / 2).floor();
      }
    }

    var dmg =
        ((2 * level ~/ 5 + 2) * move.power * max(1, a) ~/ max(1, d)) ~/ 50 + 2;
    if ((atkAbility?.kind == 'pinchBoost') &&
        move.type.name == atkAbility!.stringParam('type') &&
        atk.hp * 3 <= atk.maxHp) {
      dmg = (dmg * atkAbility.doubleParam('multiplier', 1.5)).floor();
    }
    if (atk.types.contains(move.type)) dmg = dmg * 3 ~/ 2;
    dmg = applyTypeMultipliers(dmg, move.type, def.types);
    if ((defAbility?.kind == 'damageReduction') &&
        defAbility!.stringListParam('types').contains(move.type.name)) {
      dmg = (dmg * defAbility.doubleParam('multiplier', 0.5)).floor();
    }
    if (crit && gen3) dmg *= 2;
    final roll = ruleset.damageRoll(rng);
    dmg = dmg * roll ~/ ruleset.damageRollDivisor;
    return min(997, max(1, dmg));
  }

  Side _sideOf(Creature c) => identical(c, player) ? Side.player : Side.enemy;

  int _rollSleep() => _gen3 ? 2 + rng.nextInt(4) : 1 + rng.nextInt(7);

  void _tryInflict(Side targetSide, Move move, List<BattleEvent> ev) {
    var status = move.inflicts;
    if (!_gen3 && status == Status.toxic) status = Status.poison;
    if (status == null || move.inflictChance <= 0) return;
    final c = _creature(targetSide);
    if (c.fainted || c.status != Status.none) return;
    // Bug da Geração 1: efeito secundário não afeta alvo do mesmo tipo do golpe.
    if (move.damaging && c.types.contains(move.type)) return;
    switch (status) {
      case Status.burn when c.types.contains(ElementType.fire):
        ev.add(BattleEvent.msg('${_label(targetSide)} não pode ser queimado!'));
        return;
      case Status.freeze when c.types.contains(ElementType.ice):
        ev.add(
            BattleEvent.msg('${_label(targetSide)} não pode ser congelado!'));
        return;
      case Status.poison || Status.toxic
          when c.types.contains(ElementType.poison):
        ev.add(
            BattleEvent.msg('${_label(targetSide)} não pode ser envenenado!'));
        return;
      default:
        break;
    }
    if (rng.nextInt(100) >= move.inflictChance) return;
    c.status = status;
    if (status == Status.sleep) c.sleepTurns = _rollSleep();
    if (status == Status.toxic) _toxic[targetSide] = 0;
    ev.add(BattleEvent.statusChange(targetSide, status));
    ev.add(BattleEvent.msg('${_label(targetSide)} ficou ${status.label}!'));
  }

  void _tryConfuse(Side targetSide, Move move, List<BattleEvent> ev) {
    if (!_gen3) return;
    final c = _creature(targetSide);
    if (c.fainted || _confusion[targetSide]! > 0) return;
    for (final e in move.effects) {
      if (e.kind != 'confuse') continue;
      final chance = e.intParam('chance', 100);
      if (chance <= 0 || rng.nextInt(100) >= chance) return;
      _confusion[targetSide] = 2 + rng.nextInt(4);
      ev.add(BattleEvent.msg('${_label(targetSide)} ficou confuso!'));
      return;
    }
  }

  void _applyStat(Side targetSide, Move move, List<BattleEvent> ev) {
    final stat = move.stat;
    if (stat == null || move.statDelta == 0) return;
    final c = _creature(targetSide);
    if (c.fainted) return;
    final cur = stage(targetSide, stat);
    final next = (cur + move.statDelta).clamp(-6, 6);
    if (next == cur) {
      ev.add(BattleEvent.msg(
          '${stat.label} de ${_label(targetSide)} não pode mudar mais!'));
      return;
    }
    _stages[targetSide]![stat] = next;
    ev.add(BattleEvent.statChange(targetSide, stat, move.statDelta));
    final up = move.statDelta > 0;
    ev.add(BattleEvent.msg(
        '${stat.label} de ${_label(targetSide)} ${up ? 'aumentou' : 'diminuiu'}!'));
  }

  // ------------------------------------------------------------ fim de turno
  void _tryContactStatus(Side defSide, Move move, List<BattleEvent> ev) {
    if (!_gen3 || move.anim != 'contact') return;
    final def = _creature(defSide);
    final ability = _ability(def);
    if (ability?.kind != 'contactStatus') return;
    final atkSide = defSide == Side.player ? Side.enemy : Side.player;
    final atk = _creature(atkSide);
    if (atk.fainted || atk.status != Status.none) return;
    final name = ability!.stringParam('status');
    Status? status;
    for (final s in Status.values) {
      if (s.name == name) status = s;
    }
    if (status == null) return;
    if (status == Status.burn && atk.types.contains(ElementType.fire)) return;
    if ((status == Status.poison || status == Status.toxic) &&
        atk.types.contains(ElementType.poison)) {
      return;
    }
    if (rng.nextInt(100) >= ability.intParam('chance', 30)) return;
    atk.status = status;
    if (status == Status.sleep) atk.sleepTurns = _rollSleep();
    if (status == Status.toxic) _toxic[atkSide] = 0;
    ev.add(BattleEvent.statusChange(atkSide, status));
    ev.add(BattleEvent.msg(
        '${_label(atkSide)} ficou ${status.label} por ${ability.name}!'));
  }

  // ------------------------------------------------------------ fim de turno
  void _endOfRound(List<BattleEvent> ev) {
    for (final side in const [Side.player, Side.enemy]) {
      if (over) return;
      final c = _creature(side);
      if (c.fainted) continue;
      if (c.status != Status.toxic) _toxic[side] = 0;
      if (c.status == Status.poison ||
          c.status == Status.toxic ||
          c.status == Status.burn) {
        final int dmg;
        if (c.status == Status.toxic && _gen3) {
          _toxic[side] = min(15, _toxic[side]! + 1);
          dmg = max(1, c.maxHp * _toxic[side]! ~/ 16);
        } else {
          dmg = max(1, c.maxHp ~/ (_gen3 ? 8 : 16));
        }
        final before = c.hp;
        c.hp = max(0, c.hp - dmg);
        ev.add(BattleEvent.statusTick(side, c.status, dmg));
        ev.add(BattleEvent.msg(
            '${_label(side)} sofre com ${c.status == Status.burn ? 'a queimadura' : 'o veneno'}!'));
        _emitHp(ev, side, c, before, dmg);
        if (c.fainted) {
          _resolveFaints(ev);
          return;
        }
      }
      _maybeUseBerry(side, ev);
    }
  }

  bool _statusMatches(String target, Status status) =>
      status.name == target || (target == 'poison' && status == Status.toxic);

  void _maybeUseBerry(Side side, List<BattleEvent> ev) {
    if (!_gen3 || over) return;
    final c = _creature(side);
    if (c.fainted || c.heldItem.isEmpty) return;
    final item = Data.items[c.heldItem];
    if (item == null) return;
    final kind = item.effect['kind'];
    if (kind == 'berryHeal') {
      final threshold = (item.effect['threshold'] as num?)?.toDouble() ?? 0.5;
      if (c.hp >= c.maxHp || c.hp > c.maxHp * threshold) return;
      final fraction = item.effectInt('fraction');
      final amount =
          fraction > 0 ? max(1, c.maxHp ~/ fraction) : item.effectInt('amount');
      if (amount <= 0) return;
      final before = c.hp;
      c.hp = min(c.maxHp, c.hp + amount);
      final gained = c.hp - before;
      if (gained <= 0) return;
      c.heldItem = '';
      ev.add(BattleEvent.hp(side, c.hp, c.maxHp, amount: -gained));
      ev.add(BattleEvent.msg(
          '${_label(side)} comeu ${item.name} e recuperou $gained HP!'));
      return;
    }
    if (kind != 'berryStatus') return;
    final target = item.effect['status']?.toString() ?? '';
    if (target != 'any' && !_statusMatches(target, c.status)) return;
    if (c.status == Status.none) return;
    c.status = Status.none;
    c.sleepTurns = 0;
    _toxic[side] = 0;
    c.heldItem = '';
    ev.add(BattleEvent.statusChange(side, Status.none));
    ev.add(
        BattleEvent.msg('${_label(side)} comeu ${item.name} e se recuperou!'));
  }

  /// Resolve desmaios de qualquer lado. Retorna true se algum desmaiou.
  bool _resolveFaints(List<BattleEvent> ev) {
    if (enemy.fainted) {
      _checkEnemyFaint(ev);
      return true;
    }
    if (player.fainted) {
      _checkPlayerFaint(ev);
      return true;
    }
    return false;
  }

  void _checkEnemyFaint(List<BattleEvent> ev) {
    ev.add(BattleEvent.faint(Side.enemy, enemy.speciesId));
    ev.add(BattleEvent.msg('${_label(Side.enemy)} foi derrotado!'));
    final gain = max(
        1,
        (enemy.species.xpYield * enemy.level * (isTrainer ? 1.5 : 1.0) / 7)
            .floor());
    _awardXp(gain, ev);

    final next = enemyTeam.indexWhere((c) => !c.fainted);
    if (next >= 0) {
      enemyIdx = next;
      _resetStages(Side.enemy);
      _resetParticipants();
      ev.add(BattleEvent.msg('$trainerName enviou ${enemy.name}!'));
      ev.add(BattleEvent.sendOut(Side.enemy, enemy));
      _onSwitchIn(Side.enemy, ev);
      return;
    }
    over = true;
    ev.add(BattleEvent.end(BattleResult.win));
  }

  void _checkPlayerFaint(List<BattleEvent> ev) {
    ev.add(BattleEvent.faint(Side.player, player.speciesId));
    ev.add(BattleEvent.msg('${player.name} desmaiou!'));
    if (playerTeam.any((c) => !c.fainted)) {
      ev.add(BattleEvent.needSwitch());
      return;
    }
    over = true;
    ev.add(BattleEvent.msg('Você não tem mais criaturas aptas!'));
    ev.add(BattleEvent.end(BattleResult.lose));
  }

  // ------------------------------------------------------------ XP / nível
  void _awardXp(int gain, List<BattleEvent> ev) {
    final alive = _participants.where((c) => !c.fainted).toList();
    if (alive.isEmpty) alive.add(player);
    final share = max(1, gain ~/ alive.length);
    var remainder = gain - share * alive.length;
    for (final c in alive) {
      var g = share;
      if (remainder > 0) {
        g++;
        remainder--;
      }
      _gainEv(c);
      _giveXp(c, g, ev, active: identical(c, player));
    }
  }

  void _gainEv(Creature c) {
    // Gen 1: cada participante ganha stat exp igual às bases do derrotado.
    final sp = enemy.species;
    c.evHp = (c.evHp + sp.hp).clamp(0, 65535);
    c.evAtk = (c.evAtk + sp.atk).clamp(0, 65535);
    c.evDef = (c.evDef + sp.def).clamp(0, 65535);
    c.evSpd = (c.evSpd + sp.spd).clamp(0, 65535);
    c.evSpecial = (c.evSpecial + sp.special).clamp(0, 65535);
  }

  void _giveXp(Creature c, int gain, List<BattleEvent> ev,
      {required bool active}) {
    ev.add(BattleEvent.msg('${c.name} ganhou $gain XP!'));
    c.xp += gain;
    while (c.level < 100 && c.xp >= Data.xpForLevel(c.level + 1, c.growth)) {
      final oldMax = c.maxHp;
      c.level++;
      c.hp += c.maxHp - oldMax;
      ev.add(BattleEvent.msg('${c.name} subiu para o nível ${c.level}!'));
      // Ordem do Red: o jingle/atributos do nível vem antes do prompt de golpe.
      if (active) ev.add(BattleEvent.levelUp(c));
      if (c.level >= 100) {
        ev.add(BattleEvent.msg('${c.name} chegou ao nível máximo!'));
      }
      for (final l in c.species.learnset) {
        if (l.level == c.level) _learn(c, l.move, ev, interactive: active);
      }
      final evo = c.species.evolvesTo;
      if (evo != null &&
          c.species.evoMethod == EvoMethod.level &&
          c.level >= c.species.evolveLevel) {
        final before = c.name;
        final oldMax2 = c.maxHp;
        ev.add(BattleEvent.msg('O que? $before está evoluindo!'));
        c.speciesId = evo;
        c.hp += c.maxHp - oldMax2;
        ev.add(BattleEvent.msg('$before evoluiu para ${c.name}!'));
        for (final l in c.species.learnset) {
          if (l.level == c.level) {
            _learn(c, l.move, ev, interactive: active);
          }
        }
        // A animação de evolução é dirigida por um evento próprio, depois do
        // levelUp normal e dos golpes aprendidos na forma antiga.
        if (active) ev.add(BattleEvent.evolve(c));
      }
    }
    if (c.level >= 100) {
      c.xp = min(c.xp, Data.xpForLevel(100, c.growth));
    }
    if (active) ev.add(BattleEvent.xp(c.xpPercent));
  }

  void _learn(Creature c, String id, List<BattleEvent> ev,
      {required bool interactive}) {
    if (c.moves.any((m) => m.id == id)) return;
    final m = Data.moves[id]!;
    if (c.moves.length < 4) {
      c.moves.add(MoveSlot(id, m.pp));
      ev.add(BattleEvent.msg('${c.name} aprendeu ${m.name}!'));
      return;
    }
    if (interactive) {
      _pendingLearns.add((creature: c, moveId: id));
      ev.add(BattleEvent.learnPrompt(c, m));
      return;
    }
    // Participantes fora de campo esquecem o golpe mais fraco (status contam
    // pouco), enquanto o jogador escolhe qual esquecer na UI.
    var worst = 0;
    var worstScore = double.infinity;
    for (var i = 0; i < c.moves.length; i++) {
      final mv = c.moves[i].move;
      final score = mv.power +
          (mv.inflicts != null ? 25 : 0) +
          (mv.stat != null ? 15 : 0);
      if (score < worstScore) {
        worstScore = score.toDouble();
        worst = i;
      }
    }
    final old = c.moves.removeAt(worst);
    c.moves.add(MoveSlot(id, m.pp));
    ev.add(BattleEvent.msg(
        '${c.name} esqueceu ${old.move.name} e aprendeu ${m.name}!'));
  }
}
