/// Motor de batalha por turnos. Lógica pura: não depende de Flutter.
/// Cada ação devolve uma lista de [BattleEvent] que a UI reproduz em sequência.
///
/// Mecânicas: crítico, status (veneno/queimadura/paralisia/sono/congelamento),
/// estágios de atributo, precisão/evasão, prioridade, golpes múltiplos,
/// recuo/dreno, DV/EV, curvas de XP, divisão de XP e IA de troca de treinador.
library;

import 'dart:math';
import 'dart:ui' show Color;
import '../core/capture_gen1.dart';
import '../core/damage_gen1.dart';
import '../core/move_effect_gen1.dart';
import '../core/rng.dart';
import '../core/stat_stages.dart';
import '../core/status_gen1.dart' as core_status;
import '../core/trainer_ai_gen1.dart';
import '../core/turn_order_gen1.dart';
import '../core/type_chart.dart' as core;
import '../core/volatile_gen1.dart';
import 'data.dart';
import 'models.dart';
import 'ruleset.dart';

// Indica de quem é o lado da batalha: jogador ou inimigo.
enum Side { player, enemy }

// Resultados possíveis ao término da batalha.
enum BattleResult { win, lose, run, caught }

// Tipos de eventos enviados à tela durante a batalha.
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
  offerSwitch,
  end,
}

// Evento único que a interface reproduz em sequência.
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
    this.drain = false,
    this.result,
    this.status = Status.none,
    this.stat,
    this.moveType,
  });

  // Cria evento apenas com mensagem de texto simples.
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
  // Evento de atualização da barra de vida de um lado.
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
  // Evento de entrada de criatura em campo.
  factory BattleEvent.sendOut(Side s, Creature c) => BattleEvent._(
        EvKind.sendOut,
        side: s,
        hp: c.hp,
        maxHp: c.maxHp,
        level: c.level,
        species: c.speciesId,
        name: c.name,
        value: c.xpPercent,
        status: c.status,
      );
  factory BattleEvent.trainerIn(String sprite) =>
      BattleEvent._(EvKind.trainerIn, sprite: sprite);
  factory BattleEvent.recall(Side s) => BattleEvent._(EvKind.recall, side: s);
  factory BattleEvent.xp(int pct) => BattleEvent._(EvKind.xp, value: pct);
  factory BattleEvent.levelUp(Creature c) => BattleEvent._(
        EvKind.levelUp,
        side: Side.player,
        hp: c.hp,
        maxHp: c.maxHp,
        level: c.level,
        species: c.speciesId,
        name: c.name,
        value: c.xpPercent,
        status: c.status,
      );
  factory BattleEvent.evolve(Creature c) => BattleEvent._(
        EvKind.evolve,
        side: Side.player,
        hp: c.hp,
        maxHp: c.maxHp,
        level: c.level,
        species: c.speciesId,
        name: c.name,
        value: c.xpPercent,
        status: c.status,
      );
  // Pede ao jogador escolher golpe para esquecer.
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
  factory BattleEvent.offerSwitch() => const BattleEvent._(EvKind.offerSwitch);
  factory BattleEvent.end(BattleResult r) =>
      BattleEvent._(EvKind.end, result: r);
}

// Busca texto traduzido com fallback e substituições.
String _t(String key, String fallback, [Map<String, String> args = const {}]) =>
    Data.format(key, args, fallback);

BattleEvent _bmsg(String key, String fallback,
        [Map<String, String> args = const {}]) =>
    BattleEvent.msg(_t(key, fallback, args));

/// Adapta o [Random] legado do jogo para o [GameRng] de `lib/core`.
class _BattleGameRng implements GameRng {
  _BattleGameRng(this._random);

  final Random _random;

  @override
  int nextInt(int max) => _random.nextInt(max);

  @override
  double nextDouble() => _random.nextDouble();

  @override
  GameRng fork(int salt) =>
      throw UnsupportedError('fork não é usado no cálculo de dano');
}

// Guarda efeitos temporários que somem ao trocar de criatura.
/// Estado volátil de um lado (Reflect, Leech Seed, Disable, Substitute…).
class _Volatile {
  bool reflect = false;
  bool lightScreen = false;
  bool mist = false;
  bool focusEnergy = false;
  bool leechSeed = false;
  bool raging = false;
  String? disabledMoveId;
  int disableTurns = 0;
  int substituteHp = 0;

  /// Conversão: tipo único escolhido por um dos golpes do usuário.
  ElementType? convertedType;

  /// Transform: cópia volátil dos atributos, tipos e golpes do alvo.
  bool transformed = false;
  List<ElementType>? transformTypes;
  List<MoveSlot>? transformMoves;
  int? transformAttack;
  int? transformDefense;
  int? transformSpecial;
  int? transformSpeed;
  int? transformCritSpeed;
  String? transformName;

  bool get hasSubstitute => substituteHp > 0;

  void clear() {
    reflect = false;
    lightScreen = false;
    mist = false;
    focusEnergy = false;
    leechSeed = false;
    raging = false;
    disabledMoveId = null;
    disableTurns = 0;
    substituteHp = 0;
    convertedType = null;
    transformed = false;
    transformTypes = null;
    transformMoves = null;
    transformAttack = null;
    transformDefense = null;
    transformSpecial = null;
    transformSpeed = null;
    transformCritSpeed = null;
    transformName = null;
  }
}

// Estado do golpe que prende o alvo por vários turnos.
/// Golpe de prisão ativo (Wrap/Bind/Fire Spin/Clamp) na Gen 1.
class _Wrap {
  _Wrap({
    required this.attacker,
    required this.defender,
    required this.moveId,
    required this.turns,
    required this.damage,
  });

  final Side attacker;
  final Side defender;
  final String moveId;
  int turns;
  final int damage;
}

// Guarda golpe de dois turnos em fase de carga.
/// Estado de um golpe de dois turnos (Solar Beam, Fly, Dig…).
class _Charge {
  _Charge(this.moveId, {this.invulnerable = false});

  final String moveId;

  /// Fly/Dig deixam o usuário fora do alcance no turno de carga.
  final bool invulnerable;
}

// Motor central da batalha por turnos com estado completo.
class Battle {
  final List<Creature> playerTeam;
  final List<Creature> enemyTeam;
  final GameState state;
  final bool isTrainer;

  /// `shift` oferece troca após derrotar um treinador; `set` não oferece.
  final String battleStyle;
  final String trainerName;
  final String trainerSprite;

  /// Classe do treinador (ex.: `brock`, `lorelei`, `rival1` no Gen 1).
  final String trainerClass;

  /// Retrato nativo 56×56 da classe (vazio = usar o sprite do atlas FX).
  final String trainerPortrait;

  /// Paleta de 4 tons do retrato no modo COR (`trainer_colors.json`).
  final List<Color>? trainerPalette;

  /// Dados de IA Gen 1 da classe (`trainers.json`); vazio = heurística legada.
  final String aiRoutine;
  final int aiUses;
  final List<int> moveChoiceMods;
  final bool isSafari;

  /// Demo de captura do Velho de Viridian (`BATTLE_TYPE_OLD_MAN` do Red):
  /// Weedle nível 5, menu e POKé BOLA automáticos, sem gastar item nem
  /// adicionar a criatura à equipe/PokéDex.
  final bool isOldManTutorial;

  /// Quantidade exibida na lista fixa do Velho (`OldManItemList`).
  static const int oldManBallCount = 50;

  final String battleBg;

  final Random rng;

  /// Regras de atributos/categoria/crítico. A réplica usa Gen 1 (padrão).
  final Ruleset ruleset;

  int playerIdx = 0;
  int enemyIdx = 0;
  bool over = false;
  int _runAttempts = 0;
  Creature? captured;

  /// Estado de `TrainerAI` do Red: `null` equivale a `wAICount = $ff`.
  AiRoutine? _aiRoutine;
  int? _aiUsesLeft;
  int _aiLayer2 = 0;

  /// Última esfera usada (para a UI escolher a arte certa).
  String ballUsed = 'ball';

  /// Fatores do Jogo do Safari (isca/pedra) e taxa de captura ajustada.
  int safariBaitFactor = 0;
  int safariEscapeFactor = 0;
  int? _safariCatchRate;

  /// Taxa de captura efetiva durante o Safari (isca/pedra alteram).
  int get safariCatchRate => _safariCatchRate ?? enemy.captureRate;

  final Map<Side, Map<StatKind, int>> _stages = {
    Side.player: {for (final k in StatKind.values) k: 0},
    Side.enemy: {for (final k in StatKind.values) k: 0},
  };

  /// Estado volátil por lado (duração até a troca, como no Red).
  final Map<Side, _Volatile> _volatile = {
    Side.player: _Volatile(),
    Side.enemy: _Volatile(),
  };

  /// Golpe de dois turnos em andamento (carga; limpo na troca/desmaio).
  final Map<Side, _Charge?> _charge = {
    Side.player: null,
    Side.enemy: null,
  };

  /// Golpe repetido do Thrash/Petal Dance e turnos restantes.
  final Map<Side, String?> _thrash = {
    Side.player: null,
    Side.enemy: null,
  };
  final Map<Side, int> _thrashTurns = {Side.player: 0, Side.enemy: 0};

  /// Bide: turnos de concentração restantes e dano acumulado.
  final Map<Side, int> _bideTurns = {Side.player: 0, Side.enemy: 0};
  final Map<Side, int> _bideStored = {Side.player: 0, Side.enemy: 0};

  /// Último golpe usado por cada lado (para Mirror Move).
  final Map<Side, String?> _lastMove = {Side.player: null, Side.enemy: null};

  /// Prisão ativa (Wrap/Bind/Fire Spin/Clamp) e se ela começou nesta rodada.
  _Wrap? _wrap;
  bool _wrapJustApplied = false;

  /// Hyper Beam: o lado precisa recarregar no turno seguinte.
  final Map<Side, bool> _recharge = {Side.player: false, Side.enemy: false};

  /// Flinch (recuo): só vale se o alvo ainda não agiu nesta rodada.
  final Map<Side, bool> _flinch = {Side.player: false, Side.enemy: false};

  /// Turnos restantes de confusão (volátil; zera ao trocar de criatura).
  final Map<Side, int> _confusion = {Side.player: 0, Side.enemy: 0};

  /// Contador de dano do toxic (1/16, 2/16...). Zera ao trocar.
  final Map<Side, int> _toxic = {Side.player: 0, Side.enemy: 0};

  /// Criaturas do jogador que participaram (dividem o XP).
  final Set<Creature> _participants = {};

  /// Aprendizados aguardando o jogador escolher qual golpe esquecer.
  final List<({Creature creature, String moveId})> _pendingLearns = [];

  bool get hasPendingLearn => _pendingLearns.isNotEmpty;
  Move? get pendingLearnMove {
    if (_pendingLearns.isEmpty) return null;
    return Data.moves[_pendingLearns.first.moveId];
  }

  // Resolve escolha de qual golpe esquecer ao aprender.
  /// Resolve o aprendizado pendente. [index] < 0 descarta o golpe novo.
  String resolveForget(int index) {
    if (_pendingLearns.isEmpty) return '';
    final pending = _pendingLearns.removeAt(0);
    final c = pending.creature;
    final m = Data.moves[pending.moveId]!;
    if (index < 0 || c.moves.isEmpty) {
      return _t('battle_msg_forget_discarded', '{name} não aprendeu {move}.',
          {'name': c.name, 'move': m.name});
    }
    final old = c.moves.removeAt(index.clamp(0, c.moves.length - 1));
    c.moves.add(MoveSlot(pending.moveId, m.pp));
    return _t(
        'battle_msg_forgot_move',
        '{name} esqueceu {old} e aprendeu {new}!',
        {'name': c.name, 'old': old.move.name, 'new': m.name});
  }

  // Inicializa batalha e posiciona primeiro jogador vivo.
  Battle({
    required this.playerTeam,
    required this.enemyTeam,
    required this.state,
    this.isTrainer = false,
    this.battleStyle = 'shift',
    this.trainerName = '',
    this.trainerSprite = '',
    this.trainerClass = '',
    this.trainerPortrait = '',
    this.trainerPalette,
    this.aiRoutine = '',
    this.aiUses = 0,
    this.moveChoiceMods = const [],
    this.isSafari = false,
    this.isOldManTutorial = false,
    this.battleBg = 'grass',
    this.ruleset = gen1Ruleset,
    Random? rng,
  }) : rng = rng ?? Random() {
    if (aiRoutine.isNotEmpty) _aiRoutine = AiRoutine.fromAsm(aiRoutine);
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

  // Nome exibido do lado, com prefixo selvagem se preciso.
  String _label(Side s) {
    final name = _volatile[s]!.transformName ?? _creature(s).name;
    return s == Side.player
        ? name
        : (isTrainer
            ? name
            : _t('battle_wild_name', '{name} selvagem', {'name': name}));
  }

  /// Tipos efetivos do lado (Conversão/Transform podem sobrescrever).
  List<ElementType> typesOf(Side s) => _volatile[s]!.convertedType != null
      ? [_volatile[s]!.convertedType!]
      : (_volatile[s]!.transformTypes ?? _creature(s).types);

  // Tipo principal do lado para cálculos de golpe.
  ElementType typeOf(Side s) => typesOf(s).first;

  /// Golpes efetivos do lado (Transform copia a lista do alvo).
  List<MoveSlot> movesOf(Side s) =>
      _volatile[s]!.transformMoves ?? _creature(s).moves;

  bool isTransformed(Side s) => _volatile[s]!.transformed;
  String? convertedTypeName(Side s) => _volatile[s]!.convertedType?.name;

  // Atributos efetivos considerando Transform e regras.
  int _attackOf(Side s) =>
      _volatile[s]!.transformAttack ?? ruleset.attack(_creature(s));
  int _defenseOf(Side s) =>
      _volatile[s]!.transformDefense ?? ruleset.defense(_creature(s));
  int _specialOf(Side s) =>
      _volatile[s]!.transformSpecial ?? ruleset.specialAttack(_creature(s));
  int _speedOf(Side s) =>
      _volatile[s]!.transformSpeed ?? ruleset.speed(_creature(s));

  /// Velocidade-base usada pelo crítico (Transform copia a do alvo).
  int _critSpeedOf(Side s) =>
      _volatile[s]!.transformCritSpeed ?? _creature(s).species.spd;

  // ------------------------------------------------------------ estágios
  int stage(Side s, StatKind k) => _stages[s]![k]!;

  /// Turnos restantes de confusão do lado (0 = lúcido).
  int confusionTurns(Side side) => _confusion[side]!;

  /// Zera estágios, confusão e o contador de tóxico (usado pelo Haze).
  void _resetStages(Side s) {
    for (final k in StatKind.values) {
      _stages[s]![k] = 0;
    }
    _confusion[s] = 0;
    _toxic[s] = 0;
  }

  /// Troca/desmaio: além dos estágios, limpa Reflect, Leech Seed, Disable etc.
  void _clearVolatile(Side s) {
    _resetStages(s);
    _volatile[s]!.clear();
    _charge[s] = null;
    _thrash[s] = null;
    _thrashTurns[s] = 0;
    _bideTurns[s] = 0;
    _bideStored[s] = 0;
    _recharge[s] = false;
    _flinch[s] = false;
    if (_wrap != null && (_wrap!.attacker == s || _wrap!.defender == s)) {
      _wrap = null;
    }
  }

  bool isCharging(Side s) => _charge[s] != null;
  bool isThrashing(Side s) => _thrash[s] != null;
  bool isBiding(Side s) => _bideTurns[s]! > 0;
  int bideStored(Side s) => _bideStored[s]!;
  String? chargingMove(Side s) => _charge[s]?.moveId;

  bool hasReflect(Side s) => _volatile[s]!.reflect;
  bool hasLightScreen(Side s) => _volatile[s]!.lightScreen;
  bool hasMist(Side s) => _volatile[s]!.mist;
  bool hasFocusEnergy(Side s) => _volatile[s]!.focusEnergy;
  bool isSeeded(Side s) => _volatile[s]!.leechSeed;
  bool isRaging(Side s) => _volatile[s]!.raging;
  int substituteHp(Side s) => _volatile[s]!.substituteHp;
  String? disabledMove(Side s) => _volatile[s]!.disabledMoveId;

  /// Está preso por Wrap/Bind/Fire Spin/Clamp?
  bool isWrapped(Side s) => _wrap != null && _wrap!.defender == s;

  /// Precisa recarregar (Hyper Beam)?
  bool isRecharging(Side s) => _recharge[s]!;

  /// Contador crescente de Toxic (B-08: Leech Seed também o incrementa).
  int toxicCounter(Side s) => _toxic[s]!;

  /// Golpes do jogador para a interface (Transform troca a lista visível).
  List<MoveSlot> get playerMoves => movesOf(Side.player);

  /// Golpe do jogador desabilitado por Disable?
  bool isMoveDisabled(int index) {
    final moves = movesOf(Side.player);
    if (index < 0 || index >= moves.length) return false;
    return _volatile[Side.player]!.disabledMoveId == moves[index].move.id;
  }

  // Velocidade final com estágios, insígnia e paralisia.
  int _effectiveSpeed(Side s) {
    final spd = StatStages.apply(
      _applyBadge(_speedOf(s), s, StatKind.speed),
      stage(s, StatKind.speed),
    );
    return TurnOrderGen1.effectiveSpeed(
      spd,
      paralyzed: _creature(s).status == Status.paralysis,
    );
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

  // Aplica bônus da insígnia no atributo indicado.
  int _applyBadge(int value, Side side, StatKind kind) =>
      _badgeBoosts(side, kind) ? value * 9 ~/ 8 : value;

  // ------------------------------------------------------------ início
  // Monta eventos de abertura conforme tipo de batalha.
  List<BattleEvent> start() {
    final ev = <BattleEvent>[];
    if (isTrainer) {
      ev.add(BattleEvent.trainerIn(trainerSprite));
      ev.add(_bmsg('battle_msg_trainer_wants_fight', '{name} quer lutar!',
          {'name': trainerName}));
      ev.add(_bmsg('battle_msg_trainer_sends', '{name} enviou {creature}!',
          {'name': trainerName, 'creature': enemy.name}));
      ev.add(BattleEvent.sendOut(Side.enemy, enemy));
    } else {
      // No Red, o selvagem aparece (com cry) antes do texto de entrada.
      ev.add(BattleEvent.sendOut(Side.enemy, enemy));
      ev.add(_bmsg('battle_msg_wild_appeared', 'Um {name} selvagem apareceu!',
          {'name': enemy.name}));
      if (isSafari || isOldManTutorial) return ev;
    }
    ev.add(_bmsg('battle_msg_go', 'Vai, {name}!', {'name': player.name}));
    ev.add(BattleEvent.sendOut(Side.player, player));
    return ev;
  }

  // ------------------------------------------------------------ ações
  // Executa o golpe escolhido pelo jogador e resolve o turno.
  /// [moveIdx] == -1 usa "Esforço" (sem PP).
  List<BattleEvent> fight(int moveIdx) {
    if (over) {
      return [_bmsg('battle_msg_battle_over', 'A batalha já terminou.')];
    }
    // Wrap/Bind/Fire Spin/Clamp: nem o usuário nem o alvo escolhem golpe.
    if (_wrap != null) {
      final ev = <BattleEvent>[
        _wrap!.attacker == Side.player
            ? _bmsg('battle_msg_continues_attacking',
                '{name} continua atacando!', {'name': player.name})
            : _bmsg(
                'battle_msg_trapped_cant_move',
                '{name} está preso e não pode se mover!',
                {'name': player.name}),
      ];
      _round(ev, null);
      return ev;
    }
    // Hyper Beam: o turno seguinte é gasto recarregando.
    if (_recharge[Side.player]!) {
      _recharge[Side.player] = false;
      final ev = <BattleEvent>[
        _bmsg('battle_msg_recharge', '{name} precisa recarregar!',
            {'name': player.name}),
      ];
      _round(ev, null);
      return ev;
    }
    Move move;
    final thrash = _thrash[Side.player];
    final charging = _charge[Side.player];
    if (thrash != null) {
      // Thrash/Petal Dance continua sozinho até acabar.
      move = _moveById(thrash) ?? Data.struggle;
    } else if (charging != null) {
      // Segundo turno de um golpe de carga: não gasta PP de novo.
      move = _moveById(charging.moveId) ?? Data.struggle;
    } else if (_bideTurns[Side.player]! > 0) {
      // Bide continua sozinho até liberar a energia acumulada.
      move = _moveById('bide') ?? Data.struggle;
    } else if (_volatile[Side.player]!.raging) {
      // Rage trava o usuário no golpe até a troca.
      move = _moveById('rage') ?? Data.struggle;
    } else if (isMoveDisabled(moveIdx)) {
      return [
        _bmsg('battle_msg_cant_use_move', '{name} não pode usar esse golpe!',
            {'name': player.name})
      ];
    } else if (moveIdx < 0 || moveIdx >= playerMoves.length) {
      move = Data.struggle;
    } else {
      final slot = playerMoves[moveIdx];
      if (slot.pp > 0) slot.pp--;
      move = slot.move;
    }
    final ev = <BattleEvent>[];
    _round(ev, move);
    return ev;
  }

  Move? _moveById(String id) {
    for (final slot in playerMoves) {
      if (slot.move.id == id) return slot.move;
    }
    return Data.moves[id];
  }

  // Atalho para usar poção como item de cura.
  List<BattleEvent> usePotion(int idx, [String itemId = 'potion']) =>
      useMedicine(idx, itemId);

  /// Usa um item de medicina (cura, status ou revive) em [idx].
  List<BattleEvent> useMedicine(int idx, String itemId) {
    final item = Data.items[itemId];
    final name = item?.name ?? _t('battle_default_item', 'Item');
    if (state.itemCount(itemId) <= 0) {
      return [
        _bmsg('battle_msg_no_item', 'Você não tem {item}!', {'item': name})
      ];
    }
    final c = playerTeam[idx];
    final kind = item?.effect['kind'] as String? ?? 'heal';
    final ev = <BattleEvent>[];
    var used = false;

    // Aplica efeito do item conforme seu tipo.
    switch (kind) {
      case 'heal':
        {
          final cure = item?.effect['cureStatus'] == true ||
              item?.effect['curesAll'] == true;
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
            ev.add(_bmsg('battle_msg_used_item_on',
                'Você usou {item} em {name}!', {'item': name, 'name': c.name}));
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
            ev.add(_bmsg('battle_msg_used_item_on',
                'Você usou {item} em {name}!', {'item': name, 'name': c.name}));
            ev.add(_bmsg(
                'battle_msg_cured', '{name} ficou curado!', {'name': c.name}));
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
            ev.add(_bmsg('battle_msg_used_item_on',
                'Você usou {item} em {name}!', {'item': name, 'name': c.name}));
            ev.add(_bmsg('battle_msg_revived', '{name} foi revivido!',
                {'name': c.name}));
            if (idx == playerIdx) {
              ev.add(BattleEvent.hp(Side.player, c.hp, c.maxHp));
            }
            used = true;
          }
        }
    }

    if (!used) {
      return [_bmsg('battle_msg_no_effect_period', 'Não terá efeito.')];
    }
    state.useItem(itemId);
    _round(ev, null);
    return ev;
  }

  /// Arremesso automático do tutorial do Velho: captura garantida com
  /// `wPokeBallAnimData = $43` (3 balanços), sem consumir a esfera nem
  /// registrar o WEEDLE para o jogador (`ItemUseBall` → `.oldManCaughtMon`).
  List<BattleEvent> useOldManBall() {
    if (over) {
      return [_bmsg('battle_msg_battle_over', 'A batalha já terminou.')];
    }
    ballUsed = 'poke_ball';
    final e = enemy;
    captured = null;
    over = true;
    return [
      _bmsg('battle_msg_old_man_used_ball', 'OLD MAN usou POKé BOLA!'),
      BattleEvent.ballThrow(),
      BattleEvent.shake(3, true),
      BattleEvent.caught(),
      _bmsg('battle_msg_all_right_caught', 'Muito bem! {name} foi capturado!',
          {'name': e.name}),
      BattleEvent.end(BattleResult.caught),
    ];
  }

  // Tenta capturar criatura no Jogo do Safari.
  List<BattleEvent> useSafariBall() {
    if (over) {
      return [_bmsg('battle_msg_battle_over', 'A batalha já terminou.')];
    }
    if (state.safariBalls <= 0) {
      return [
        _bmsg(
            'battle_msg_safari_no_balls', 'Você está sem POKé BOLAS DE SAFARI!')
      ];
    }
    ballUsed = 'safari_ball';
    state.safariBalls--;
    final ev = <BattleEvent>[
      _bmsg('battle_msg_safari_threw_ball',
          'Você lançou uma POKé BOLA DE SAFARI!'),
      BattleEvent.ballThrow(),
    ];
    final e = enemy;
    final result = CaptureGen1.attempt(
      ball: BallType.ultra,
      currentHp: e.hp,
      maxHp: e.maxHp,
      catchRate: _safariCatchRate ?? e.captureRate,
      status: _captureStatus(e.status),
      rng: _BattleGameRng(rng),
    );
    final caught = result.captured;
    final shakes = result.shakes;
    ev.add(BattleEvent.shake(shakes, caught));
    if (caught) {
      ev.add(BattleEvent.caught());
      ev.add(_bmsg(
          'battle_msg_caught', '{name} foi capturado!', {'name': e.name}));
      captured = e;
      over = true;
      ev.add(BattleEvent.end(BattleResult.caught));
      return ev;
    }
    ev.add(BattleEvent.ballBreak());
    ev.add(_bmsg(
        'battle_msg_escaped', 'Ah não! {name} escapou!', {'name': e.name}));
    if (state.safariBalls <= 0) {
      ev.add(_bmsg('battle_msg_safari_out_of_balls',
          'PA: Ding-dong! Você está sem POKé BOLAS DE SAFARI!'));
      over = true;
      ev.add(BattleEvent.end(BattleResult.run));
      return ev;
    }
    _safariPostAction(ev);
    return ev;
  }

  // Isca diminui fuga e dobra a captura.
  List<BattleEvent> throwSafariBait() {
    if (over) {
      return [_bmsg('battle_msg_battle_over', 'A batalha já terminou.')];
    }
    final ev = <BattleEvent>[
      _bmsg('battle_msg_safari_threw_bait', 'Você jogou uma ISCA!'),
    ];
    _safariCatchRate = (_safariCatchRate ?? enemy.captureRate) >> 1;
    safariEscapeFactor = 0;
    safariBaitFactor = min(255, safariBaitFactor + 1 + rng.nextInt(5));
    _safariPostAction(ev);
    return ev;
  }

  // Pedra facilita captura mas deixa a criatura furiosa.
  List<BattleEvent> throwSafariRock() {
    if (over) {
      return [_bmsg('battle_msg_battle_over', 'A batalha já terminou.')];
    }
    final ev = <BattleEvent>[
      _bmsg('battle_msg_safari_threw_rock', 'Você jogou uma PEDRA!'),
    ];
    final doubled = (_safariCatchRate ?? enemy.captureRate) * 2;
    _safariCatchRate = min(255, doubled);
    safariBaitFactor = 0;
    safariEscapeFactor = min(255, safariEscapeFactor + 1 + rng.nextInt(5));
    _safariPostAction(ev);
    return ev;
  }

  // Processa efeitos da ação do Safari e fuga do selvagem.
  void _safariPostAction(List<BattleEvent> ev) {
    _safariCatchRate ??= enemy.captureRate;
    if (safariBaitFactor != 0) {
      safariBaitFactor--;
      ev.add(_bmsg('battle_msg_safari_eating',
          'O {name} selvagem está comendo!', {'name': enemy.name}));
    } else if (safariEscapeFactor != 0) {
      safariEscapeFactor--;
      if (safariEscapeFactor == 0) _safariCatchRate = enemy.captureRate;
      ev.add(_bmsg('battle_msg_safari_angry', 'O {name} selvagem está furioso!',
          {'name': enemy.name}));
    }
    // O selvagem pode fugir após cada ação no Safari (engine/battle/core.asm).
    final low = _effectiveSpeed(Side.enemy) & 0xFF;
    var escapes = low >= 128;
    if (!escapes) {
      var b = low * 2;
      if (safariBaitFactor != 0) b >>= 2;
      if (safariEscapeFactor != 0) b = min(255, b * 2);
      escapes = rng.nextInt(256) < b;
    }
    if (escapes) {
      ev.add(_bmsg('battle_msg_safari_wild_ran', 'O {name} selvagem fugiu!',
          {'name': enemy.name}));
      over = true;
      ev.add(BattleEvent.end(BattleResult.run));
    }
  }

  // Tenta capturar criatura selvagem com uma esfera.
  List<BattleEvent> useBall([String ballId = 'poke_ball']) {
    if (isSafari) return useSafariBall();
    final item = Data.items[ballId];
    final name = item?.name ?? _t('battle_default_ball', 'Poké Bola');
    if (state.itemCount(ballId) <= 0) {
      return [
        _bmsg('battle_msg_no_item', 'Você não tem {item}!', {'item': name})
      ];
    }
    ballUsed = ballId;
    if (isTrainer) {
      // Red: a esfera é gasta, o treinador a desvia e o turno passa.
      state.useItem(ballId);
      final ev = <BattleEvent>[
        BattleEvent.ballThrow(),
        BattleEvent.ballBlocked(),
        _bmsg('battle_msg_trainer_blocked_ball',
            'O treinador bloqueou a {ball}!', {'ball': name}),
        _bmsg('battle_msg_no_thief', 'Não seja um ladrão!'),
      ];
      _round(ev, null);
      return ev;
    }
    state.useItem(ballId);
    final ev = <BattleEvent>[
      _bmsg('battle_msg_threw_ball', 'Você lançou uma {ball}!', {'ball': name}),
      BattleEvent.ballThrow(),
    ];
    final e = enemy;
    final result = CaptureGen1.attempt(
      ball: _ballType(ballId),
      currentHp: e.hp,
      maxHp: e.maxHp,
      catchRate: e.captureRate,
      status: _captureStatus(e.status),
      rng: _BattleGameRng(rng),
    );
    final caught = result.captured;
    final shakes = result.shakes;
    ev.add(BattleEvent.shake(shakes, caught));
    if (caught) {
      ev.add(BattleEvent.caught());
      ev.add(_bmsg(
          'battle_msg_caught', '{name} foi capturado!', {'name': e.name}));
      captured = e;
      over = true;
      ev.add(BattleEvent.end(BattleResult.caught));
    } else {
      ev.add(BattleEvent.ballBreak());
      ev.add(_bmsg(
          'battle_msg_escaped', 'Ah não! {name} escapou!', {'name': e.name}));
      _round(ev, null);
    }
    return ev;
  }

  // Converte identificador do item para tipo de esfera.
  BallType _ballType(String ballId) =>
      switch (Data.items[ballId]?.ballKind ?? 'poke') {
        'master' => BallType.master,
        'ultra' || 'safari' => BallType.ultra,
        'great' => BallType.great,
        _ => BallType.poke,
      };

  // Traduz status do jogo para o formato de captura.
  CaptureStatus _captureStatus(Status s) => switch (s) {
        Status.sleep => CaptureStatus.sleep,
        Status.freeze => CaptureStatus.freeze,
        Status.poison || Status.toxic => CaptureStatus.poison,
        Status.paralysis => CaptureStatus.paralysis,
        Status.burn => CaptureStatus.burn,
        Status.none => CaptureStatus.none,
      };

  // Troca voluntária do jogador, limpando efeitos temporários.
  List<BattleEvent> switchTo(int idx) {
    final ev = <BattleEvent>[
      BattleEvent.recall(Side.player),
      _bmsg('battle_msg_recall', 'Volta, {name}!', {'name': player.name}),
    ];
    _clearVolatile(Side.player);
    playerIdx = idx;
    _participants.add(player);
    ev.add(_bmsg('battle_msg_go', 'Vai, {name}!', {'name': player.name}));
    ev.add(BattleEvent.sendOut(Side.player, player));
    _round(ev, null);
    return ev;
  }

  /// Troca obrigatória após desmaio (o inimigo não ataca).
  List<BattleEvent> forceSwitch(int idx) {
    _clearVolatile(Side.player);
    playerIdx = idx;
    _participants.add(player);
    final ev = [
      _bmsg('battle_msg_go', 'Vai, {name}!', {'name': player.name}),
      BattleEvent.sendOut(Side.player, player),
    ];
    return ev;
  }

  // Tenta fugir da batalha usando fórmula da Geração 1.
  List<BattleEvent> run() {
    if (isSafari) {
      over = true;
      return [
        _bmsg('battle_msg_ran_away', 'Você fugiu em segurança!'),
        BattleEvent.end(BattleResult.run),
      ];
    }
    if (isTrainer) {
      return [
        _bmsg(
            'battle_msg_cant_run_trainer', 'Não dá para fugir de um treinador!')
      ];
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
        _bmsg('battle_msg_ran_away', 'Você fugiu em segurança!'),
        BattleEvent.end(BattleResult.run),
      ];
    }
    final ev = <BattleEvent>[
      _bmsg('battle_msg_run_failed', 'Não conseguiu fugir!')
    ];
    _round(ev, null);
    return ev;
  }

  // ------------------------------------------------------------ rodada
  // Resolve a rodada: escolhe quem age primeiro e ações.
  void _round(List<BattleEvent> ev, Move? pMove) {
    if (over) return;

    // Fallback legado: a troca heurística continua acontecendo antes de tudo,
    // como antes dos dados de IA do Red.
    if (_aiRoutine == null) {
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
    }

    // Enquanto a prisão dura, ninguém escolhe golpe: só o dano do efeito.
    if (_wrap != null) {
      if (!over) _endOfRound(ev);
      return;
    }

    final eMove = _pickEnemyMove();
    if (pMove == null) {
      if (_runEnemyTurnAction(ev)) {
        if (!over) _endOfRound(ev);
        return;
      }
      _act(Side.enemy, eMove, ev);
      if (_resolveFaints(ev)) return;
      if (!over) _endOfRound(ev);
      return;
    }

    final playerFirst = _goesFirst(pMove, eMove);
    if (playerFirst) {
      _act(Side.player, pMove, ev);
      if (_resolveFaints(ev)) return;
      // Se o jogador derrubou o inimigo, a IA não age no mesmo turno.
      if (_runEnemyTurnAction(ev)) {
        if (!over) _endOfRound(ev);
        return;
      }
      _act(Side.enemy, eMove, ev);
      if (_resolveFaints(ev)) return;
    } else {
      if (_runEnemyTurnAction(ev)) {
        if (!over) _act(Side.player, pMove, ev);
        if (_resolveFaints(ev)) return;
        if (!over) _endOfRound(ev);
        return;
      }
      _act(Side.enemy, eMove, ev);
      if (_resolveFaints(ev)) return;
      _act(Side.player, pMove, ev);
      if (_resolveFaints(ev)) return;
    }
    if (!over) _endOfRound(ev);
  }

  // Usa rotina de IA do treinador; retorna se agiu.
  /// Rotina de classe (`TrainerAI`) do Red; retorna true se usou a ação.
  bool _runEnemyTurnAction(List<BattleEvent> ev) {
    final routine = _aiRoutine;
    if (routine == null || !isTrainer || over) return false;
    if (_aiUsesLeft == 0) return false;
    _aiUsesLeft ??= aiUses;
    if (_aiUsesLeft == 0) return false;

    final roll = rng.nextInt(256);
    final healthy = enemyTeam.where((c) => !c.fainted).length;
    final action = TrainerAiGen1.chooseAction(
      routine: routine,
      roll: roll,
      currentHp: enemy.hp,
      maxHp: enemy.maxHp,
      hasStatus: enemy.status != Status.none,
      healthyPartyCount: healthy,
    );
    final item = action.item;
    if (item != null) {
      _aiUsesLeft = _aiUsesLeft! - 1;
      _applyEnemyAiItem(item, ev);
      return true;
    }
    if (action.switchMon) {
      final next =
          enemyTeam.indexWhere((c) => !c.fainted && !identical(c, enemy));
      if (next >= 0) {
        _enemySwitch(next, ev);
        return true;
      }
    }
    return false;
  }

  // Executa item de cura ou status comprado pela IA.
  void _applyEnemyAiItem(AiItem item, List<BattleEvent> ev) {
    final id = switch (item) {
      AiItem.potion => 'potion',
      AiItem.superPotion => 'super_potion',
      AiItem.hyperPotion => 'hyper_potion',
      AiItem.fullHeal => 'full_heal',
      AiItem.fullRestore => 'full_restore',
      AiItem.xAttack => 'x_attack',
      AiItem.xDefend => 'x_defend',
      AiItem.xSpeed => 'x_speed',
      AiItem.guardSpec => 'guard_spec',
    };
    final name = Data.items[id]?.name ?? id;
    ev.add(_bmsg(
        'battle_msg_trainer_used_item',
        '{name} usou {item} em {creature}!',
        {'name': trainerName, 'item': name, 'creature': _label(Side.enemy)}));

    switch (item) {
      case AiItem.potion:
        _healEnemyAi(20, ev);
      case AiItem.superPotion:
        _healEnemyAi(50, ev);
      case AiItem.hyperPotion:
        _healEnemyAi(200, ev);
      case AiItem.fullHeal:
        _cureEnemyStatus(ev);
      case AiItem.fullRestore:
        _cureEnemyStatus(ev);
        final before = enemy.hp;
        enemy.hp = enemy.maxHp;
        ev.add(BattleEvent.hp(Side.enemy, enemy.hp, enemy.maxHp,
            amount: -(enemy.hp - before)));
      case AiItem.xAttack:
        _raiseEnemyAiStat(StatKind.attack, ev);
      case AiItem.xDefend:
        _raiseEnemyAiStat(StatKind.defense, ev);
      case AiItem.xSpeed:
        _raiseEnemyAiStat(StatKind.speed, ev);
      case AiItem.guardSpec:
        _volatile[Side.enemy]!.mist = true;
    }
  }

  // Cura inimigo com item da IA e emite evento.
  void _healEnemyAi(int amount, List<BattleEvent> ev) {
    final before = enemy.hp;
    enemy.hp = min(enemy.maxHp, enemy.hp + amount);
    ev.add(BattleEvent.hp(Side.enemy, enemy.hp, enemy.maxHp,
        amount: -(enemy.hp - before)));
  }

  // Remove status do inimigo e zera contador de tóxico.
  void _cureEnemyStatus(List<BattleEvent> ev) {
    if (enemy.status == Status.none) return;
    enemy.status = Status.none;
    enemy.sleepTurns = 0;
    _toxic[Side.enemy] = 0;
    ev.add(BattleEvent.statusChange(Side.enemy, Status.none));
  }

  // Sobe um estágio de atributo do inimigo pela IA.
  void _raiseEnemyAiStat(StatKind stat, List<BattleEvent> ev) {
    final cur = stage(Side.enemy, stat);
    if (cur >= 6) {
      ev.add(_bmsg(
          'battle_msg_stat_cant_change',
          '{stat} de {name} não pode mudar mais!',
          {'stat': stat.label, 'name': _label(Side.enemy)}));
      return;
    }
    _stages[Side.enemy]![stat] = cur + 1;
    ev.add(BattleEvent.statChange(Side.enemy, stat, 1));
    ev.add(_bmsg('battle_msg_stat_up', '{stat} de {name} aumentou!',
        {'stat': stat.label, 'name': _label(Side.enemy)}));
  }

  // Decide quem ataca primeiro: prioridade, depois velocidade.
  bool _goesFirst(Move pMove, Move eMove) {
    if (pMove.priority != eMove.priority) {
      return pMove.priority > eMove.priority;
    }
    final ps = _effectiveSpeed(Side.player);
    final es = _effectiveSpeed(Side.enemy);
    if (ps != es) return ps > es;
    return rng.nextBool();
  }

  // Escolhe golpe do inimigo: IA ou heurística simples.
  Move _pickEnemyMove() {
    final ev = _volatile[Side.enemy]!;
    final enemyMoves = movesOf(Side.enemy);
    final thrash = _thrash[Side.enemy];
    if (thrash != null) {
      for (final slot in enemyMoves) {
        if (slot.move.id == thrash) return slot.move;
      }
    }
    final charging = _charge[Side.enemy];
    if (charging != null) {
      for (final slot in enemyMoves) {
        if (slot.move.id == charging.moveId) return slot.move;
      }
    }
    if (_bideTurns[Side.enemy]! > 0) {
      for (final slot in enemyMoves) {
        if (slot.move.id == 'bide') return slot.move;
      }
      final bide = Data.moves['bide'];
      if (bide != null) return bide;
    }
    if (ev.raging) {
      for (final slot in enemyMoves) {
        if (slot.move.id == 'rage') return slot.move;
      }
      final rage = Data.moves['rage'];
      if (rage != null) return rage;
    }
    final ai = _aiRoutine;
    if (isTrainer && ai != null) {
      return _pickEnemyAiMove(enemyMoves, ev.disabledMoveId);
    }
    final slots = enemyMoves
        .where((m) => m.pp > 0 && m.move.id != ev.disabledMoveId)
        .toList();
    if (slots.isEmpty) return Data.struggle;
    Move scoreOf(MoveSlot slot) => slot.move;
    final chosen = <Move>[];
    for (final s in slots) {
      chosen.add(scoreOf(s));
    }
    double score(Move m) {
      final eff = typeMultiplierAgainst(m.type, typesOf(Side.player));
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

  // Monta lista de golpes e consulta IA da classe.
  Move _pickEnemyAiMove(List<MoveSlot> slots, String? disabledMoveId) {
    final aiMoves = List<AiMove?>.filled(4, null);
    int? disabledSlot;
    var hasEnabled = false;
    for (var i = 0; i < 4 && i < slots.length; i++) {
      final m = slots[i].move;
      if (m.id == disabledMoveId) {
        disabledSlot = i;
      } else {
        hasEnabled = true;
      }
      aiMoves[i] = AiMove(
        key: m.id.toUpperCase(),
        effectId: m.effectCode,
        power: m.power,
        type: core.PokemonType.values.byName(m.type.name),
      );
    }
    if (!hasEnabled) return Data.struggle;
    final defenderTypes = typesOf(Side.player)
        .map((t) => core.PokemonType.values.byName(t.name))
        .toList();
    final picked = TrainerAiGen1.chooseMoveIndex(
      moves: aiMoves,
      disabledSlot: disabledSlot,
      playerStatus: _aiPlayerStatus(),
      aiLayer2Encouragement: _aiLayer2,
      defenderTypes: defenderTypes,
      moveChoiceMods: moveChoiceMods,
      rng: _BattleGameRng(rng),
    );
    if (picked == null || picked < 0 || picked >= slots.length) {
      return Data.struggle;
    }
    return slots[picked].move;
  }

  // Converte status do jogador para formato da IA.
  core_status.StatusCondition _aiPlayerStatus() => switch (player.status) {
        Status.none => core_status.StatusCondition.none,
        Status.sleep => core_status.StatusCondition.sleep,
        Status.poison || Status.toxic => core_status.StatusCondition.poison,
        Status.burn => core_status.StatusCondition.burn,
        Status.freeze => core_status.StatusCondition.freeze,
        Status.paralysis => core_status.StatusCondition.paralysis,
      };

  // ------------------------------------------------------------ IA de troca
  // Decide se o treinador inimigo troca de criatura.
  int? _maybeEnemySwitch() {
    if (!isTrainer || enemy.fainted) return null;
    final bench = <int>[];
    for (var i = 0; i < enemyTeam.length; i++) {
      if (i != enemyIdx && !enemyTeam[i].fainted) bench.add(i);
    }
    if (bench.isEmpty) return null;
    // Congelado/sem PP: a IA troca para não ficar travada a batalha toda.
    final trapped = enemy.status == Status.freeze ||
        movesOf(Side.enemy).every((m) => m.pp <= 0);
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

  // Pontua vantagem de tipo ofensiva e defensiva da criatura.
  double _matchupScore(Creature c) {
    var best = 0.0;
    for (final m in c.moves) {
      final eff = typeMultiplierAgainst(m.move.type, typesOf(Side.player));
      final power = m.move.power == 0 ? 20 : m.move.power;
      final v = eff * power;
      if (v > best) best = v;
    }
    // Quanto o tipo do jogador machuca esta criatura.
    final weakness = typeMultiplierAgainst(typeOf(Side.player), c.types);
    return best - weakness * 45;
  }

  // Realiza troca do inimigo e zera efeitos temporários.
  void _enemySwitch(int idx, List<BattleEvent> ev) {
    ev.add(BattleEvent.recall(Side.enemy));
    ev.add(_bmsg('battle_msg_trainer_recalled', '{name} recolheu {creature}!',
        {'name': trainerName, 'creature': enemy.name}));
    enemyIdx = idx;
    _aiUsesLeft = null;
    _clearVolatile(Side.enemy);
    _resetParticipants();
    ev.add(_bmsg('battle_msg_trainer_sends', '{name} enviou {creature}!',
        {'name': trainerName, 'creature': enemy.name}));
    ev.add(BattleEvent.sendOut(Side.enemy, enemy));
  }

  // ------------------------------------------------------------ ações
  // Verifica impedimentos e executa a ação do lado.
  void _act(Side side, Move move, List<BattleEvent> ev) {
    if (over) return;
    final atk = _creature(side);
    final defSide = side == Side.player ? Side.enemy : Side.player;
    final def = _creature(defSide);
    if (atk.fainted || def.fainted) return;
    if (side == Side.enemy) _aiLayer2++;
    // O alvo de uma prisão recém-aplicada não age neste turno.
    if (_wrap != null && _wrap!.defender == side && _wrap!.attacker != side) {
      ev.add(_bmsg('battle_msg_trapped_cant_move',
          '{name} está preso e não pode se mover!', {'name': _label(side)}));
      return;
    }
    if (_flinch[side]!) {
      _flinch[side] = false;
      ev.add(
          _bmsg('battle_msg_flinch', '{name} recuou!', {'name': _label(side)}));
      return;
    }
    if (_recharge[side]!) {
      _recharge[side] = false;
      ev.add(_bmsg('battle_msg_recharge', '{name} precisa recarregar!',
          {'name': _label(side)}));
      return;
    }
    if (!_canAct(side, ev)) return;
    if (_confusionBlocks(side, ev)) return;
    _useMove(side, move, ev);
  }

  /// Executa um golpe já validado. Metronome/Mirror Move chamam de novo com o
  /// golpe sorteado/copiado, mantendo o texto "usou X!" em sequência.
  void _useMove(Side side, Move move, List<BattleEvent> ev) {
    final atk = _creature(side);
    final defSide = side == Side.player ? Side.enemy : Side.player;
    final def = _creature(defSide);
    if (over || atk.fainted || def.fainted) return;

    // Ordem do Red: texto "usou o golpe", depois animação/som do golpe.
    ev.add(_bmsg('battle_msg_used_move', '{name} usou {move}!',
        {'name': _label(side), 'move': move.name}));
    ev.add(BattleEvent.useMove(side, move));
    _lastMove[side] = move.id;

    // Golpes de dois turnos: o primeiro turno só carrega.
    final pending = _charge[side];
    if (pending != null) {
      _charge[side] = null;
    } else if (move.effectId == 'CHARGE_EFFECT' ||
        move.effectId == 'FLY_EFFECT') {
      final invulnerable = move.id == 'fly' || move.id == 'dig';
      _charge[side] = _Charge(move.id, invulnerable: invulnerable);
      ev.add(BattleEvent.msg(_chargeMessage(side, move)));
      return;
    }

    // Fly/Dig: o alvo está fora de alcance (só Swift acerta).
    final targetCharge = _charge[defSide];
    if (targetCharge != null &&
        targetCharge.invulnerable &&
        move.effectId != 'SWIFT_EFFECT') {
      ev.add(BattleEvent.miss(side));
      ev.add(_bmsg('battle_msg_missed', 'Mas errou!'));
      _jumpKickCrash(side, move, ev);
      return;
    }

    // Golpes que nunca erram pulam teste de precisão.
    final neverMiss = MoveEffectFlags.neverMisses(move.effectId ?? '');
    final checksAccuracy = (move.damaging || !move.targetSelf) && !neverMiss;
    if (checksAccuracy && !_hits(move, side, defSide)) {
      ev.add(BattleEvent.miss(side));
      ev.add(_bmsg('battle_msg_missed', 'Mas errou!'));
      _jumpKickCrash(side, move, ev);
      return;
    }

    // Efeitos voláteis (Reflect, Leech Seed, Disable, Substitute…). Os que são
    // só de status encerram o turno aqui; Rage também bate normalmente.
    if (_applyDeferred(side, defSide, move, ev)) return;

    final defVolatile = _volatile[defSide]!;
    final hadSub = defVolatile.hasSubstitute;
    var totalDealt = 0;
    if (move.damaging) {
      // Dream Eater só funciona contra alvo dormindo.
      if (move.effectId == 'DREAM_EATER_EFFECT' && def.status != Status.sleep) {
        ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
        return;
      }
      // Calcula efetividade do tipo do golpe contra alvo.
      final eff = typeMultiplierAgainst(move.type, typesOf(defSide));
      if (eff <= 0) {
        ev.add(BattleEvent.effectiveness(defSide, 0));
        ev.add(_bmsg('battle_msg_no_effect_on', 'Não afeta {name}!',
            {'name': _label(defSide)}));
        return;
      }
      // Sorteia quantidade de acertos de golpes múltiplos.
      final hits = move.multiHit
          ? move.minHits + rng.nextInt(move.maxHits - move.minHits + 1)
          : 1;
      final fixed = _hasEffect(move, 'fixedDamage');
      final ohko = _hasEffect(move, 'ohko');
      final crit = (fixed || ohko) ? false : _rollCrit(side, move);
      if (hits > 1) ev.add(BattleEvent.multiHitCount(hits));
      // Aplica cada acerto do golpe no alvo vivo.
      for (var i = 0; i < hits; i++) {
        if (def.fainted) break;
        final int dealt;
        if (ohko) {
          if (!OhkoGen1.succeeds(
            attackerSpeed: _effectiveSpeed(side),
            defenderSpeed: _effectiveSpeed(defSide),
          )) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return;
          }
          dealt = def.hp;
        } else if (fixed) {
          dealt = FixedDamageGen1.damage(
                moveKey: move.id.toUpperCase(),
                effect: move.effectId ?? '',
                attackerLevel: atk.level,
                defenderHp: def.hp,
                rng: _BattleGameRng(rng),
              ) ??
              1;
        } else {
          dealt = _damage(atk, def, move, crit: crit);
        }
        // Se o tipo zerou o dano, o Red trata o golpe como errado.
        if (dealt <= 0) {
          ev.add(BattleEvent.miss(side));
          ev.add(_bmsg('battle_msg_missed', 'Mas errou!'));
          return;
        }
        totalDealt += dealt;
        if (defVolatile.hasSubstitute) {
          // O substituto absorve o dano até quebrar.
          final absorbed = min(dealt, defVolatile.substituteHp);
          defVolatile.substituteHp -= absorbed;
          ev.add(_bmsg(
              'battle_msg_substitute_took_damage',
              'O substituto de {name} sofreu {damage} de dano!',
              {'name': _label(defSide), 'damage': '$absorbed'}));
          if (defVolatile.substituteHp <= 0) {
            ev.add(_bmsg('battle_msg_substitute_broke',
                'O substituto de {name} quebrou!', {'name': _label(defSide)}));
          }
        } else {
          final before = def.hp;
          def.hp = max(0, def.hp - dealt);
          _emitHp(ev, defSide, def, before, dealt);
          if (def.fainted) break;
        }
      }
      // Bide acumula todo o dano sofrido para devolver o dobro.
      if (_bideTurns[defSide]! > 0 && totalDealt > 0) {
        _bideStored[defSide] = _bideStored[defSide]! + totalDealt;
      }
      // Wrap/Bind/Fire Spin/Clamp prendem o alvo por 2–5 turnos; o dano dos
      // turnos seguintes repete o do primeiro golpe (Gen 1).
      if (move.effectId == 'TRAPPING_EFFECT' &&
          totalDealt > 0 &&
          !def.fainted &&
          _wrap == null) {
        _wrap = _Wrap(
          attacker: side,
          defender: defSide,
          moveId: move.id,
          turns: VolatileGen1.trapTurns(rng.nextInt(8)),
          damage: totalDealt,
        );
        _wrapJustApplied = true;
        ev.add(_bmsg('battle_msg_trapped', '{name} foi preso!',
            {'name': _label(defSide)}));
      }
      // Um golpe de Fogo descongela o alvo na Geração 1 (o substituto protege).
      if (!hadSub &&
          !def.fainted &&
          def.status == Status.freeze &&
          move.type == ElementType.fire) {
        def.status = Status.none;
        ev.add(BattleEvent.statusChange(defSide, Status.none));
        ev.add(_bmsg('battle_msg_thawed', '{name} descongelou!',
            {'name': _label(defSide)}));
      }
      // Crítico e efetividade vêm depois da barra de HP, como no Red.
      if (crit) {
        ev.add(BattleEvent.crit(side));
        ev.add(BattleEvent.msg(
            Data.string('battle_critical', 'Acertou em cheio!')));
      }
      ev.add(BattleEvent.effectiveness(defSide, eff));

      // Hyper Beam só recarrega se não derrubou o alvo (bug B-03).
      if (MoveEffectFlags.needsRecharge(move.effectId ?? '') && !def.fainted) {
        _recharge[side] = true;
      }
      // Pay Day espalha moedas (nível × 2) ao acertar.
      if (_hasEffect(move, 'payDay') && totalDealt > 0) {
        final coins = MoveEffectFlags.payDayMoney(atk.level);
        state.addMoney(coins);
        ev.add(_bmsg('battle_msg_payday', 'Moedas espalhadas! ¥{coins}',
            {'coins': '$coins'}));
      }

      if (!def.fainted) {
        // Rage sobe o Ataque de quem foi atingido.
        if (defVolatile.raging && totalDealt > 0) {
          _raiseRageAttack(defSide, ev);
        }
        // O substituto bloqueia status/atributos secundários no alvo.
        if (!hadSub) {
          _tryInflict(defSide, move, ev);
          _tryConfuse(defSide, move, ev);
          _tryFlinch(defSide, move, ev);
        }
        // Golpes como Cristal/Psico sobem o atributo de QUEM USOU (target: self);
        // antes o bônus ia para o alvo atingido.
        final statTarget = move.targetSelf ? side : defSide;
        if (!(statTarget == defSide && hadSub)) {
          _applyStat(statTarget, move, ev);
        }
      }
    } else {
      // Golpe de status / atributo (o substituto bloqueia o alvo).
      if (!hadSub) {
        _tryInflict(defSide, move, ev);
        _tryConfuse(defSide, move, ev);
      }
      final statTarget = move.targetSelf ? side : defSide;
      if (statTarget == side || !hadSub) {
        _applyStat(statTarget, move, ev);
      }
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
        ev.add(_bmsg('battle_msg_recovered_energy', '{name} recuperou energia!',
            {'name': _label(side)}));
      }
    }
    if (move.recoil > 0 && totalDealt > 0 && !atk.fainted) {
      final rec = max(1, totalDealt * move.recoil ~/ 100);
      final before = atk.hp;
      atk.hp = max(0, atk.hp - rec);
      _emitHp(ev, side, atk, before, rec);
      ev.add(BattleEvent.recoil(side, rec));
      ev.add(_bmsg('battle_msg_recoil_damage', '{name} sofreu dano de recuo!',
          {'name': _label(side)}));
    }
    // Explosion/Selfdestruct derrubam o usuário depois do dano.
    if (MoveEffectFlags.selfFaints(move.effectId ?? '') && !atk.fainted) {
      final before = atk.hp;
      atk.hp = 0;
      _emitHp(ev, side, atk, before, before);
    }
  }

  // Verifica se o golpe possui certo tipo de efeito.
  bool _hasEffect(Move move, String kind) =>
      move.effects.any((e) => e.kind == kind);

  /// Jump Kick/Hi Jump Kick que erra causa 1 de dano no usuário (Gen 1).
  void _jumpKickCrash(Side side, Move move, List<BattleEvent> ev) {
    if (!_hasEffect(move, 'jumpKick')) return;
    final c = _creature(side);
    if (c.fainted) return;
    final before = c.hp;
    c.hp = max(0, c.hp - RecoilGen1.jumpKickCrashDamage);
    _emitHp(ev, side, c, before, RecoilGen1.jumpKickCrashDamage);
    ev.add(BattleEvent.recoil(side, RecoilGen1.jumpKickCrashDamage));
    ev.add(_bmsg('battle_msg_jump_kick_crash', '{name} caiu e sofreu dano!',
        {'name': _label(side)}));
  }

  // Sorteia crítico com limiar da vel base e Focus Energy.
  bool _rollCrit(Side side, Move move) {
    final baseSpeed = _critSpeedOf(side);
    if (!_volatile[side]!.focusEnergy) {
      return rng.nextInt(256) <
          critThreshold(baseSpeed, highCrit: move.highCrit);
    }
    // Bug B-02: Focus Energy divide o limiar de crítico por 4.
    final threshold = VolatileGen1.focusEnergyCritThreshold(
      critThreshold(baseSpeed, highCrit: move.highCrit),
    );
    return rng.nextInt(256) < threshold;
  }

  // Sobe Ataque de quem está com Rage ativo.
  void _raiseRageAttack(Side side, List<BattleEvent> ev) {
    final cur = stage(side, StatKind.attack);
    if (cur >= 6) return;
    _stages[side]![StatKind.attack] = cur + 1;
    ev.add(BattleEvent.statChange(side, StatKind.attack, 1));
    ev.add(_bmsg('battle_msg_stat_up', '{stat} de {name} aumentou!',
        {'stat': StatKind.attack.label, 'name': _label(side)}));
  }

  // Trata efeitos especiais que alteram estado da batalha.
  /// Aplica os efeitos voláteis conhecidos. Devolve `true` quando o golpe é
  /// só de status e o turno termina aí (Reflect, Leech Seed, Disable…).
  bool _applyDeferred(
      Side side, Side defSide, Move move, List<BattleEvent> ev) {
    final self = _volatile[side]!;
    final target = _volatile[defSide]!;
    switch (move.effectId) {
      case 'REFLECT_EFFECT':
        if (self.reflect) {
          ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
        } else {
          self.reflect = true;
          ev.add(_bmsg('battle_msg_gained_barrier',
              '{name} ganhou uma barreira!', {'name': _label(side)}));
        }
        return true;
      case 'LIGHT_SCREEN_EFFECT':
        if (self.lightScreen) {
          ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
        } else {
          self.lightScreen = true;
          ev.add(_bmsg('battle_msg_gained_barrier',
              '{name} ganhou uma barreira!', {'name': _label(side)}));
        }
        return true;
      case 'MIST_EFFECT':
        if (self.mist) {
          ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
        } else {
          self.mist = true;
          ev.add(_bmsg('battle_msg_mist', '{name} ficou envolto em névoa!',
              {'name': _label(side)}));
        }
        return true;
      case 'FOCUS_ENERGY_EFFECT':
        if (self.focusEnergy) {
          ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
        } else {
          self.focusEnergy = true;
          ev.add(_bmsg('battle_msg_focus_energy', '{name} está ficando tenso!',
              {'name': _label(side)}));
        }
        return true;
      case 'HAZE_EFFECT':
        // Haze limpa estágios e barreiras dos dois lados.
        for (final s in const [Side.player, Side.enemy]) {
          _resetStages(s);
          final v = _volatile[s]!;
          v.reflect = false;
          v.lightScreen = false;
          v.mist = false;
          v.focusEnergy = false;
          v.leechSeed = false;
        }
        ev.add(_bmsg('battle_msg_haze', 'Todas as mudanças desapareceram!'));
        return true;
      case 'LEECH_SEED_EFFECT':
        // Semente drena vida por turno e não afeta tipo planta.
        if (target.hasSubstitute) {
          ev.add(_bmsg('battle_msg_no_effect_substitute',
              'Mas não afetou o substituto!'));
        } else if (target.leechSeed) {
          ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
        } else if (typesOf(defSide).contains(ElementType.grass)) {
          ev.add(_bmsg('battle_msg_no_effect_on', 'Não afeta {name}!',
              {'name': _label(defSide)}));
        } else {
          target.leechSeed = true;
          ev.add(_bmsg('battle_msg_seeded', '{name} foi semeado!',
              {'name': _label(defSide)}));
        }
        return true;
      case 'DISABLE_EFFECT':
        if (target.hasSubstitute) {
          ev.add(_bmsg('battle_msg_no_effect_substitute',
              'Mas não afetou o substituto!'));
        } else {
          final moves = movesOf(defSide);
          final usable = [
            for (final m in moves)
              m.pp > 0 && m.move.id != target.disabledMoveId,
          ];
          final picked = VolatileGen1.pickDisableTarget(
            usable: usable,
            roll: rng.nextInt(0x10000),
          );
          if (picked == null) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
          } else {
            target.disabledMoveId = moves[picked].move.id;
            target.disableTurns = VolatileGen1.disableTurns(rng.nextInt(7));
            ev.add(_bmsg(
                'battle_msg_move_disabled',
                '{move} de {name} foi desabilitado!',
                {'move': moves[picked].move.name, 'name': _label(defSide)}));
          }
        }
        return true;
      case 'SUBSTITUTE_EFFECT':
        // Substituto custa HP e absorve dano no lugar do dono.
        if (self.hasSubstitute) {
          ev.add(_bmsg('battle_msg_already_substitute',
              '{name} já tem um substituto!', {'name': _label(side)}));
        } else if (!VolatileGen1.canSubstitute(
            hp: _creature(side).hp, maxHp: _creature(side).maxHp)) {
          ev.add(_bmsg('battle_msg_not_enough_hp', 'Não tem HP suficiente!'));
        } else {
          final c = _creature(side);
          final cost = VolatileGen1.substituteCost(c.maxHp);
          final before = c.hp;
          c.hp = max(1, c.hp - cost);
          self.substituteHp = cost;
          _emitHp(ev, side, c, before, cost);
          ev.add(_bmsg('battle_msg_created_substitute',
              '{name} criou um substituto!', {'name': _label(side)}));
        }
        return true;
      case 'RAGE_EFFECT':
        self.raging = true;
        return false;
      case 'THRASH_PETAL_DANCE_EFFECT':
        // Trava por 3–4 turnos e depois confunde (Gen 1).
        if (_thrash[side] == null) {
          _thrash[side] = move.id;
          _thrashTurns[side] = 3 + rng.nextInt(2);
        }
        return false;
      case 'BIDE_EFFECT':
        // Bide acumula dano por dois turnos e devolve dobrado.
        {
          final waiting = _bideTurns[side]!;
          if (waiting == 0) {
            _bideTurns[side] = 2 + rng.nextInt(2);
            _bideStored[side] = 0;
            ev.add(_bmsg('battle_msg_concentrating',
                '{name} está se concentrando!', {'name': _label(side)}));
            return true;
          }
          final left = waiting - 1;
          _bideTurns[side] = left;
          if (left > 0) {
            ev.add(_bmsg('battle_msg_concentrating',
                '{name} está se concentrando!', {'name': _label(side)}));
            return true;
          }
          final dmg = _bideStored[side]! * 2;
          _bideStored[side] = 0;
          if (dmg <= 0) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return true;
          }
          final target = _creature(defSide);
          final targetVol = _volatile[defSide]!;
          ev.add(_bmsg('battle_msg_released_energy',
              '{name} liberou a energia!', {'name': _label(side)}));
          if (targetVol.hasSubstitute) {
            final absorbed = min(dmg, targetVol.substituteHp);
            targetVol.substituteHp -= absorbed;
            ev.add(_bmsg(
                'battle_msg_substitute_took_damage',
                'O substituto de {name} sofreu {damage} de dano!',
                {'name': _label(defSide), 'damage': '$absorbed'}));
            if (targetVol.substituteHp <= 0) {
              ev.add(_bmsg(
                  'battle_msg_substitute_broke',
                  'O substituto de {name} quebrou!',
                  {'name': _label(defSide)}));
            }
          } else {
            final before = target.hp;
            target.hp = max(0, target.hp - dmg);
            _emitHp(ev, defSide, target, before, dmg);
          }
          return true;
        }
      case 'METRONOME_EFFECT':
        // Metronome sorteia e executa um golpe aleatório.
        {
          final pool = [
            for (final m in Data.moves.values)
              if (m.id != 'metronome' && m.id != 'struggle') m,
          ];
          if (pool.isEmpty) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return true;
          }
          final chosen = pool[rng.nextInt(pool.length)];
          _useMove(side, chosen, ev);
          return true;
        }
      case 'MIMIC_EFFECT':
        {
          final userMoves = movesOf(side);
          final slotIdx = userMoves.indexWhere((s) => s.id == 'mimic');
          final targetMoves = movesOf(defSide);
          if (slotIdx < 0 || targetMoves.isEmpty) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return true;
          }
          final copied = targetMoves[rng.nextInt(targetMoves.length)].id;
          userMoves[slotIdx] = MoveSlot(copied, Data.moves[copied]!.pp);
          ev.add(_bmsg('battle_msg_copied_move', '{name} copiou {move}!',
              {'name': _label(side), 'move': Data.moves[copied]!.name}));
          return true;
        }
      case 'MIRROR_MOVE_EFFECT':
        {
          final last = _lastMove[defSide];
          final copied = last == null ? null : Data.moves[last];
          if (copied == null || copied.id == move.id) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return true;
          }
          _useMove(side, copied, ev);
          return true;
        }
      case 'CONVERSION_EFFECT':
        {
          final moves = movesOf(side);
          if (moves.isEmpty) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return true;
          }
          final chosen = moves[rng.nextInt(moves.length)].move.type;
          final current = typesOf(side);
          if (current.length == 1 && current.first == chosen) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return true;
          }
          self.convertedType = chosen;
          ev.add(_bmsg(
              'battle_msg_became_type',
              '{name} se tornou do tipo {type}!',
              {'name': _label(side), 'type': chosen.label}));
          return true;
        }
      case 'TRANSFORM_EFFECT':
        // Transform copia tipos, golpes e atributos do alvo.
        {
          if (self.transformed) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return true;
          }
          final original = _label(side);
          final targetTypes = typesOf(defSide).toList();
          final targetMoves = [
            for (final slot in movesOf(defSide)) MoveSlot(slot.move.id, 5),
          ];
          if (targetMoves.isEmpty) {
            ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
            return true;
          }
          final targetName =
              _volatile[defSide]!.transformName ?? _creature(defSide).name;
          self.transformed = true;
          self.transformTypes = targetTypes;
          self.transformMoves = targetMoves;
          self.transformAttack = _attackOf(defSide);
          self.transformDefense = _defenseOf(defSide);
          self.transformSpecial = _specialOf(defSide);
          self.transformSpeed = _speedOf(defSide);
          self.transformCritSpeed = _critSpeedOf(defSide);
          self.transformName = targetName;
          for (final k in StatKind.values) {
            _stages[side]![k] = stage(defSide, k);
          }
          ev.add(_bmsg(
              'battle_msg_transformed',
              '{name} se transformou em {target}!',
              {'name': original, 'target': targetName}));
          return true;
        }
      case 'HEAL_EFFECT':
        // Cura percentual; Rest também faz o usuário dormir.
        {
          final c = _creature(side);
          final amount = HealGen1.amount(
            moveKey: move.id.toUpperCase(),
            maxHp: c.maxHp,
            currentHp: c.hp,
          );
          if (amount <= 0) {
            ev.add(_bmsg('battle_msg_no_effect_ex', 'Não terá efeito!'));
            return true;
          }
          final before = c.hp;
          c.hp += amount;
          _emitHp(ev, side, c, before, -amount);
          ev.add(_bmsg('battle_msg_recovered_energy',
              '{name} recuperou energia!', {'name': _label(side)}));
          if (move.id == 'rest') {
            c.status = Status.sleep;
            c.sleepTurns = HealGen1.restSleepTurns;
            _toxic[side] = 0;
            ev.add(BattleEvent.statusChange(side, Status.sleep));
            ev.add(_bmsg(
                'battle_msg_slept', '{name} dormiu!', {'name': _label(side)}));
          }
          return true;
        }
      case 'SPLASH_EFFECT':
        ev.add(_bmsg('battle_msg_nothing_happened', 'Mas nada aconteceu!'));
        return true;
      case 'TRAPPING_EFFECT':
        // O dano e a prisão são aplicados depois do cálculo normal do golpe.
        return false;
      case 'SWITCH_AND_TELEPORT_EFFECT':
        // Teleport/Roar encerram a batalha selvagem como fuga.
        if (isTrainer) {
          ev.add(_bmsg('battle_msg_failed', 'Mas falhou!'));
          return true;
        }
        over = true;
        ev.add(switch (move.id) {
          'teleport' => _bmsg('battle_msg_teleport', '{name} desapareceu!',
              {'name': _label(side)}),
          'roar' || 'whirlwind' => _bmsg('battle_msg_blown_away',
              '{name} foi soprado para longe!', {'name': _label(defSide)}),
          _ => _bmsg('battle_msg_battle_ended', 'A batalha terminou!'),
        });
        ev.add(BattleEvent.end(BattleResult.run));
        return true;
      default:
        return false;
    }
  }

  /// Texto do turno de carga de cada golpe de dois turnos.
  String _chargeMessage(Side side, Move move) {
    final name = _label(side);
    final args = {'name': name};
    return switch (move.id) {
      'fly' => _t('battle_msg_fly', '{name} voou para o alto!', args),
      'dig' => _t('battle_msg_dig', '{name} cavou um buraco!', args),
      'solarbeam' =>
        _t('battle_msg_solarbeam', '{name} está absorvendo luz!', args),
      'skull_bash' =>
        _t('battle_msg_skull_bash', '{name} baixou a cabeça!', args),
      'sky_attack' =>
        _t('battle_msg_focus_energy', '{name} está ficando tenso!', args),
      'razor_wind' =>
        _t('battle_msg_razor_wind', '{name} fez um vendaval!', args),
      _ => _t('battle_msg_charging', '{name} está carregando!', args),
    };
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

  // Testa se o status permite a criatura agir no turno.
  bool _canAct(Side side, List<BattleEvent> ev) {
    final c = _creature(side);
    switch (c.status) {
      case Status.sleep:
        if (c.sleepTurns > 0) c.sleepTurns--;
        if (c.sleepTurns > 0) {
          ev.add(BattleEvent.statusBlock(side, Status.sleep));
          ev.add(_bmsg('battle_msg_sleeping', '{name} está dormindo...',
              {'name': _label(side)}));
          return false;
        }
        ev.add(_bmsg(
            'battle_msg_woke_up', '{name} acordou!', {'name': _label(side)}));
        c.status = Status.none;
        ev.add(BattleEvent.statusChange(side, Status.none));
        // Na Geração 1, acordar consome o turno.
        return false;
      case Status.freeze:
        // Na Geração 1 o congelamento não termina sozinho.
        ev.add(BattleEvent.statusBlock(side, Status.freeze));
        ev.add(_bmsg('battle_msg_frozen', '{name} está congelado!',
            {'name': _label(side)}));
        return false;
      case Status.paralysis:
        // Red: paralisia total quando BattleRandom < 25% (63/256).
        if (rng.nextInt(256) < 63) {
          ev.add(BattleEvent.statusBlock(side, Status.paralysis));
          ev.add(_bmsg(
              'battle_msg_paralyzed',
              '{name} está paralisado e não conseguiu agir!',
              {'name': _label(side)}));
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

  // Conta turnos de confusão e cobra dano ao agir.
  bool _confusionBlocks(Side side, List<BattleEvent> ev) {
    var turns = _confusion[side]!;
    if (turns <= 0) return false;
    turns--;
    _confusion[side] = turns;
    if (turns <= 0) {
      ev.add(_bmsg('battle_msg_snapped_out', '{name} ficou lúcido!',
          {'name': _label(side)}));
      return false;
    }
    ev.add(_bmsg(
        'battle_msg_confused', '{name} está confuso!', {'name': _label(side)}));
    if (rng.nextDouble() >= 0.5) return false;
    final c = _creature(side);
    final before = c.hp;
    final dmg = _confusionDamage(side);
    c.hp = max(0, c.hp - dmg);
    _emitHp(ev, side, c, before, dmg);
    ev.add(_bmsg('battle_msg_hurt_self', '{name} bateu em si mesmo!',
        {'name': _label(side)}));
    return true;
  }

  // Calcula dano que a criatura confusa causa em si mesma.
  int _confusionDamage(Side side) {
    final c = _creature(side);
    final a = _applyBadge(_attackOf(side), side, StatKind.attack);
    final d = _applyBadge(_defenseOf(side), side, StatKind.defense);
    var dmg = ((2 * c.level ~/ 5 + 2) * 40 * max(1, a) ~/ max(1, d)) ~/ 50 + 2;
    dmg = dmg * ruleset.damageRoll(rng) ~/ ruleset.damageRollDivisor;
    return min(997, max(1, dmg));
  }

  /// Precisão efetiva em escala 0..255, já com estágios (Red `CalcHitChance`).
  static int accuracyThreshold(
    int accuracy, {
    required int accuracyStage,
    required int evasionStage,
  }) {
    // O motor do Red guarda a precisão em escala 0..255 (100% = 255) e aplica
    // os estágios com truncamento a cada passo, mínimo 1.
    final base = ((accuracy * 255) ~/ 100).clamp(1, 255);
    return StatStages.accuracyAfterStages(
      base,
      accuracyStage,
      evasionStage,
    );
  }

  // Sorteia se o golpe acerta usando precisão e evasão.
  bool _hits(Move move, Side atkSide, Side defSide) {
    final chance = accuracyThreshold(
      move.accuracy,
      accuracyStage: stage(atkSide, StatKind.accuracy),
      evasionStage: stage(defSide, StatKind.evasion),
    );
    // Bug de 1/256 da Geração 1: 100% vira 255/256.
    return rng.nextInt(256) < chance;
  }

  /// Crítico da Geração 1: chance tirada da Velocidade-base da espécie.
  ///
  /// Normal: `base ~/ 2`. Golpe de crítico alto: `min(255, (base ~/ 2) * 8)`.
  static int critThreshold(int baseSpeed, {required bool highCrit}) {
    final normal = baseSpeed ~/ 2;
    return highCrit ? min(255, normal * 8) : normal;
  }

  // Calcula dano aplicando regras, barreiras e crítico.
  int _damage(Creature atk, Creature def, Move move, {required bool crit}) {
    final atkSide = _sideOf(atk);
    final defSide = _sideOf(def);
    final category = ruleset.categoryOf(move);
    final special = category == MoveCategory.special;
    final aKind = special ? StatKind.special : StatKind.attack;
    final dKind = special ? StatKind.special : StatKind.defense;

    var a = special ? _specialOf(atkSide) : _attackOf(atkSide);
    var d = special ? _specialOf(defSide) : _defenseOf(defSide);
    // O crítico do Red usa os stats base: não leva insígnia nem estágios.
    if (!crit) {
      a = _applyBadge(a, atkSide, aKind);
      d = _applyBadge(d, defSide, dKind);
    }

    // Dano idêntico ao motor do Red: estágios/queimadura, piso 2 e teto 999
    // antes de STAB/tipo, e sorteio 217..255 só quando o dano chega a 2.
    final result = DamageGen1.calculate(
      level: atk.level,
      power: move.power,
      attack: a,
      defense: d,
      moveType: core.PokemonType.values.byName(move.type.name),
      attackerTypes: [
        for (final t in typesOf(atkSide))
          core.PokemonType.values.byName(t.name),
      ],
      defenderTypes: [
        for (final t in typesOf(defSide))
          core.PokemonType.values.byName(t.name),
      ],
      rng: _BattleGameRng(rng),
      critical: crit,
      burned: atk.status == Status.burn,
      attackerAttackStage: stage(atkSide, aKind),
      defenderDefenseStage: stage(defSide, dKind),
    );
    var damage = result.damage;
    // Reflect/Light Screen cortam o dano pela metade; o crítico ignora as
    // barreiras na Gen 1.
    if (!crit) {
      final screen = special
          ? _volatile[defSide]!.lightScreen
          : _volatile[defSide]!.reflect;
      if (screen) damage = VolatileGen1.screenDamage(damage);
    }
    return damage;
  }

  Side _sideOf(Creature c) => identical(c, player) ? Side.player : Side.enemy;

  int _rollSleep() => 1 + rng.nextInt(7);

  // Tenta aplicar status do golpe com chance e tipo.
  void _tryInflict(Side targetSide, Move move, List<BattleEvent> ev) {
    var status = move.inflicts;
    // O JSON Gen 1 marca Toxic como veneno comum; o id do golpe desempata.
    if (status == Status.toxic ||
        MoveEffectGen1.isToxicMove(move.id.toUpperCase())) {
      status = Status.toxic;
    }
    if (status == null || move.inflictChance <= 0) return;
    final c = _creature(targetSide);
    final types = typesOf(targetSide);
    if (c.fainted || c.status != Status.none) return;
    // Bug da Geração 1: efeito secundário não afeta alvo do mesmo tipo do golpe.
    if (move.damaging && types.contains(move.type)) return;
    switch (status) {
      case Status.burn when types.contains(ElementType.fire):
        ev.add(_bmsg('battle_msg_cant_burn', '{name} não pode ser queimado!',
            {'name': _label(targetSide)}));
        return;
      case Status.freeze when types.contains(ElementType.ice):
        ev.add(_bmsg('battle_msg_cant_freeze', '{name} não pode ser congelado!',
            {'name': _label(targetSide)}));
        return;
      case Status.poison || Status.toxic
          when types.contains(ElementType.poison):
        ev.add(_bmsg('battle_msg_cant_poison',
            '{name} não pode ser envenenado!', {'name': _label(targetSide)}));
        return;
      default:
        break;
    }
    if (rng.nextInt(100) >= move.inflictChance) return;
    c.status = status;
    if (status == Status.sleep) c.sleepTurns = _rollSleep();
    if (status == Status.toxic) _toxic[targetSide] = 0;
    ev.add(BattleEvent.statusChange(targetSide, status));
    ev.add(_bmsg('battle_msg_became_status', '{name} ficou {status}!',
        {'name': _label(targetSide), 'status': status.label}));
  }

  // Tenta confundir o alvo conforme chance do efeito.
  void _tryConfuse(Side targetSide, Move move, List<BattleEvent> ev) {
    final c = _creature(targetSide);
    if (c.fainted || _confusion[targetSide]! > 0) return;
    for (final e in move.effects) {
      if (e.kind != 'confuse') continue;
      final chance = e.intParam('chance', 100);
      if (chance <= 0 || rng.nextInt(100) >= chance) return;
      _confusion[targetSide] = 2 + rng.nextInt(4);
      ev.add(_bmsg('battle_msg_became_confused', '{name} ficou confuso!',
          {'name': _label(targetSide)}));
      return;
    }
  }

  // Tenta fazer o alvo recuar conforme chance.
  void _tryFlinch(Side targetSide, Move move, List<BattleEvent> ev) {
    final c = _creature(targetSide);
    if (c.fainted) return;
    for (final e in move.effects) {
      if (e.kind != 'flinch') continue;
      final chance = e.intParam('chance', 0);
      if (chance <= 0 || rng.nextInt(100) >= chance) return;
      _flinch[targetSide] = true;
      return;
    }
  }

  // Aplica subida ou queda de atributo respeitando limites.
  void _applyStat(Side targetSide, Move move, List<BattleEvent> ev) {
    final stat = move.stat;
    if (stat == null || move.statDelta == 0) return;
    final c = _creature(targetSide);
    if (c.fainted) return;
    // Mist protege contra quedas de atributo (Gen 1).
    if (move.statDelta < 0 && hasMist(targetSide)) {
      ev.add(_bmsg('battle_msg_mist_protected',
          '{name} está protegido pela névoa!', {'name': _label(targetSide)}));
      return;
    }
    final cur = stage(targetSide, stat);
    final next = (cur + move.statDelta).clamp(-6, 6);
    if (next == cur) {
      ev.add(_bmsg(
          'battle_msg_stat_cant_change',
          '{stat} de {name} não pode mudar mais!',
          {'stat': stat.label, 'name': _label(targetSide)}));
      return;
    }
    _stages[targetSide]![stat] = next;
    ev.add(BattleEvent.statChange(targetSide, stat, move.statDelta));
    final up = move.statDelta > 0;
    ev.add(up
        ? _bmsg('battle_msg_stat_up', '{stat} de {name} aumentou!',
            {'stat': stat.label, 'name': _label(targetSide)})
        : _bmsg('battle_msg_stat_down', '{stat} de {name} diminuiu!',
            {'stat': stat.label, 'name': _label(targetSide)}));
  }

  // ------------------------------------------------------------ fim de turno
  // Processa efeitos de fim de turno para os dois lados.
  void _endOfRound(List<BattleEvent> ev) {
    _flinch[Side.player] = false;
    _flinch[Side.enemy] = false;
    for (final side in const [Side.player, Side.enemy]) {
      if (over) return;
      final c = _creature(side);
      if (c.fainted) continue;
      final v = _volatile[side]!;
      // Thrash/Petal Dance: conta os turnos e confunde ao terminar.
      if (_thrash[side] != null) {
        if (_thrashTurns[side]! > 0) {
          _thrashTurns[side] = _thrashTurns[side]! - 1;
        }
        if (_thrashTurns[side] == 0) {
          _thrash[side] = null;
          if (_confusion[side]! <= 0) {
            _confusion[side] = 2 + rng.nextInt(4);
            ev.add(_bmsg('battle_msg_became_confused', '{name} ficou confuso!',
                {'name': _label(side)}));
          }
        }
      }
      // Contagem do Disable.
      if (v.disableTurns > 0) {
        v.disableTurns--;
        if (v.disableTurns == 0) {
          v.disabledMoveId = null;
          ev.add(_bmsg('battle_msg_no_longer_disabled',
              '{name} não está mais desabilitado!', {'name': _label(side)}));
        }
      }
      // Leech Seed drena 1/8 e cura o oponente (Gen 1).
      if (v.leechSeed) {
        final otherSide = side == Side.player ? Side.enemy : Side.player;
        final other = _creature(otherSide);
        final dmg = VolatileGen1.leechSeedDamage(c.maxHp);
        final before = c.hp;
        c.hp = max(0, c.hp - dmg);
        ev.add(BattleEvent.statusTick(side, Status.none, dmg));
        ev.add(_bmsg('battle_msg_energy_drained',
            '{name} teve a energia drenada!', {'name': _label(side)}));
        _emitHp(ev, side, c, before, dmg);
        // B-08: o Red usa o mesmo contador de Toxic para o Leech Seed.
        _toxic[side] = _toxic[side]! + 1;
        if (!other.fainted && other.hp < other.maxHp) {
          final oBefore = other.hp;
          other.hp = min(other.maxHp, other.hp + dmg);
          final gained = other.hp - oBefore;
          if (gained > 0) {
            ev.add(BattleEvent.hp(otherSide, other.hp, other.maxHp,
                amount: -gained));
            ev.add(BattleEvent.drain(otherSide, gained));
          }
        }
        if (c.fainted) {
          _resolveFaints(ev);
          return;
        }
      }
      if (c.status != Status.toxic) _toxic[side] = 0;
      if (c.status == Status.poison ||
          c.status == Status.toxic ||
          c.status == Status.burn) {
        var dmg = max(1, c.maxHp ~/ 16);
        if (c.status == Status.toxic) {
          _toxic[side] = _toxic[side]! + 1;
          dmg *= _toxic[side]!;
        }
        final before = c.hp;
        c.hp = max(0, c.hp - dmg);
        ev.add(BattleEvent.statusTick(side, c.status, dmg));
        ev.add(c.status == Status.burn
            ? _bmsg('battle_msg_burn_hurt', '{name} sofre com a queimadura!',
                {'name': _label(side)})
            : _bmsg('battle_msg_poison_hurt', '{name} sofre com o veneno!',
                {'name': _label(side)}));
        _emitHp(ev, side, c, before, dmg);
        if (c.fainted) {
          _resolveFaints(ev);
          return;
        }
      }
    }

    // Wrap/Bind/Fire Spin/Clamp: o dano contínuo repete o do primeiro golpe.
    if (over) return;
    final wrap = _wrap;
    if (wrap != null) {
      if (_creature(wrap.attacker).fainted) {
        _wrap = null;
        return;
      }
      if (_wrapJustApplied) {
        _wrapJustApplied = false;
      } else {
        final target = _creature(wrap.defender);
        final vol = _volatile[wrap.defender]!;
        if (!target.fainted) {
          if (vol.hasSubstitute) {
            final absorbed = min(wrap.damage, vol.substituteHp);
            vol.substituteHp -= absorbed;
            ev.add(_bmsg(
                'battle_msg_substitute_took_damage',
                'O substituto de {name} sofreu {damage} de dano!',
                {'name': _label(wrap.defender), 'damage': '$absorbed'}));
            if (vol.substituteHp <= 0) {
              ev.add(_bmsg(
                  'battle_msg_substitute_broke',
                  'O substituto de {name} quebrou!',
                  {'name': _label(wrap.defender)}));
            }
          } else {
            final before = target.hp;
            target.hp = max(0, target.hp - wrap.damage);
            ev.add(BattleEvent.statusTick(
                wrap.defender, Status.none, wrap.damage));
            ev.add(_bmsg(
                'battle_msg_trapped_hurt',
                '{name} sofre com o ataque contínuo!',
                {'name': _label(wrap.defender)}));
            _emitHp(ev, wrap.defender, target, before, wrap.damage);
          }
        }
        if (target.fainted) {
          _resolveFaints(ev);
        }
      }
      wrap.turns--;
      if (wrap.turns <= 0 && identical(_wrap, wrap)) {
        _wrap = null;
        if (!_creature(wrap.defender).fainted) {
          ev.add(_bmsg('battle_msg_freed', '{name} foi libertado!',
              {'name': _label(wrap.defender)}));
        }
      }
    }
  }

  bool _statusMatches(String target, Status status) =>
      status.name == target || (target == 'poison' && status == Status.toxic);

  /// Resolve desmaios de qualquer lado. Retorna true se algum desmaiou.
  bool _resolveFaints(List<BattleEvent> ev) {
    var handled = false;
    if (enemy.fainted) {
      _checkEnemyFaint(ev);
      handled = true;
      // A batalha pode ter terminado (vitória) ao derrubar o último inimigo.
      if (over) return handled;
    }
    if (player.fainted) {
      _checkPlayerFaint(ev);
      handled = true;
    }
    return handled;
  }

  // Trata desmaio inimigo: XP e próximo envio do treinador.
  void _checkEnemyFaint(List<BattleEvent> ev) {
    ev.add(BattleEvent.faint(Side.enemy, enemy.speciesId));
    ev.add(_bmsg('battle_msg_enemy_defeated', '{name} foi derrotado!',
        {'name': _label(Side.enemy)}));
    final gain = max(
        1,
        (enemy.species.xpYield * enemy.level * (isTrainer ? 1.5 : 1.0) / 7)
            .floor());
    _awardXp(gain, ev);

    final next = enemyTeam.indexWhere((c) => !c.fainted);
    if (next >= 0) {
      enemyIdx = next;
      _aiUsesLeft = null;
      _aiLayer2 = 0;
      _clearVolatile(Side.enemy);
      _resetParticipants();
      ev.add(_bmsg('battle_msg_trainer_sends', '{name} enviou {creature}!',
          {'name': trainerName, 'creature': enemy.name}));
      ev.add(BattleEvent.sendOut(Side.enemy, enemy));
      if (battleStyle == 'shift' &&
          isTrainer &&
          playerTeam.any((c) => !c.fainted && !identical(c, player))) {
        ev.add(BattleEvent.offerSwitch());
      }
      return;
    }
    over = true;
    ev.add(BattleEvent.end(BattleResult.win));
  }

  // Trata desmaio do jogador e pede troca ou derrota.
  void _checkPlayerFaint(List<BattleEvent> ev) {
    ev.add(BattleEvent.faint(Side.player, player.speciesId));
    ev.add(_bmsg('battle_msg_player_fainted', '{name} desmaiou!',
        {'name': player.name}));
    if (playerTeam.any((c) => !c.fainted)) {
      ev.add(BattleEvent.needSwitch());
      return;
    }
    over = true;
    ev.add(_bmsg('battle_msg_no_usable', 'Você não tem mais POKéMON aptos!'));
    ev.add(BattleEvent.end(BattleResult.lose));
  }

  // ------------------------------------------------------------ XP / nível
  // Divide XP entre participantes vivos e distribui sobra.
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

  // Adiciona XP, sobe níveis, aprende golpes e evolui.
  void _giveXp(Creature c, int gain, List<BattleEvent> ev,
      {required bool active}) {
    ev.add(_bmsg('battle_msg_gained_xp', '{name} ganhou {xp} XP!',
        {'name': c.name, 'xp': '$gain'}));
    c.xp += gain;
    while (c.level < 100 && c.xp >= Data.xpForLevel(c.level + 1, c.growth)) {
      final oldMax = c.maxHp;
      c.level++;
      c.hp += c.maxHp - oldMax;
      ev.add(_bmsg('battle_msg_level_up', '{name} subiu para o nível {level}!',
          {'name': c.name, 'level': '${c.level}'}));
      // Ordem do Red: o jingle/atributos do nível vem antes do prompt de golpe.
      if (active) ev.add(BattleEvent.levelUp(c));
      if (c.level >= 100) {
        ev.add(_bmsg('battle_msg_max_level', '{name} chegou ao nível máximo!',
            {'name': c.name}));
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
        ev.add(_bmsg('battle_msg_evolving', 'O que? {name} está evoluindo!',
            {'name': before}));
        c.speciesId = evo;
        c.hp += c.maxHp - oldMax2;
        ev.add(_bmsg('battle_msg_evolved', '{name} evoluiu para {target}!',
            {'name': before, 'target': c.name}));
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

  // Ensina golpe: adiciona, pede troca ou substitui o mais fraco.
  void _learn(Creature c, String id, List<BattleEvent> ev,
      {required bool interactive}) {
    if (c.moves.any((m) => m.id == id)) return;
    final m = Data.moves[id]!;
    if (c.moves.length < 4) {
      c.moves.add(MoveSlot(id, m.pp));
      ev.add(_bmsg('battle_msg_learned_move', '{name} aprendeu {move}!',
          {'name': c.name, 'move': m.name}));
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
    ev.add(_bmsg(
        'battle_msg_forgot_move',
        '{name} esqueceu {old} e aprendeu {new}!',
        {'name': c.name, 'old': old.move.name, 'new': m.name}));
  }
}
