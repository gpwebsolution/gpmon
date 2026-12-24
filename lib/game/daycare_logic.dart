/// Regras puras da Creche Pokémon (Day Care) do Red.
library;

import 'dart:math';

import 'data.dart';
import 'models.dart';

// Valores calculados para retirar um Pokémon da creche.
class DaycareQuote {
  final Creature mon;
  final int level;
  final int grown;
  final int cost;

  const DaycareQuote({
    required this.mon,
    required this.level,
    required this.grown,
    required this.cost,
  });
}

// Regras de depósito, crescimento e retirada na creche.
class DaycareLogic {
  DaycareLogic(this.state);

  final GameState state;

  Creature? get mon => state.daycareMon;
  bool get inUse => state.daycareMon != null;

  // Lista os golpes de HM que existem no jogo.
  static Iterable<String> get hmMoves sync* {
    for (final tm in Data.tms.values) {
      if (tm.hm) yield tm.move;
    }
  }

  static bool knowsHm(Creature c) {
    final hms = hmMoves.toSet();
    return c.moves.any((slot) => hms.contains(slot.id));
  }

  /// Nível atual derivado da experiência acumulada (o Red recalcula ao visitar).
  int levelForXp(Creature c) {
    var level = 1;
    final xp = max(0, c.xp);
    while (level < 100 && Data.xpForLevel(level + 1, c.growth) <= xp) {
      level++;
    }
    return level;
  }

  bool canDeposit(int teamIndex) {
    if (teamIndex < 0 || teamIndex >= state.team.length) return false;
    if (state.team.length <= 1) return false;
    return !knowsHm(state.team[teamIndex]);
  }

  // Tira um Pokémon da equipe e deixa na creche, se permitido.
  bool deposit(int teamIndex) {
    if (!canDeposit(teamIndex)) return false;
    final c = state.team.removeAt(teamIndex);
    state.daycareMon = c;
    state.daycareStartLevel = c.level.clamp(1, 100);
    return true;
  }

  /// Um passo no overworld soma 1 EXP à criatura na creche (teto nível 100).
  void tickStep() {
    final c = state.daycareMon;
    if (c == null) return;
    final cap = Data.xpForLevel(100, c.growth);
    c.xp = min(cap, c.xp + 1);
  }

  /// Cotação da retirada: (níveis ganhos + 1) × ¥100, como no Red.
  DaycareQuote? quote() {
    final c = state.daycareMon;
    if (c == null) return null;
    final level = levelForXp(c);
    final start = state.daycareStartLevel.clamp(1, 100);
    final grown = max(0, level - start);
    return DaycareQuote(
      mon: c,
      level: level,
      grown: grown,
      cost: (grown + 1) * 100,
    );
  }

  /// Retira a criatura, aplica os níveis e os golpes aprendidos no período.
  Creature? withdraw() {
    final q = quote();
    if (q == null) return null;
    final c = q.mon;
    final learnFrom = state.daycareStartLevel;
    c.level = q.level;
    c.xp = min(c.xp, Data.xpForLevel(100, c.growth));
    _learnMoves(c, learnFrom, q.level);
    c.hp = c.maxHp;
    state.team.add(c);
    state.daycareMon = null;
    state.daycareStartLevel = 0;
    return c;
  }

  /// Red aprende sem perguntar: com 4 golpes, o primeiro é esquecido.
  void _learnMoves(Creature c, int fromLevel, int toLevel) {
    if (toLevel <= fromLevel) return;
    for (final learn in c.species.learnset) {
      if (learn.level <= fromLevel || learn.level > toLevel) continue;
      if (c.moves.any((m) => m.id == learn.move)) continue;
      final move = Data.moves[learn.move];
      if (move == null) continue;
      if (c.moves.length >= 4) c.moves.removeAt(0);
      c.moves.add(MoveSlot(move.id, move.pp));
    }
  }
}
