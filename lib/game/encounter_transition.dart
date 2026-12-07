import 'dart:ui' show Color;

/// Contexto de um encontro, usado para escolher a transição de batalha.
///
/// Selvagens variam pelo bioma (`battleBg` do mapa); treinadores variam pelo
/// tipo (comum, rival, líder, Elite, Campeão).
enum EncounterKind {
  wild,
  wildWater,
  wildCave,
  wildGym,
  rare,
  trainer,
  rival,
  leader,
  elite,
  champion,
}

/// Converte o fundo de batalha (`grass`, `water`, `cave`, `gym`) no contexto
/// selvagem correspondente, com fallback para grama. Encontros raros/lendários
/// usam [EncounterKind.rare], com fanfarra e flash próprios.
EncounterKind encounterKindForWild(String battleBg, {bool rare = false}) {
  if (rare) return EncounterKind.rare;
  return switch (battleBg) {
    'water' => EncounterKind.wildWater,
    'cave' => EncounterKind.wildCave,
    'gym' => EncounterKind.wildGym,
    _ => EncounterKind.wild,
  };
}

/// Classifica uma batalha de treinador pelo id e/ou sprite.
EncounterKind encounterKindForTrainer(String? trainerId, String trainerSprite) {
  final id = trainerId ?? '';
  final sprite = trainerSprite.toLowerCase();
  if (id == 'champion' || sprite.contains('champion')) {
    return EncounterKind.champion;
  }
  if (id.startsWith('elite') || sprite.contains('elite')) {
    return EncounterKind.elite;
  }
  if (id == 'lider' || id == 'lider2' || sprite.contains('leader')) {
    return EncounterKind.leader;
  }
  if (id == 'rival' || sprite.contains('rival')) {
    return EncounterKind.rival;
  }
  return EncounterKind.trainer;
}

/// Parâmetros de uma transição de encontro: jingle, duração, aviso de
/// treinador e paleta de flash em quatro fases.
class EncounterTransition {
  const EncounterTransition({
    required this.kind,
    required this.jingle,
    required this.seconds,
    required this.trainerAlert,
    required this.flash,
  });

  final EncounterKind kind;
  final String jingle;
  final double seconds;
  final bool trainerAlert;

  /// Cores do flash em sequência: destaque, escuro, destaque, escuro.
  final List<Color> flash;

  static const Color _dark = Color(0xFF071120);
  static const Color _light = Color(0xFFF8F8D8);

  static const EncounterTransition _wild = EncounterTransition(
    kind: EncounterKind.wild,
    jingle: 'jingle_encounter',
    seconds: 0.85,
    trainerAlert: false,
    flash: [_light, _dark, _light, _dark],
  );

  static const Map<EncounterKind, EncounterTransition> _byKind = {
    EncounterKind.wild: _wild,
    EncounterKind.wildWater: EncounterTransition(
      kind: EncounterKind.wildWater,
      jingle: 'jingle_encounter',
      seconds: 0.90,
      trainerAlert: false,
      flash: [Color(0xFFA8D8F8), _dark, Color(0xFFA8D8F8), _dark],
    ),
    EncounterKind.wildCave: EncounterTransition(
      kind: EncounterKind.wildCave,
      jingle: 'jingle_encounter',
      seconds: 0.90,
      trainerAlert: false,
      flash: [Color(0xFFFFB060), _dark, Color(0xFFFFB060), _dark],
    ),
    EncounterKind.wildGym: EncounterTransition(
      kind: EncounterKind.wildGym,
      jingle: 'jingle_encounter',
      seconds: 0.90,
      trainerAlert: false,
      flash: [Color(0xFFE0D0FF), _dark, Color(0xFFE0D0FF), _dark],
    ),
    EncounterKind.rare: EncounterTransition(
      kind: EncounterKind.rare,
      jingle: 'jingle_rare',
      seconds: 1.25,
      trainerAlert: false,
      flash: [
        Color(0xFFFFF080),
        _dark,
        Color(0xFFFFE040),
        Color(0xFF402000),
      ],
    ),
    EncounterKind.trainer: EncounterTransition(
      kind: EncounterKind.trainer,
      jingle: 'jingle_encounter',
      seconds: 0.95,
      trainerAlert: true,
      flash: [Color(0xFFFFD060), _dark, _light, _dark],
    ),
    EncounterKind.rival: EncounterTransition(
      kind: EncounterKind.rival,
      jingle: 'jingle_encounter',
      seconds: 1.00,
      trainerAlert: true,
      flash: [Color(0xFFFF8840), _dark, _light, _dark],
    ),
    EncounterKind.leader: EncounterTransition(
      kind: EncounterKind.leader,
      jingle: 'jingle_encounter',
      seconds: 1.05,
      trainerAlert: true,
      flash: [Color(0xFFFFE040), _dark, _light, _dark],
    ),
    EncounterKind.elite: EncounterTransition(
      kind: EncounterKind.elite,
      jingle: 'jingle_encounter',
      seconds: 1.10,
      trainerAlert: true,
      flash: [Color(0xFFC080FF), _dark, _light, _dark],
    ),
    EncounterKind.champion: EncounterTransition(
      kind: EncounterKind.champion,
      jingle: 'jingle_encounter',
      seconds: 1.20,
      trainerAlert: true,
      flash: [Color(0xFFFF6060), _dark, _light, _dark],
    ),
  };

  static EncounterTransition of(EncounterKind kind) => _byKind[kind]!;

  /// Cor do flash em [elapsed] segundos, com quatro fases proporcionais à
  /// duração total.
  Color flashColor(double elapsed) {
    final t = elapsed / seconds;
    if (t < 0.12) return flash[0];
    if (t < 0.22) return flash[1];
    if (t < 0.32) return flash[2];
    return flash[3];
  }
}
