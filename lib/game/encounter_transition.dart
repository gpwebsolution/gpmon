import 'dart:ui' show Color;

import 'options.dart';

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

/// Categoria de treinador usada pela tela de VS e pelas transições.
///
/// O Red identifica os treinadores especiais pela classe (`brock`, `misty`,
/// `lorelei`, `rival1`…), enquanto o conteúdo v1 usava ids/svrites como
/// `lider`/`trainer_leader_rock`. A classificação olha os três campos para
/// funcionar nas duas fontes.
enum TrainerKind { trainer, rival, leader, elite, champion }

const _eliteClasses = {'lorelei', 'bruno', 'agatha', 'lance'};
const _leaderClasses = {
  'brock',
  'misty',
  'lt_surge',
  'erika',
  'koga',
  'sabrina',
  'blaine',
  'giovanni',
};

String _foldTrainerToken(String value) {
  return value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('à', 'a')
      .replaceAll('â', 'a')
      .replaceAll('ã', 'a')
      .replaceAll('é', 'e')
      .replaceAll('ê', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ô', 'o')
      .replaceAll('õ', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ç', 'c');
}

/// Classifica um treinador pelo id, sprite e/ou classe (Gen 1 ou v1).
TrainerKind trainerKindFor(
  String? trainerId,
  String trainerSprite, {
  String trainerClass = '',
}) {
  final id = _foldTrainerToken(trainerId ?? '');
  final sprite = _foldTrainerToken(trainerSprite);
  final cls = _foldTrainerToken(trainerClass);
  bool has(String token) =>
      id.contains(token) || sprite.contains(token) || cls.contains(token);

  if (has('champion') || has('campeao') || cls == 'chief') {
    return TrainerKind.champion;
  }
  if (_eliteClasses.contains(cls) || has('elite') || id.startsWith('elite')) {
    return TrainerKind.elite;
  }
  if (_leaderClasses.contains(cls) || has('leader') || has('lider')) {
    return TrainerKind.leader;
  }
  if (has('rival')) return TrainerKind.rival;
  return TrainerKind.trainer;
}

/// Classifica uma batalha de treinador pelo id, sprite e/ou classe.
EncounterKind encounterKindForTrainer(
  String? trainerId,
  String trainerSprite, {
  String trainerClass = '',
}) {
  return switch (trainerKindFor(
    trainerId,
    trainerSprite,
    trainerClass: trainerClass,
  )) {
    TrainerKind.champion => EncounterKind.champion,
    TrainerKind.elite => EncounterKind.elite,
    TrainerKind.leader => EncounterKind.leader,
    TrainerKind.rival => EncounterKind.rival,
    TrainerKind.trainer => EncounterKind.trainer,
  };
}

/// Mapas reconhecidos como masmorra por `GetBattleTransitionID_IsDungeonMap`
/// (`data/maps/dungeon_maps.asm`), incluindo os buracos documentados no Red
/// (Victory Road 2F/3F, Rocket Hideout, Mansão 1F, Seafoam B1F–B4F etc.).
const Set<String> dungeonMapIds = {
  // DungeonMaps1.
  'viridian_forest',
  'rock_tunnel_1f',
  'seafoam_islands_1f',
  'rock_tunnel_b1f',
  // MT_MOON_1F..MT_MOON_B2F.
  'mt_moon_1f',
  'mt_moon_b1f',
  'mt_moon_b2f',
  // SS_ANNE_1F..HALL_OF_FAME.
  'ss_anne_1f',
  'ss_anne_2f',
  'ss_anne_3f',
  'ss_anne_b1f',
  'ss_anne_bow',
  'ss_anne_kitchen',
  'ss_anne_captains_room',
  'ss_anne_1f_rooms',
  'ss_anne_2f_rooms',
  'ss_anne_b1f_rooms',
  'victory_road_1f',
  'lances_room',
  'hall_of_fame',
  // LAVENDER_POKECENTER..LAVENDER_CUBONE_HOUSE.
  'lavender_pokecenter',
  'lavender_cubone_house',
  // SILPH_CO_2F..CERULEAN_CAVE_1F.
  'silph_co_2f',
  'silph_co_3f',
  'silph_co_4f',
  'silph_co_5f',
  'silph_co_6f',
  'silph_co_7f',
  'silph_co_8f',
  'pokemon_mansion_2f',
  'pokemon_mansion_3f',
  'pokemon_mansion_b1f',
  'safari_zone_east',
  'safari_zone_north',
  'safari_zone_west',
  'safari_zone_center',
  'safari_zone_center_rest_house',
  'safari_zone_secret_house',
  'safari_zone_west_rest_house',
  'safari_zone_east_rest_house',
  'safari_zone_north_rest_house',
  'cerulean_cave_2f',
  'cerulean_cave_b1f',
  'cerulean_cave_1f',
};

bool isDungeonMap(String mapId) => dungeonMapIds.contains(mapId);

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
  ///
  /// Com [reduced] o flash forte fica limitado a [reducedFlashCap] de opacidade.
  Color flashColor(double elapsed, {bool reduced = false}) {
    final t = elapsed / seconds;
    final Color raw;
    if (t < 0.12) {
      raw = flash[0];
    } else if (t < 0.22) {
      raw = flash[1];
    } else if (t < 0.32) {
      raw = flash[2];
    } else {
      raw = flash[3];
    }
    if (!reduced) return raw;
    return raw.withValues(
      alpha: limitFlashAlpha(raw.a, reduceFlashes: true),
    );
  }
}
