/// Mundo aberto renderizado com Flame: mapas em grade 16x16, jogador e NPCs.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'audio.dart';
import 'blackout_service.dart';
import 'controller.dart';
import 'data.dart';
import 'encounter_transition.dart';
import 'field_moves.dart';
import 'haptics.dart';
import 'item_icons.dart';
import 'map_palettes.dart';
import 'maps.dart';
import 'oak_quest.dart';
import 'models.dart';
import 'options.dart';
import 'script/scripts.dart';
import 'world/encounters.dart';
import 'world/render_cache.dart';
import 'world/tile_animation.dart';
import 'world/walk_animation.dart';
import '../ui/fx/atlas.dart';
import '../ui/fx/palette.dart';
import '../ui/fx/palette_image.dart';
import '../ui/fx/phase5_palettes.dart';
import '../ui/fx/fade.dart';
import '../ui/fx/frame_clock.dart';
import '../ui/fx/timings.dart';

/// Frame de uma animação ambiente; a fase depende do tile para não sincronizar.
int worldAnimFrame({
  required int frames,
  required int fps,
  required double time,
  required int x,
  required int y,
}) {
  if (frames <= 1) return 0;
  // Fase deslocada por tile evita sincronia total.
  final phase = (x * 7 + y * 13) % frames;
  return ((time * fps).floor() + phase) % frames;
}

// Ator é jogador, NPC ou pedra no grid.
class _Actor {
  int x, y;
  int toX, toY;
  final int homeX, homeY;
  Dir dir;
  double t = 0;
  double wanderT = 0;
  bool moving = false;

  /// Tempo contínuo de caminhada/empurrão, usado nas 4 fases do Red.
  double walkT = 0;

  final String sprite;
  final NpcDef? def;
  _Actor(this.x, this.y, this.dir, this.sprite, {this.def})
      : toX = x,
        toY = y,
        homeX = x,
        homeY = y;

  double get drawX => x * 16.0 + (toX - x) * 16.0 * (moving ? t : 0);
  double get drawY => y * 16.0 + (toY - y) * 16.0 * (moving ? t : 0);
}

/// Água vira onda de costa quando encosta em terra firme.
String waterAnimFor({required bool nearLand}) =>
    nearLand ? 'world_coast' : 'world_water';

/// A luz da torre fica no canto superior esquerdo de cada bloco de telhado.
bool towerLightAt({
  required int tile,
  required int above,
  required int left,
}) =>
    tile == 6 && above != 6 && left != 6;

/// Entrada no mapa conectado ao sair pela borda, usando a fórmula do motor
/// Gen 1: o offset está em blocos (2 tiles) e desloca a coordenada no eixo
/// perpendicular em `offset * -2`. Retorna `null` se cair fora do destino.
({int x, int y})? connectionEntry({
  required MapDef target,
  required String direction,
  required int offset,
  required int x,
  required int y,
}) {
  final shift = offset * 2;
  final (int nx, int ny) = switch (direction) {
    'north' => (x - shift, target.height - 1),
    'south' => (x - shift, 0),
    'west' => (target.width - 1, y - shift),
    'east' => (0, y - shift),
    _ => (-1, -1),
  };
  if (nx < 0 || ny < 0 || nx >= target.width || ny >= target.height) {
    return null;
  }
  return (x: nx, y: ny);
}

/// Linha de visão do treinador do Red (`CheckSpriteCanSeePlayer`): o jogador
/// precisa estar na mesma coluna (cima/baixo) ou linha (esquerda/direita), à
/// frente e dentro do alcance. Não há obstáculo bloqueando a visão no original.
bool trainerSeesPlayer({
  required Dir dir,
  required int sight,
  required int dx,
  required int dy,
}) =>
    switch (dir) {
      Dir.down => dx == 0 && dy > 0 && dy <= sight,
      Dir.up => dx == 0 && dy < 0 && -dy <= sight,
      Dir.right => dy == 0 && dx > 0 && dx <= sight,
      Dir.left => dy == 0 && dx < 0 && -dx <= sight,
    };

/// Recorte de um quadro da folha de caminhada.
///
/// O jogador (`overworld/red_walk.png`, `red_bike.png`, `red_surf.png`) usa
/// uma tira vertical de 16x96; os NPCs (`chars/gen1/*.png`) usam uma tira
/// horizontal de 128x16 com 8 poses.
Rect actorSheetSourceRect(WalkPose pose, {required bool horizontal}) =>
    horizontal
        ? Rect.fromLTWH(pose.frame * 16.0, 0, 16, 16)
        : Rect.fromLTWH(0, pose.frame * 16.0, 16, 16);

/// O PC ocupa o início de cada fileira de prateleiras (tile 14).
bool pcAt({required int tile, required int left}) => tile == 14 && left != 14;

/// Objetos `SPRITE_BOULDER` do Red: empurráveis com FORÇA, não falam.
bool isBoulderNpc(NpcDef def) =>
    def.properties['originalSprite'] == 'SPRITE_BOULDER';

/// Flag única de um item oculto já pego (`EVENT_*` do Red vira flag do save).
String hiddenItemFlag(String mapId, HiddenEvent event) =>
    'hidden_item:$mapId:${event.x}:${event.y}';

/// Flag única de moedas ocultas já pegas (namespace separado do Red:
/// `wObtainedHiddenCoinsFlags`).
String hiddenCoinFlag(String mapId, HiddenEvent event) =>
    'hidden_coin:$mapId:${event.x}:${event.y}';

/// Direção que o jogador precisa encarar para disparar alguns eventos ocultos.
///
/// `PrintBenchGuyText` usa a tabela `BenchGuyTextPointers` (sempre LEFT) e
/// ignora o argumento; os demais seguem a checagem do handler do Red.
Dir? requiredHiddenFacing(String function, Object? arg) {
  switch (function) {
    case 'PrintBenchGuyText':
      return Dir.left;
    case 'OpenPokemonCenterPC':
    case 'OpenRedsPC':
    case 'BillsHousePC':
    case 'GymStatues':
    case 'PrintIndigoPlateauHQText':
    case 'Route15GateLeftBinoculars':
    case 'PrintCinnabarQuiz':
    case 'Mansion1Script_Switches':
    case 'Mansion2Script_Switches':
    case 'Mansion3Script_Switches':
    case 'Mansion4Script_Switches':
    case 'DisplayOakLabEmailText':
      return Dir.up;
  }
  return null;
}

/// Moedas escondidas do Cassino. O Red tem um bug: `coin_40` cai no ramo do
/// 20 (o rótulo `bcd40` nunca é usado), então 40 também vale 20.
int hiddenCoinAmount(Object? arg) => switch (arg?.toString()) {
      'coin_10' => 10,
      'coin_20' || 'coin_40' => 20,
      'coin_100' => 100,
      _ => 0,
    };

/// Flag do portão do quiz (`EVENT_CINNABAR_GYM_GATE1_UNLOCKED`…), índice 1–6.
///
/// O Red usa `AdjustEventBit` a partir de `...GATE0_UNLOCKED` sem subtrair 1,
/// então os seis portões caem em GATE1…GATE6 (GATE0 fica sem uso).
String cinnabarGateFlag(int index) =>
    'EVENT_CINNABAR_GYM_GATE${index}_UNLOCKED';

/// Flag global dos interruptores da Mansão Pokémon.
const String mansionSwitchFlag = 'EVENT_MANSION_SWITCH_ON';

/// Roletas do caça-níqueis do Red (`data/events/slot_machine_wheels.asm`).
const List<String> slotWheel1 = [
  '7',
  'mouse',
  'fish',
  'bar',
  'cherry',
  '7',
  'fish',
  'bird',
  'bar',
  'cherry',
  '7',
  'mouse',
  'bird',
  'bar',
  'cherry',
  '7',
  'mouse',
  'fish',
];
const List<String> slotWheel2 = [
  '7',
  'fish',
  'cherry',
  'bird',
  'mouse',
  'bar',
  'cherry',
  'fish',
  'bird',
  'cherry',
  'bar',
  'fish',
  'bird',
  'cherry',
  'mouse',
  '7',
  'fish',
  'cherry',
];
const List<String> slotWheel3 = [
  '7',
  'bird',
  'fish',
  'cherry',
  'mouse',
  'bird',
  'fish',
  'cherry',
  'mouse',
  'bird',
  'fish',
  'cherry',
  'mouse',
  'bird',
  'bar',
  '7',
  'bird',
  'fish',
];

/// Prêmio de um símbolo alinhado (`SlotRewardPointers`).
int slotReward(String symbol) => switch (symbol) {
      '7' => 300,
      'bar' => 100,
      'cherry' => 8,
      _ => 15,
    };

/// Símbolo vencedor quando as três roletas param em [o1], [o2] e [o3].
String? slotMatchedSymbol(int o1, int o2, int o3) {
  final a = slotWheel1[o1 % slotWheel1.length];
  final b = slotWheel2[o2 % slotWheel2.length];
  final c = slotWheel3[o3 % slotWheel3.length];
  return a == b && b == c ? a : null;
}

/// Nome pt-BR do símbolo da roleta.
String slotSymbolName(String symbol) => switch (symbol) {
      '7' => '7',
      'bar' => 'BARRA',
      'cherry' => 'CEREJA',
      'fish' => 'PEIXE',
      'bird' => 'PÁSSARO',
      'mouse' => 'RATO',
      _ => symbol.toUpperCase(),
    };

/// Lixeiras do Ginásio de Vermilion na ordem do Red (`GymTrashCans`).
///
/// Cada linha traz a máscara e os índices que podem ter a segunda trava.
const List<List<int>> gymTrashCans = [
  [2, 1, 3, 0, 0],
  [3, 0, 2, 4, 0],
  [2, 1, 5, 0, 0],
  [3, 0, 4, 6, 0],
  [4, 1, 3, 5, 7],
  [3, 2, 4, 8, 0],
  [3, 3, 7, 9, 0],
  [4, 4, 6, 8, 10],
  [3, 5, 7, 11, 0],
  [3, 6, 10, 12, 0],
  [4, 7, 9, 11, 13],
  [3, 8, 10, 14, 0],
  [2, 9, 13, 0, 0],
  [3, 10, 12, 14, 0],
  [2, 11, 13, 0, 0],
];

const String trashFirstPrefix = 'trash:first:';
const String trashSecondPrefix = 'trash:second:';
const String trashFirstOpenedFlag = 'EVENT_1ST_LOCK_OPENED';
const String trashSecondOpenedFlag = 'EVENT_2ND_LOCK_OPENED';

/// Índice da lixeira guardada em uma flag `trash:first:<n>`.
int? trashCanTarget(Set<String> flags, String prefix) {
  for (final f in flags) {
    if (!f.startsWith(prefix)) continue;
    final value = int.tryParse(f.substring(prefix.length));
    if (value != null) return value;
  }
  return null;
}

/// Grava o índice da lixeira sorteada, substituindo o anterior.
void setTrashCanTarget(Set<String> flags, String prefix, int index) {
  flags.removeWhere((f) => f.startsWith(prefix));
  flags.add('$prefix$index');
}

/// Segunda trava do Red: `(máscara & random) - 1` na tabela; o bug original
/// faz `random & mask == 0` apontar para a lixeira 0.
///
/// `randomNibble` é o nibble alto de `Random` após o `swap a` (0–15).
int trashSecondCan(int first, int randomNibble) {
  if (first < 0 || first >= gymTrashCans.length) return 0;
  final row = gymTrashCans[first];
  final index = (row[0] & randomNibble) - 1;
  if (index < 0) return 0;
  final value = index + 1 < row.length ? row[index + 1] : 0;
  return value & 0xF;
}

/// Converte constante `SPRITE_*` do Red no slug do sheet importado.
String originalSpriteSlug(String sprite) {
  const prefix = 'SPRITE_';
  var name =
      sprite.startsWith(prefix) ? sprite.substring(prefix.length) : sprite;
  name = name.toLowerCase();
  return name == 'ghost' ? 'monster' : name;
}

/// Nome do sprite de mundo; Gen 1 usa o sprite real de `originalSprite`.
String npcSprite(NpcDef def) {
  if (isBoulderNpc(def)) return 'boulder';
  if (def.sprite == 'static') return def.sprite;
  final original = def.properties['originalSprite'];
  if (original is String && original.isNotEmpty) {
    return originalSpriteSlug(original);
  }
  return def.sprite;
}

/// Calcula o destino de uma pedra empurrada uma casa na direção [dir].
/// Retorna `null` quando o destino está fora do mapa.
({int x, int y})? boulderDestination({
  required MapDef map,
  required int x,
  required int y,
  required int dx,
  required int dy,
}) {
  final nx = x + dx, ny = y + dy;
  if (!map.inBounds(nx, ny)) return null;
  return (x: nx, y: ny);
}

/// Tile dedicado de escada entre andares (índice 16 em tiles.png).
const int stairsTile = 16;

bool stairsAt({required int tile}) => tile == stairsTile;

/// Flag que libera andar sobre a água (Surf).
const String surfFlag = 'surf';

bool canWalkOnWater(Set<String> flags) => flags.contains(surfFlag);

/// Áreas que disparam encontros: grama alta, água com Surf e cavernas.
bool encounterTile({
  required bool tallGrass,
  required bool water,
  required bool cave,
  required Set<String> flags,
}) =>
    tallGrass || cave || (water && canWalkOnWater(flags));

/// Arco do salto de barranco: 0 nas pontas e até 6 px acima no meio.
double ledgeHopOffset(double progress) {
  if (progress <= 0 || progress >= 1) return 0;
  return -sin(pi * progress) * 6;
}

/// Alterna a tela do PC (ligado/desligado) a 2 FPS.
bool pcScreenOn(double time) => (time * 2).floor().isOdd;

bool rocketHideoutGiovanniDefeated(Set<String> flags) =>
    flags.contains('event_beat_rocket_hideout_giovanni') ||
    flags.contains('beat:trainer_rocket_hideout_b4f_25_3');

bool silphGiovanniDefeated(Set<String> flags) =>
    flags.contains('event_beat_silph_co_giovanni') ||
    flags.contains('beat:trainer_silph_co_11f_6_9');

bool fossilChosen(Set<String> flags) =>
    flags.contains('event_got_fossil') ||
    flags.contains('event_got_dome_fossil') ||
    flags.contains('event_got_helix_fossil');

/// Item no chão continua visível enquanto a flag de coleta não existe.
bool floorItemVisible(MapItemDef item, Set<String> flags) {
  if (item.hidden) return false;
  if (item.flag != null && flags.contains(item.flag)) return false;
  if (item.itemId == 'silph_scope' && !rocketHideoutGiovanniDefeated(flags)) {
    return false;
  }
  if (item.itemId == 'lift_key' &&
      !flags.contains('event_rocket_dropped_lift_key')) {
    return false;
  }
  return true;
}

const Map<String, int> starterBallIndexByTextId = {
  'TEXT_OAKSLAB_CHARMANDER_POKE_BALL': 1,
  'TEXT_OAKSLAB_SQUIRTLE_POKE_BALL': 2,
  'TEXT_OAKSLAB_BULBASAUR_POKE_BALL': 3,
};

const Map<String, int> starterBallForSpecies = {
  'charmander': 1,
  'squirtle': 2,
  'bulbasaur': 3,
};

const Map<int, int> _rivalBallForStarter = {1: 2, 2: 3, 3: 1};

// Descobre índice da Pokébola inicial pelo NPC.
int? starterBallIndex(NpcDef d) {
  final index = d.starterIndex;
  if (index != null && index >= 1 && index <= 3) return index;
  final textId = d.properties['textId'];
  return textId is String ? starterBallIndexByTextId[textId] : null;
}

// Decide se NPC some conforme as flags da história.
bool npcHiddenByStory(NpcDef d, Set<String> flags, {int badgeCount = 8}) {
  if (flags.contains('static:${d.id}')) return true;
  final textId = d.properties['textId'];
  if (textId == 'TEXT_PALLETTOWN_OAK' &&
      (!flags.contains(oakAppearedInPalletFlag) ||
          flags.contains(followedOakIntoLabFlag))) {
    return true;
  }
  if (textId == 'TEXT_OAKSLAB_OAK2' && flags.contains(oakLabIntroDoneFlag)) {
    return true;
  }
  if (textId == 'TEXT_OAKSLAB_RIVAL' &&
      flags.contains('event_battled_rival_in_oaks_lab')) {
    return !flags.contains('event_oak_rival_cutscene');
  }
  if (textId == 'TEXT_VIRIDIANCITY_OLD_MAN') {
    return !flags.contains('event_got_pokedex');
  }
  if (textId == 'TEXT_VIRIDIANCITY_OLD_MAN_SLEEPY') {
    return flags.contains('event_got_pokedex');
  }
  final ballIndex = starterBallIndex(d);
  if (OakQuest.starterChosen(flags) && ballIndex != null) {
    final species = OakQuest.starterSpecies(flags);
    if (species == null) return true;
    final selected = starterBallForSpecies[species];
    if (selected == null) return true;
    final rival = _rivalBallForStarter[selected];
    return ballIndex == selected || ballIndex == rival;
  }
  if (flags.contains('event_got_eevee') &&
      textId == 'TEXT_CELADONMANSION_ROOF_HOUSE_EEVEE_POKEBALL') {
    return true;
  }
  if (fossilChosen(flags) &&
      (textId == 'TEXT_MTMOONB2F_DOME_FOSSIL' ||
          textId == 'TEXT_MTMOONB2F_HELIX_FOSSIL')) {
    return true;
  }
  if (textId is String &&
      d.role == NpcRole.trainer &&
      silphGiovanniDefeated(flags) &&
      textId.startsWith('TEXT_SILPHCO') &&
      textId != 'TEXT_SILPHCO7F_RIVAL') {
    return true;
  }
  if (textId is String && textId.startsWith('TEXT_SAFFRONCITY_')) {
    final isRocket = textId.startsWith('TEXT_SAFFRONCITY_ROCKET');
    if (silphGiovanniDefeated(flags)) return isRocket;
    if (!isRocket) return true;
    if (textId == 'TEXT_SAFFRONCITY_ROCKET8') {
      return flags.contains('event_rescued_mr_fuji');
    }
    if (textId == 'TEXT_SAFFRONCITY_ROCKET9') {
      return !flags.contains('event_rescued_mr_fuji');
    }
    return false;
  }
  if (textId == 'TEXT_FIGHTINGDOJO_HITMONLEE_POKE_BALL') {
    return flags.contains('event_got_hitmonlee') ||
        (flags.contains('event_got_hitmon') &&
            !flags.contains('event_got_hitmonchan'));
  }
  if (textId == 'TEXT_FIGHTINGDOJO_HITMONCHAN_POKE_BALL') {
    return flags.contains('event_got_hitmonchan') ||
        (flags.contains('event_got_hitmon') &&
            !flags.contains('event_got_hitmonlee'));
  }
  switch (textId) {
    case 'TEXT_OAKSLAB_POKEDEX1':
    case 'TEXT_OAKSLAB_POKEDEX2':
      return flags.contains('event_got_pokedex');
    case 'TEXT_POKEMONTOWER7F_MR_FUJI':
      return flags.contains('event_rescued_mr_fuji');
    case 'TEXT_MRFUJISHOUSE_MR_FUJI':
      return !flags.contains('event_rescued_mr_fuji');
    case 'TEXT_BILLSHOUSE_BILL_POKEMON':
      return flags.contains('event_bill_said_use_cell_separator') ||
          flags.contains('event_used_cell_separator_on_bill') ||
          flags.contains('event_met_bill');
    case 'TEXT_BILLSHOUSE_BILL_SS_TICKET':
      return !flags.contains('event_met_bill') ||
          flags.contains('event_left_bills_house_after_helping');
    case 'TEXT_BILLSHOUSE_BILL_CHECK_OUT_MY_RARE_POKEMON':
      return !flags.contains('event_left_bills_house_after_helping');
    case 'TEXT_CERULEANCITY_GUARD1':
      return !(flags.contains('event_got_ss_ticket') ||
          flags.contains('event_got_tm28'));
    case 'TEXT_CERULEANCITY_GUARD2':
      return flags.contains('event_got_ss_ticket') ||
          flags.contains('event_got_tm28');
    case 'TEXT_CERULEANCITY_ROCKET':
      return flags.contains('event_got_tm28');
    case 'TEXT_CERULEANCITY_RIVAL':
      return flags.contains('beat:trainer_cerulean_city_20_2');
    case 'TEXT_SSANNE2F_RIVAL':
      return flags.contains('beat:trainer_ss_anne_2f_36_4');
    case 'TEXT_POKEMONTOWER2F_RIVAL':
      return flags.contains('beat:trainer_pokemon_tower_2f_14_5');
    case 'TEXT_ROCKETHIDEOUTB4F_GIOVANNI':
      return rocketHideoutGiovanniDefeated(flags);
    case 'TEXT_SILPHCO7F_RIVAL':
      return flags.contains('beat:trainer_silph_co_7f_3_7');
    case 'TEXT_ROUTE22_RIVAL1':
      return !flags.contains('event_got_pokedex') ||
          flags.contains('beat:trainer_route_22_25_5_rival1');
    case 'TEXT_ROUTE22_RIVAL2':
      return badgeCount < 8 ||
          !flags.contains('beat:trainer_route_22_25_5_rival1') ||
          flags.contains('beat:trainer_route_22_25_5_rival2');
  }
  return false;
}

/// `Route25ToggleBillsScript` do Red: ao entrar na Rota 25 antes de ajudar
/// Bill, o POKéMON dele volta ao quarto; depois de receber o bilhete do S.S.
/// Anna, a saída da casa marca o pós-evento e troca Bill pelo NPC da coleção.
void applyRoute25BillToggle(Set<String> flags) {
  if (flags.contains('event_left_bills_house_after_helping')) return;
  if (flags.contains('event_met_bill_2')) {
    if (flags.contains('event_got_ss_ticket')) {
      flags.add('event_left_bills_house_after_helping');
    }
    return;
  }
  flags.remove('event_bill_said_use_cell_separator');
}

/// Pequena flutuação do item no chão (-1..1 px).
double floorItemBob(double time, int x, int y) =>
    sin(time * 4 + (x + y) * 0.7).roundToDouble();

/// 0/1 = placa solta; 2/3 = placa pressionada (pisca).
int plateFrame({required bool pressed, required double time}) =>
    pressed ? 2 + ((time * 6).floor() % 2) : (time * 3).floor() % 2;

/// Frame da porta: 0 fechada, 1 entreaberta, 2 aberta.
///
/// Fora de um warp fica sempre fechada (sem relógio global). A abertura
/// acompanha o avanço do jogador para o tile da porta em [progress]
/// (`_player.t`), então não há animação ambiente.
int doorFrame({required bool entering, required double progress}) {
  if (!entering) return 0;
  if (progress >= 2 / 3) return 2;
  if (progress >= 1 / 3) return 1;
  return 0;
}

/// Frame de personagem: idle (0) ou passo A/B (1/2) dentro do bloco da
/// direção (`dirIndex * 3`). Depende do progresso no tile, nunca do relógio
/// global, para o passo ficar sincronizado com o deslocamento.
int worldCharFrame({
  required int dirIndex,
  required bool moving,
  required double progress,
  bool altFoot = false,
}) {
  final base = dirIndex * 3;
  if (!moving) return base;
  // Passo no estilo Game Boy: metade do tile na pose do pé da vez e a outra
  // metade parado; o próximo tile usa o outro pé (pose A/B).
  if (progress >= 0.5) return base;
  return base + (altFoot ? 2 : 1);
}

/// Sequência da máquina de cura: uma esfera acende por membro da equipe,
/// depois todas piscam (como no Red).
class WorldHealSequence {
  WorldHealSequence._();

  static const int balls = 6;
  static const int framesPerBall = 24;
  static const int flashFrames = 40;

  /// Quantas esferas participam da sequência (1 por membro, até 6).
  static int activeBalls(int partyCount) =>
      partyCount < 1 ? 1 : (partyCount > balls ? balls : partyCount);

  static int totalFramesFor(int partyCount) =>
      activeBalls(partyCount) * framesPerBall + flashFrames;

  static double totalSecondsFor(int partyCount) =>
      totalFramesFor(partyCount) / 60.0;

  /// Quantas esferas já acenderam em [elapsed] segundos (0..activeBalls).
  static int litBalls(double elapsed, int partyCount) {
    if (elapsed <= 0) return 0;
    final active = activeBalls(partyCount);
    final frame = (elapsed * 60).floor();
    final n = frame ~/ framesPerBall;
    return n < 0 ? 0 : (n > active ? active : n);
  }

  /// Esferas acesas piscam na fase final da sequência.
  static bool flashing(double elapsed, int partyCount) {
    final frame = (elapsed * 60).floor();
    final lit = activeBalls(partyCount) * framesPerBall;
    return frame >= lit && frame < totalFramesFor(partyCount);
  }
}

// Componente Flame que desenha o mundo no canvas.
class _WorldView extends Component {
  final RpgGame game;
  _WorldView(this.game);
  @override
  void render(Canvas canvas) => game.renderWorld(canvas);
}

// Jogo principal controla mundo, câmera e loops.
class RpgGame extends FlameGame {
  // Mapas de células bloqueadas por portões e história.
  static const Map<String, Set<String>> _bicycleGateBlocks = {
    'route_16_gate_1f': {'4,7', '4,8', '4,9', '4,10'},
    'route_18_gate_1f': {'4,3', '4,4', '4,5', '4,6'},
  };
  static const Set<String> _route22GateCells = {'4,2', '5,2'};

  static const Map<String, Set<String>> _saffronGateBlocks = {
    'route_5_gate': {'3,3', '4,3'},
    'route_6_gate': {'3,2', '4,2'},
    'route_7_gate': {'3,3', '3,4'},
    'route_8_gate': {'2,3', '2,4'},
  };

  RpgGame(this.ctrl) : super(camera: CameraComponent());

  /// Um passo a 60 FPS: 16 frames no Red (`FxTimings.walkStep`).
  static const double stepTime = FxTimings.walkStep / FxTimings.fps;

  /// NPCs andam um tile em 32 frames (1 px por iteração de 30 Hz).
  static const double npcStepTime = npcStepFrames / FxTimings.fps;

  /// Bicicleta montada dobra a velocidade fora da água (8 frames/tile).
  double get _playerStepTime =>
      FieldMoves.canRideBike(ctrl.state) && !map.isWater(_player.x, _player.y)
          ? stepTime * (bikeStepFrames / walkStepFrames)
          : stepTime;

  final GameController ctrl;
  final Random _rng = Random();

  bool get _gb => ctrl.colorMode == 'gb';
  Color _c(int argb) => PaletteService.resolveColor(
        _gb ? PaletteMode.gb : PaletteMode.sgb,
        Color(argb),
      );
  // Pincéis reutilizados evitam criar objetos a cada quadro.
  final Paint _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  final Paint _shadowPaint = Paint()
    ..color = const Color(0x50000000)
    ..isAntiAlias = false;
  final Paint _overlayPaint = Paint()..isAntiAlias = false;
  final Paint _flashPaint = Paint()..isAntiAlias = false;
  final Paint _transitionPaint = Paint()..isAntiAlias = false;
  final Paint _darkPaint = Paint()
    ..color = const Color(0xA00A1220)
    ..isAntiAlias = false;
  final Paint _uiPaint = Paint()..isAntiAlias = false;
  final Paint _blackPaint = Paint()
    ..color = const Color(0xFF000000)
    ..isAntiAlias = false;
  // Buffer reutilizado para ordenar atores por profundidade.
  final List<_Actor> _actorBuffer = [];

  // Caches de imagens de tiles, sprites e ícones.
  late Image _tiles;
  late Image _waterCoast;
  final Map<String, Image> _tilesets = {};
  final Map<String, Image> _sprites = {};
  final Map<String, Image> _spritesGb = {};
  final Map<String, Image> _itemIcons = {};
  final Map<String, Image> _itemIconsGb = {};
  final Map<String, Image> _speciesSprites = {};
  final Map<String, Image> _speciesSpritesGb = {};
  final Map<String, ui.Image> _owSgb = {};
  final Map<String, ui.Image> _owGb = {};
  ui.Image? _ow(String key) => _gb ? (_owGb[key] ?? _owSgb[key]) : _owSgb[key];
  ui.Image? get _owWalk => _ow('walk');
  ui.Image? get _owBike => _ow('bike');
  ui.Image? get _owSurf => _ow('surf');
  ui.Image? get _owRod => _ow('rod');
  ui.Image? get _owFishFront => _ow('fish_front');
  ui.Image? get _owFishBack => _ow('fish_back');
  ui.Image? get _owFishSide => _ow('fish_side');
  ui.Image? get _owShadow => _ow('shadow');
  ui.Image? get _owSmoke => _ow('smoke');
  ui.Image? get _owSpinners => _ow('spinners');
  ui.Image? get _owTransition => _ow('transition');
  ui.Image? get _owHeal => _ow('heal');
  ui.Image? get _owQuestion => _ow('question');
  ui.Image? get _owHappy => _ow('happy');
  ui.Image? get _owShock => _ow('shock');
  // Estado atual da animação de pesca.
  bool _fishing = false;
  double _fishingT = 0;
  Dir _fishingDir = Dir.down;
  // Estado vivo do mapa, jogador e NPCs.
  late MapDef map;
  late MapRenderCache _render;
  late _Actor _player;
  List<_Actor> _npcs = [];
  // Ordena atores por Y e depois por X.
  static int _compareActorDepth(_Actor a, _Actor b) {
    final byY = a.drawY.compareTo(b.drawY);
    if (byY != 0) return byY;
    final byX = a.drawX.compareTo(b.drawX);
    if (byX != 0) return byX;
    return a.sprite.compareTo(b.sprite);
  }

  bool _ready = false;
  bool _pendingArrive = false;
  bool _hopping = false;
  final List<Dir> _spinnerPath = [];
  int _prevX = 0, _prevY = 0;
  Dir? _bumpDir;
  Vector2 _viewSize = Vector2(160, 144);

  double _time = 0;
  final FrameClock _fxClock = FrameClock();
  FadeTimeline? _fadeTimeline;
  void Function()? _pendingWarp;

  // Estado do aviso de treinador que viu o jogador.
  _Actor? _alertNpc;
  NpcDef? _alertTrainer;
  double _alertTimer = 0;
  double _alertStep = 0;

  _Actor? _emoteNpc;
  String _emoteText = '';
  double _emoteTimer = 0;

  // Estado da transição de encontro selvagem.
  bool _encounterActive = false;
  double _encounterT = 0;
  void Function()? _encounterThen;
  EncounterTransition _encounterTransition =
      EncounterTransition.of(EncounterKind.wild);

  // Estado da sequência de cura do Centro Pokémon.
  bool _healing = false;
  bool _blackoutScreen = false;
  int _poisonFlashUntil = -1;
  double _healT = 0;
  int _healPartyCount = 1;
  int _healLastLit = 0;
  bool _healJingle = false;
  (int, int)? _healMachine;
  _Actor? _healNurse;
  Dir? _nurseDir;
  _Actor? _bowNurse;
  double _bowT = 0;

  bool get _transitioning => _fadeTimeline != null;
  double get _fade => _fadeTimeline?.value ?? 0;

  // Ajusta viewport lógico quando a janela muda.
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    final wide = ctrl.screenMode == screenModeWide;
    if (!wide) {
      // Janela lógica fixa 160x144 (10x9 tiles), centralizada pelo widget.
      camera.viewfinder.visibleGameSize =
          Vector2(screenLogicalWidth, screenLogicalHeight);
      _viewSize = Vector2(screenLogicalWidth, screenLogicalHeight);
    } else {
      // Modo AMPLA: revela mais cenário sem tarjas.
      final portrait = size.x / size.y < 160 / 144;
      camera.viewfinder.visibleGameSize =
          portrait ? Vector2(160, 0) : Vector2(0, 144);
      _viewSize = portrait
          ? Vector2(160, 160 * size.y / size.x)
          : Vector2(144 * size.x / size.y, 144);
    }
    if (_ready) _updateCamera();
  }

  /// Reaplica a política de viewport após trocar a opção TELA.
  void refreshViewport() {
    if (!hasLayout) return;
    onGameResize(size);
  }

  Rect get _viewRect {
    final cam = camera.viewfinder.position;
    return Rect.fromCenter(
      center: Offset(cam.x, cam.y),
      width: _viewSize.x,
      height: _viewSize.y,
    );
  }

  // Carrega imagens, sprites e monta o mapa inicial.
  @override
  Future<void> onLoad() async {
    final tileImages = {for (final m in Maps.all.values) m.tilesetImage};
    for (final image in tileImages) {
      _tilesets[image] = image == 'tiles.png'
          ? await images.load('tiles.png')
          : await images.load('tilesets/$image');
    }
    if (MapPalettes.isLoaded) {
      for (final image in MapPalettes.atlasImages()) {
        if (_tilesets.containsKey(image)) continue;
        _tilesets[image] = await images.load('tilesets/$image');
      }
    }
    _tiles = _tilesets['tiles.png'] ?? await images.load('tiles.png');
    _waterCoast = await images.load('tilesets/water_coast.png');
    Future<Image> loadGb(String path) async {
      try {
        return await PaletteImageCache.imageFor(
            'assets/images/$path', GbTones.list);
      } catch (_) {
        return images.load(path);
      }
    }

    await FxAtlas.load();
    final manifest = jsonDecode(
      await rootBundle.loadString('assets/images/chars/gen1/manifest.json'),
    );
    final entries = manifest is Map ? manifest['sprites'] : null;
    if (entries is List) {
      for (final entry in entries) {
        if (entry is! Map) continue;
        final id = entry['id'];
        if (id is! String || id.isEmpty) continue;
        final path = 'chars/gen1/$id.png';
        _sprites[id] = await images.load(path);
        _spritesGb[id] = await loadGb(path);
      }
    }
    final availableIcons = await ItemIcons.available();
    for (final item in Data.items.values) {
      // Ids do Red sem arte própria caem no ícone genérico.
      final icon = ItemIcons.resolve(availableIcons, item.iconFile);
      _itemIcons[item.id] = await images.load(icon);
      _itemIconsGb[item.id] = await loadGb(icon);
    }
    final staticSpecies = {
      for (final m in Maps.all.values)
        for (final n in m.npcs)
          if (n.properties['staticSpecies'] is String)
            n.properties['staticSpecies'] as String,
    };
    for (final id in staticSpecies) {
      final sp = Data.species[id];
      if (sp == null) continue;
      final path = sp.frontAsset.replaceFirst('assets/images/', '');
      _speciesSprites[id] = await images.load(path);
      _speciesSpritesGb[id] = await loadGb(path);
    }
    Future<void> loadOw(String key, String name, List<Color> pal) async {
      final asset = 'assets/images/overworld/$name';
      try {
        _owSgb[key] = await PaletteImageCache.imageFor(asset, pal);
      } catch (_) {}
      try {
        _owGb[key] = await PaletteImageCache.imageFor(asset, GbTones.list);
      } catch (_) {}
    }

    await loadOw('walk', 'red_walk.png', Phase5Palettes.redMon);
    await loadOw('bike', 'red_bike.png', Phase5Palettes.redMon);
    await loadOw('surf', 'red_surf.png', Phase5Palettes.redMon);
    await loadOw('rod', 'fishing_rod.png', Phase5Palettes.townMap);
    await loadOw('fish_front', 'red_fish_front.png', Phase5Palettes.redMon);
    await loadOw('fish_back', 'red_fish_back.png', Phase5Palettes.redMon);
    await loadOw('fish_side', 'red_fish_side.png', Phase5Palettes.redMon);
    await loadOw('shadow', 'shadow.png', Phase5Palettes.townMap);
    await loadOw('smoke', 'smoke.png', Phase5Palettes.townMap);
    await loadOw('spinners', 'spinners.png', Phase5Palettes.townMap);
    await loadOw('transition', 'battle_transition.png', Phase5Palettes.townMap);
    await loadOw('heal', 'heal_machine.png', Phase5Palettes.townMap);
    await loadOw('question', 'emote_question.png', Phase5Palettes.townMap);
    await loadOw('happy', 'emote_happy.png', Phase5Palettes.townMap);
    await loadOw('shock', 'emote_shock.png', Phase5Palettes.townMap);
    camera.viewfinder.anchor = Anchor.center;
    BlackoutService.recoverState(ctrl.state);
    final s = ctrl.state;
    _loadMap(s.mapId);
    var px = s.x, py = s.y;
    if (!map.inBounds(px, py) || map.isSolid(px, py)) {
      px = 1;
      py = 1;
    }
    _player = _Actor(
        px, py, Dir.values[s.dir.clamp(0, 3)], playerSpriteFor(s.gender));
    _prevX = px;
    _prevY = py;
    world.add(_WorldView(this));
    _ready = true;
    _updateCamera();
    ctrl.onGameReady();
  }

  /// Imagem do atlas escolhida para o mapa atual (paleta SGB ou DMG no GB).
  String desiredAtlasImage(MapDef map) {
    if (ctrl.colorMode == 'gb') return MapPalettes.dmgAtlas;
    if (!MapPalettes.isLoaded) return map.tilesetImage;
    return MapPalettes.atlasForMap(map.id);
  }

  String? _activeAtlas;

  // Troca atlas quando a imagem desejada muda.
  void _applyAtlas({bool force = false}) {
    final image = desiredAtlasImage(map);
    if (!force && image == _activeAtlas) return;
    _activeAtlas = image;
    _tiles = _tilesets[image] ??
        _tilesets[map.tilesetImage] ??
        _tilesets['gen1.png'] ??
        _tiles;
  }

  // Prepara mapa, NPCs, portas e áudio.
  void _loadMap(String id) {
    _endHealSequence();
    _bowNurse = null;
    _bowT = 0;
    _hopping = false;
    _bumpDir = null;
    _spinnerPath.clear();
    map = Maps.get(id);
    map.setDoor(closed: !ctrl.state.flags.contains(trashSecondOpenedFlag));
    map.applySwitchDoors(on: ctrl.state.flags.contains(mansionSwitchFlag));
    map.applyGymGates(ctrl.state.flags);
    map.applyCardKeyDoors(ctrl.state.flags);
    _activeAtlas = null;
    _applyAtlas(force: true);
    _render = MapRenderCache.build(map);
    ctrl.state.mapId = id;
    AudioService.instance.playMap(id);
    _npcs = [
      for (final d in map.npcs)
        if (!_npcHidden(d))
          _Actor(d.x, d.y, d.dir, npcSprite(d), def: d)
            ..wanderT = _rng.nextDouble() * 2.0,
    ];
  }

  bool _npcHidden(NpcDef d) =>
      npcHiddenByStory(d, ctrl.state.flags, badgeCount: ctrl.state.badgeCount);

  /// Remove NPCs ocultos e cria os que passaram a ficar visíveis após uma
  /// flag de história (ex.: Bill volta da máquina, guarda de Cerulean).
  void syncNpcs() {
    final present = <String>{
      for (final a in _npcs)
        if (a.def != null) a.def!.id,
    };
    _npcs.removeWhere((a) => a.def != null && _npcHidden(a.def!));
    for (final d in map.npcs) {
      if (present.contains(d.id) || _npcHidden(d)) continue;
      _npcs.add(
        _Actor(d.x, d.y, d.dir, npcSprite(d), def: d)
          ..wanderT = _rng.nextDouble() * 2.0,
      );
    }
  }

  void hideNpc(String npcId) {
    _npcs.removeWhere((a) => a.def?.id == npcId);
  }

  // ------------------------------------------------------------ lógica
  // Atualiza input, movimento, encontros e câmera.
  @override
  void update(double dt) {
    super.update(dt);
    if (!_ready) return;
    _applyAtlas();
    // Em modal, apenas a cura continua rodando.
    if (ctrl.modal) {
      _bumpDir = null;
      _player.walkT = 0;
      _updateHealSequence(dt);
      return;
    }
    dt = min(dt, 0.05);
    _time += dt;
    ctrl.tickPlayTime(dt);
    if (_fishing) _fishingT += dt;

    _fxClock.tick(dt);
    _updateHealSequence(dt);
    if (_npcs.any((a) => a.def != null && _npcHidden(a.def!))) {
      syncNpcs();
    }
    // Avança passo e animação de cada NPC.
    for (final n in _npcs) {
      _advanceNpcStep(n, dt);
    }

    if (_encounterActive) {
      _encounterT += dt;
      if (_encounterT >= _encounterTransition.seconds) {
        _encounterActive = false;
        _encounterT = 0;
        final then = _encounterThen;
        _encounterThen = null;
        then?.call();
      }
    }

    if (_alertNpc != null) {
      _alertTimer -= dt;
      final n = _alertNpc!;
      if (!n.moving) {
        final dx = _player.x - n.x, dy = _player.y - n.y;
        if (dx.abs() + dy.abs() <= 1 || _alertTimer <= 0) {
          final d = _alertTrainer;
          _alertNpc = null;
          _alertTrainer = null;
          _alertTimer = 0;
          _alertStep = 0;
          if (d != null) ctrl.startTrainer(d);
        } else {
          _alertStep -= dt;
          if (_alertStep <= 0) {
            _alertStep = 0;
            _stepToward(n, dx, dy);
          }
        }
      }
    }

    if (!ctrl.modal &&
        !ctrl.scriptRunning &&
        !_transitioning &&
        !_encounterActive &&
        !_healing &&
        _alertNpc == null) {
      // NPCs vagam só quando o jogo está livre.
      for (final n in _npcs) {
        _updateWander(n, dt);
      }
    }

    if (_emoteTimer > 0) {
      _emoteTimer -= dt;
      if (_emoteTimer <= 0) {
        _emoteNpc = null;
        _emoteText = '';
      }
    }

    if (_pendingArrive && !ctrl.modal) {
      _pendingArrive = false;
      _arrived();
    }

    // Avança jogador por tile com tempo interpolado.
    if (_player.moving) {
      final duration = _hopping ? stepTime * 2 : _playerStepTime;
      _player.t += dt / duration;
      if (_player.t >= 1) {
        _player.t = 0;
        _player.moving = false;
        _player.x = _player.toX;
        _player.y = _player.toY;
        _hopping = false;
        if (ctrl.modal) {
          _pendingArrive = true;
        } else {
          _arrived();
        }
      }
    }

    // Input só é aceito quando ninguém está ocupado.
    final busy = _transitioning || _alertTimer > 0 || _encounterActive;
    if (!_player.moving &&
        !ctrl.modal &&
        !ctrl.scriptRunning &&
        !_pendingArrive &&
        !busy) {
      if (_spinnerPath.isNotEmpty) {
        final d = _spinnerPath.removeAt(0);
        _player.dir = d;
        final tx = _player.x + d.dx, ty = _player.y + d.dy;
        if (_canWalk(tx, ty)) {
          _prevX = _player.x;
          _prevY = _player.y;
          _hopping = false;
          _player.toX = tx;
          _player.toY = ty;
          _player.moving = true;
          _player.t = 0;
          _bumpDir = null;
        } else {
          _spinnerPath.clear();
        }
        _updateCamera();
        return;
      }
      // Direção segurada mantém o jogador andando.
      final d = ctrl.input.heldDir;
      if (d != null) {
        _player.dir = d;
        final tx = _player.x + d.dx, ty = _player.y + d.dy;
        if (_canWalk(tx, ty)) {
          _prevX = _player.x;
          _prevY = _player.y;
          _hopping = false;
          _player.toX = tx;
          _player.toY = ty;
          _player.moving = true;
          _player.t = 0;
          _bumpDir = null;
        } else if (!map.inBounds(tx, ty) && _tryCrossConnection(d)) {
          _bumpDir = null;
        } else if (_tryLedgeHop(d)) {
          _bumpDir = null;
        } else if (_tryPushBoulder(d)) {
          _bumpDir = null;
        } else if (_bumpDir != d) {
          // Bateu na parede/NPC: anda no lugar e toca o som uma vez por
          // direção, sem vibrar sem parar.
          _bumpDir = d;
          AudioService.instance.sfx('sfx_collision');
          unawaited(Haptics.light());
        }
      } else {
        _bumpDir = null;
      }
    }
    // Tempo de caminhada alimenta a animação dos pés.
    if (_player.moving || _bumping) {
      _player.walkT += dt;
    } else {
      _player.walkT = 0;
    }
    _updateCamera();
  }

  // Inicia fade de entrada e avisa ao terminar.
  void _startFadeIn({Completer<void>? completer}) {
    if (_fadeTimeline != null) {
      if (completer != null && !completer.isCompleted) completer.complete();
      return;
    }
    final fade = FadeTimeline(
      out: false,
      totalFrames: FxTimings.fadeIn,
      onComplete: () {
        _fadeTimeline = null;
        if (completer != null && !completer.isCompleted) completer.complete();
      },
    );
    _fadeTimeline = fade;
    fade.start(_fxClock);
  }

  // Inicia fade de saída e chama callback no fim.
  void _startFadeOut({
    bool autoIn = false,
    void Function()? then,
    Completer<void>? completer,
  }) {
    if (_fadeTimeline != null) {
      if (completer != null && !completer.isCompleted) completer.complete();
      return;
    }
    _pendingWarp = then;
    final fade = FadeTimeline(
      out: true,
      totalFrames: FxTimings.fadeOut,
      onComplete: () {
        final cb = _pendingWarp;
        _pendingWarp = null;
        _fadeTimeline = null;
        cb?.call();
        if (autoIn) {
          _startFadeIn();
        } else if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
      },
    );
    _fadeTimeline = fade;
    fade.start(_fxClock);
  }

  /// Usado pelos scripts (fadeOut/fadeIn) via controller.
  Future<void> scriptFade(bool out) {
    if (ctrl.state.options['battleAnimations'] == false) {
      _fadeTimeline?.cancel();
      _fadeTimeline = null;
      return Future.value();
    }
    final completer = Completer<void>();
    if (out) {
      _startFadeOut(completer: completer);
    } else {
      _startFadeIn(completer: completer);
    }
    return completer.future;
  }

  // Testa colisão, água e NPCs na casa de destino.
  bool _canWalk(int x, int y) {
    if (!map.inBounds(x, y)) return false;
    if (map.isSolid(x, y) &&
        !(map.isWater(x, y) && FieldMoves.canSurf(ctrl.state))) {
      return false;
    }
    for (final n in _npcs) {
      if (n.x == x && n.y == y) return false;
    }
    return true;
  }

  Map<String, dynamic>? _connectionFor(Dir d) {
    final raw = map.properties['connections'];
    if (raw is! List) return null;
    final direction = switch (d) {
      Dir.up => 'north',
      Dir.down => 'south',
      Dir.left => 'west',
      Dir.right => 'east',
    };
    for (final c in raw) {
      if (c is Map && c['direction'] == direction) {
        return Map<String, dynamic>.from(c);
      }
    }
    return null;
  }

  /// Atravessa a borda para o mapa conectado (Gen 1 não usa fade aqui, mas o
  /// fluxo de warp reaproveita o carregamento e a câmera).
  bool _tryCrossConnection(Dir d) {
    final c = _connectionFor(d);
    if (c == null) return false;
    final targetId = c['target']?.toString().toLowerCase();
    if (targetId == null || !Maps.all.containsKey(targetId)) return false;
    final target = Maps.get(targetId);
    final entry = connectionEntry(
      target: target,
      direction: c['direction'] as String,
      offset: (c['offset'] as num?)?.toInt() ?? 0,
      x: _player.x,
      y: _player.y,
    );
    if (entry == null) return false;
    final solid = target.isSolid(entry.x, entry.y);
    final surfable =
        target.isWater(entry.x, entry.y) && FieldMoves.canSurf(ctrl.state);
    if (solid && !surfable) return false;
    _crossTo(targetId, entry.x, entry.y, d);
    return true;
  }

  /// Troca de mapa ao cruzar uma borda. O Red rola os dois mapas; aqui a troca
  /// é imediata e sem fade/SFX de warp, com o jogador já no tile do outro lado.
  void _crossTo(String id, int x, int y, Dir d) {
    ctrl.tickDaycareStep();
    _loadMap(id);
    _player
      ..x = x
      ..y = y
      ..toX = x
      ..toY = y
      ..dir = d
      ..moving = false
      ..t = 0
      ..walkT = 0;
    _prevX = x;
    _prevY = y;
    _updateCamera();
    ctrl.onMapEntered(id);
  }

  /// Os guardas de Saffron bloqueiam a passagem até receberem uma bebida.
  /// A flag é global (`BIT_GAVE_SAFFRON_GUARDS_DRINK`): uma bebida libera as
  /// quatro portas.
  bool _blockSaffronGate() {
    final cells = _saffronGateBlocks[map.id];
    if (cells == null || !cells.contains('${_player.x},${_player.y}')) {
      return false;
    }
    if (ctrl.saffronGuardDrinkGiven) return false;
    if (ctrl.tryGiveSaffronGuardDrink()) return true;
    _player
      ..x = _prevX
      ..y = _prevY
      ..toX = _prevX
      ..toY = _prevY
      ..dir = _player.dir.opposite;
    ctrl.showDialog([
      'Estou de guarda aqui\nhoje. Nossa, como\nestou com sede!',
      'Ah, espere aí!\nEssa passagem está\nbloqueada.',
    ]);
    return true;
  }

  void _revertPlayer() {
    _player
      ..x = _prevX
      ..y = _prevY
      ..toX = _prevX
      ..toY = _prevY
      ..dir = _player.dir.opposite;
  }

  /// Bloqueios de história de Viridian City: velho dormindo ao norte antes da
  /// Pokédex e portas do Ginásio sem as sete primeiras insígnias.
  bool _blockViridianStory() {
    if (map.id != 'viridian_city') return false;
    if (_player.x == 19 &&
        _player.y == 9 &&
        !ctrl.state.flags.contains('event_got_pokedex')) {
      _revertPlayer();
      _player.dir = Dir.down;
      AudioService.instance.sfx('sfx_menu_error');
      ctrl.showDialog([
        Data.string(
            'viridian_old_man_private_1', 'Você não pode\npassar por aqui!'),
        Data.string(
            'viridian_old_man_private_2', 'É uma propriedade\nprivada!'),
      ]);
      return true;
    }
    if (_player.x == 32 &&
        _player.y == 8 &&
        !viridianGymOpen(ctrl.state.badges)) {
      _revertPlayer();
      _player.dir = Dir.down;
      AudioService.instance.sfx('sfx_menu_error');
      ctrl.showDialog([
        Data.string(
            'viridian_gym_locked', 'As portas do GINÁSIO\nestão trancadas...'),
      ]);
      return true;
    }
    return false;
  }

  /// `PewterCityCheckPlayerLeavingEastScript`: antes de Brock, o Jovem
  /// impede a saída leste de Pewter e chama para o Ginásio.
  bool _blockPewterStory() {
    if (map.id != 'pewter_city' ||
        pewterEastOpen(ctrl.state.badges, ctrl.state.flags)) {
      return false;
    }
    const gateCells = {'35,17', '36,17', '37,18', '37,19'};
    if (!gateCells.contains('${_player.x},${_player.y}')) return false;
    _revertPlayer();
    AudioService.instance.sfx('sfx_menu_error');
    ctrl.showDialog([
      Data.string(
        'pewter_youngster_follow',
        'Você é um treina-\ndor, certo? BROCK\nestá procurando\npor novos\ndesafiantes!\nMe siga!',
      ),
      Data.string(
        'pewter_youngster_go',
        'Se você tiver o\nnecessário, vá\nenfrentar o BROCK!',
      ),
    ]);
    return true;
  }

  /// Marinheiro do S.S. Anne em Vermilion City: ao tentar descer para o cais
  /// em (18,30), confere o BILHETE S.S. e devolve o jogador para cima quando
  /// não pode embarcar. Depois que o navio parte, o cais fica interditado.
  bool _blockVermilionStory() {
    if (map.id != 'vermilion_city' ||
        _player.x != 18 ||
        _player.y != 30 ||
        _player.dir != Dir.down) {
      return false;
    }
    if (ctrl.state.flags.contains('event_ss_anne_left')) {
      ctrl.showDialog(
        [Data.string('vermilion_sailor_departed', 'O navio já partiu.')],
        onDone: stepPlayerUp,
      );
      return true;
    }
    final question = Data.string(
      'vermilion_sailor_ticket_q',
      'Bem-vindo ao S.S. St.ANA!\n\nCom licença, você tem\num bilhete?',
    );
    if (ctrl.state.itemCount('s_s_ticket') > 0) {
      ctrl.showDialog([
        question,
        Data.string(
          'vermilion_sailor_ticket_ok',
          '<PLAYER> mostrou\no BILHETE S.S.!\n\nÓtimo! Bem-vindo\nao S.S. St.ANA!',
        ),
      ]);
      return true;
    }
    ctrl.showDialog(
      [
        question,
        Data.string(
          'vermilion_sailor_no_ticket',
          '<PLAYER> não tem\no BILHETE S.S.\nnecessário.\n\nDesculpe!\n\nVocê precisa de um\nbilhete para embarcar.',
        ),
      ],
      onDone: stepPlayerUp,
    );
    return true;
  }

  /// Portões da Ciclovia (bicicleta), Rota 22 (Rocha) e Rota 23 (insígnias).
  bool _blockRouteGates() {
    final cell = '${_player.x},${_player.y}';
    final bikeCells = _bicycleGateBlocks[map.id];
    if (bikeCells != null &&
        bikeCells.contains(cell) &&
        !FieldMoves.hasBicycle(ctrl.state)) {
      _revertPlayer();
      AudioService.instance.sfx('sfx_menu_error');
      ctrl.showDialog(map.id == 'route_16_gate_1f'
          ? ['Espere um pouco!', 'Não são permitidos\npedestres na\nCICLOVIA!']
          : [
              'Com licença!',
              'Você precisa de uma\nBICICLETA para a\nCICLOVIA!'
            ]);
      return true;
    }

    if (map.id == 'route_22_gate' &&
        _route22GateCells.contains(cell) &&
        !ctrl.state.hasBadge(0)) {
      _revertPlayer();
      ctrl.route22GateCheck();
      return true;
    }

    if (map.id == 'route_23') {
      final badge = route23BadgeRows[_player.y];
      if (badge != null && (_player.y != 35 || _player.x < 14)) {
        final flag = route23PassedBadgeFlags[badge]!;
        if (!ctrl.state.flags.contains(flag)) {
          final ok = ctrl.state.hasBadge(badge);
          if (!ok) _revertPlayer();
          ctrl.route23CheckBadge(badge);
          if (!ok) return true;
        }
      }
    }
    return false;
  }

  // Executa eventos ao concluir um passo.
  void _arrived() {
    if (map.id == 'pallet_town' &&
        _player.y == 1 &&
        !ctrl.state.flags.contains(followedOakIntoLabFlag)) {
      ctrl.input.clearHeld();
      ctrl.state.flags.add(oakAppearedInPalletFlag);
      syncNpcs();
      AudioService.instance.playBgm('bgm_meetprofoak');
      unawaited(ctrl.runScript('gen1_pallettownoak'));
      return;
    }
    if (map.id == 'oaks_lab' &&
        !OakQuest.starterChosen(ctrl.state.flags) &&
        ctrl.state.flags.contains(oakAskedToChooseMonFlag)) {
      if (_player.y == 6 && _player.dir == Dir.down) {
        _revertPlayer();
        ctrl.showDialog([
          'OAK: Ei! Não vá embora ainda!',
          'Escolha um POKéMON primeiro!',
        ]);
        return;
      }
    }
    if (ctrl.tickOverworldPoison()) return;
    ctrl.state.tickRepel();
    ctrl.tickDaycareStep();
    if (ctrl.tickSafariStep()) return;
    if (map.id == 'vermilion_dock' &&
        _player.x == 14 &&
        _player.y == 0 &&
        ctrl.state.flags.contains('event_got_hm01') &&
        !ctrl.state.flags.contains('event_ss_anne_left')) {
      ctrl.state.flags.add('event_ss_anne_left');
      AudioService.instance.sfx('sfx_ss_anne_horn');
    }
    // Warps levam a outro mapa com fade e som.
    final w = map.warpAt(_player.x, _player.y);
    if (w != null) {
      if (map.id == 'vermilion_dock' &&
          w.toMap == 'ss_anne_1f' &&
          ctrl.state.flags.contains('event_ss_anne_left')) {
        _revertPlayer();
        ctrl.showDialog(
          [Data.string('vermilion_sailor_departed', 'O navio já partiu.')],
        );
        return;
      }
      if (map.id == 'oaks_lab' &&
          w.toMap == 'pallet_town' &&
          !OakQuest.starterChosen(ctrl.state.flags) &&
          ctrl.state.flags.contains(oakAskedToChooseMonFlag)) {
        _revertPlayer();
        ctrl.showDialog([
          'OAK: Ei! Não vá embora ainda!',
          'Escolha um POKéMON primeiro!',
        ]);
        return;
      }
      // Requisitos faltando bloqueiam a passagem.
      final missingFlag =
          w.requires != null && !ctrl.state.flags.contains(w.requires);
      final missingItem =
          w.requiresItem != null && ctrl.state.itemCount(w.requiresItem!) <= 0;
      if (missingFlag || missingItem) {
        _player.x = _prevX;
        _player.y = _prevY;
        _player.toX = _prevX;
        _player.toY = _prevY;
        _player.dir = _player.dir.opposite;
        ctrl.showDialog([w.blockedText ?? '...']);
        return;
      }
      if (map.id == 'safari_zone_gate' &&
          w.toMap == 'safari_zone_center' &&
          !ctrl.safariActive) {
        _player.x = _prevX;
        _player.y = _prevY;
        _player.toX = _prevX;
        _player.toY = _prevY;
        _player.dir = _player.dir.opposite;
        ctrl.promptSafariGate();
        return;
      }
      _warpTo(w.toMap, w.toX, w.toY, w.toDir);
      return;
    }

    if (_blockSaffronGate()) return;
    if (_blockViridianStory()) return;
    if (_blockPewterStory()) return;
    if (_blockVermilionStory()) return;
    if (_blockRouteGates()) return;
    if (map.id == 'fighting_dojo' &&
        _player.x == 4 &&
        _player.y == 3 &&
        !ctrl.state.flags.contains('event_beat_karate_master') &&
        !ctrl.state.flags.contains('beat:trainer_fighting_dojo_5_3') &&
        !ctrl.state.flags.contains('event_defeated_fighting_dojo')) {
      final master = map.npcs.where(
        (n) => n.properties['textId'] == 'TEXT_FIGHTINGDOJO_KARATE_MASTER',
      );
      if (master.isNotEmpty) {
        ctrl.input.clearHeld();
        _player.dir = Dir.right;
        ctrl.faceNpc('TEXT_FIGHTINGDOJO_KARATE_MASTER', 'left');
        ctrl.interactNpc(master.first, playerX: _player.x, playerY: _player.y);
        return;
      }
    }
    if (map.id == 'museum_1f' &&
        _player.y == 4 &&
        (_player.x == 9 || _player.x == 10)) {
      ctrl.museumTileTrigger();
      if (ctrl.dialog != null) return;
    }

    // Gatilho fixo dispara script uma única vez.
    final trigger = map.triggerAt(_player.x, _player.y);
    if (trigger != null &&
        (trigger.onceFlag == null ||
            !ctrl.state.flags.contains(trigger.onceFlag))) {
      if (trigger.onceFlag != null) ctrl.state.flags.add(trigger.onceFlag!);
      ctrl.runScript(trigger.script);
      return;
    }

    if (_spinnerPath.isNotEmpty) return;
    final spinner = map.spinnerAt(_player.x, _player.y);
    if (spinner != null) {
      _spinnerPath.addAll(spinner);
      _bumpDir = null;
      return;
    }

    for (final n in _npcs) {
      final d = n.def!;
      if (d.role == NpcRole.trainer &&
          !ctrl.state.flags.contains('beat:${d.trainerId ?? d.id}') &&
          _sees(n)) {
        _alertNpc = n;
        _alertTrainer = d;
        _alertTimer = 3.0;
        _alertStep = FxTimings.trainerAlert / FxTimings.fps;
        AudioService.instance.sfx('sfx_alert');
        return;
      }
    }

    final method = encounterMethodFor(
      tallGrass: map.isTallGrass(_player.x, _player.y),
      water: map.isWater(_player.x, _player.y),
      surfUnlocked: FieldMoves.canSurf(ctrl.state),
      cave: map.battleBg == 'cave' &&
          (map.caveEncounterId != null || map.encounterId != null),
    );
    if (method != null) {
      final encounters = Data.encounters;
      final tableId = encounterTableIdFor(map, method);
      final table = encounters[tableId ?? map.encounterId ?? map.id];
      final rate = table?.rate ?? map.encounterRate;
      final hasPool =
          (table?.slots.isNotEmpty ?? false) || map.wildPool.isNotEmpty;
      if (hasPool && rate > 0 && _rng.nextInt(256) < rate) {
        ctrl.startWild(map, method: method);
      }
    }
  }

  bool _sees(_Actor n) {
    final d = n.def!;
    return trainerSeesPlayer(
      dir: n.dir,
      sight: d.sight,
      dx: _player.x - n.x,
      dy: _player.y - n.y,
    );
  }

  /// Move o treinador um tile na direção do jogador até ficar adjacente.
  void _stepToward(_Actor n, int dx, int dy) {
    final moves = <(int, int, Dir)>[];
    final sx = dx.sign, sy = dy.sign;
    if (dx.abs() >= dy.abs()) {
      if (sx != 0) moves.add((sx, 0, sx > 0 ? Dir.right : Dir.left));
      if (sy != 0) moves.add((0, sy, sy > 0 ? Dir.down : Dir.up));
    } else {
      if (sy != 0) moves.add((0, sy, sy > 0 ? Dir.down : Dir.up));
      if (sx != 0) moves.add((sx, 0, sx > 0 ? Dir.right : Dir.left));
    }
    for (final (mx, my, dir) in moves) {
      final tx = n.x + mx, ty = n.y + my;
      if (tx == _player.x && ty == _player.y) continue;
      if (!map.inBounds(tx, ty) || map.isSolid(tx, ty)) continue;
      if (_npcs.any((o) => o != n && o.x == tx && o.y == ty)) continue;
      n
        ..dir = dir
        ..toX = tx
        ..toY = ty
        ..moving = true
        ..t = 0;
      return;
    }
  }

  /// Direções permitidas pelo ``range`` do objeto do Red (STAY/WALK).
  static List<Dir> wanderDirs(String? range) => switch (range) {
        'UP' => const [Dir.up],
        'DOWN' => const [Dir.down],
        'LEFT' => const [Dir.left],
        'RIGHT' => const [Dir.right],
        'UP_DOWN' => const [Dir.up, Dir.down],
        'LEFT_RIGHT' => const [Dir.left, Dir.right],
        'ANY_DIR' => Dir.values,
        _ => const [],
      };

  /// Avança qualquer NPC em movimento (andar ambiente, treinador ou pedra).
  void _advanceNpcStep(_Actor n, double dt) {
    if (!n.moving) {
      n.walkT = 0;
      return;
    }
    final duration = n.sprite == 'boulder' ? stepTime : npcStepTime;
    n.t += dt / duration;
    n.walkT += dt;
    if (n.t >= 1) {
      n.t = 0;
      n.moving = false;
      n.x = n.toX;
      n.y = n.toY;
      n.walkT = 0;
    }
  }

  /// NPCs com `movement: WALK` dão passos curtos ao redor do ponto de origem,
  /// parando quando o jogador está em diálogo/batalha.
  void _updateWander(_Actor n, double dt) {
    final def = n.def;
    if (def == null ||
        def.role != NpcRole.talk ||
        def.properties['movement'] != 'WALK') {
      return;
    }
    if (n.moving) return;
    n.wanderT -= dt;
    if (n.wanderT > 0) return;
    n.wanderT = 1.2 + _rng.nextDouble() * 1.8;
    final dirs = wanderDirs(def.properties['range'] as String?);
    if (dirs.isEmpty) return;
    final d = dirs[_rng.nextInt(dirs.length)];
    n.dir = d;
    final tx = n.x + d.dx, ty = n.y + d.dy;
    if ((tx - n.homeX).abs() + (ty - n.homeY).abs() > 1) return;
    if (map.isSolid(tx, ty)) return;
    if (tx == _player.x && ty == _player.y) return;
    if (_npcs.any((o) => o != n && o.x == tx && o.y == ty)) return;
    n
      ..toX = tx
      ..toY = ty
      ..moving = true
      ..t = 0;
  }

  /// Pula um barranco na direção [d]: a casa do barranco é pulada e o jogador
  /// cai duas casas à frente, como os dois passos simulados do Red.
  bool _tryLedgeHop(Dir d) {
    final lx = _player.x + d.dx, ly = _player.y + d.dy;
    if (map.ledgeAt(lx, ly) != d) return false;
    final tx = lx + d.dx, ty = ly + d.dy;
    if (!_canWalk(tx, ty)) return false;
    _prevX = _player.x;
    _prevY = _player.y;
    _hopping = true;
    _player
      ..dir = d
      ..toX = tx
      ..toY = ty
      ..moving = true
      ..t = 0;
    AudioService.instance.sfx('sfx_ledge');
    return true;
  }

  /// Empurra uma pedra com FORÇA: a pedra e o jogador andam juntos uma casa.
  bool _tryPushBoulder(Dir d) {
    if (!FieldMoves.canStrength(ctrl.state)) return false;
    final tx = _player.x + d.dx, ty = _player.y + d.dy;
    _Actor? boulder;
    for (final n in _npcs) {
      if (n.x == tx && n.y == ty && n.def != null && isBoulderNpc(n.def!)) {
        boulder = n;
        break;
      }
    }
    if (boulder == null) return false;
    final dest = boulderDestination(
      map: map,
      x: boulder.x,
      y: boulder.y,
      dx: d.dx,
      dy: d.dy,
    );
    if (dest == null) return false;
    if (map.isSolid(dest.x, dest.y)) return false;
    if (dest.x == _player.x && dest.y == _player.y) return false;
    if (_npcs.any((o) => o != boulder && o.x == dest.x && o.y == dest.y)) {
      return false;
    }

    boulder
      ..dir = d
      ..toX = dest.x
      ..toY = dest.y
      ..moving = true
      ..t = 0;

    _prevX = _player.x;
    _prevY = _player.y;
    _player
      ..dir = d
      ..toX = tx
      ..toY = ty
      ..moving = true
      ..t = 0;
    AudioService.instance.sfx('sfx_strength');
    return true;
  }

  // Troca de mapa com fade, som e reposicionamento.
  void _warpTo(String id, int x, int y, Dir d) {
    if (_transitioning) return;
    AudioService.instance.sfx('sfx_warp');
    _startFadeOut(
      autoIn: true,
      then: () {
        _loadMap(id);
        _player
          ..x = x
          ..y = y
          ..toX = x
          ..toY = y
          ..dir = d
          ..moving = false
          ..t = 0
          ..walkT = 0;
        _prevX = x;
        _prevY = y;
        _updateCamera();
        ctrl.onMapEntered(id);
      },
    );
  }

  void warpToNamed(String id, int x, int y, String dir) =>
      _warpTo(id, x, y, DirX.fromName(dir));

  /// Recarrega o mapa atual sem transição (QA: restaura estáticos/NPCs).
  void reloadMapForTest() {
    if (!_ready) return;
    _loadMap(ctrl.state.mapId);
    _player.walkT = 0;
    _updateCamera();
  }

  /// Posiciona o jogador instantaneamente (testes de interação).
  void debugPlace(int x, int y, Dir dir) {
    if (!_ready) return;
    _bumpDir = null;
    _player
      ..x = x
      ..y = y
      ..toX = x
      ..toY = y
      ..dir = dir
      ..moving = false
      ..t = 0
      ..walkT = 0;
    _prevX = x;
    _prevY = y;
    _updateCamera();
  }

  /// Empurra o jogador um tile para cima (recuo do marinheiro do S.S. Anne).
  void stepPlayerUp() {
    if (!_ready || _player.moving || ctrl.modal) return;
    final tx = _player.x, ty = _player.y - 1;
    if (!_canWalk(tx, ty)) return;
    _prevX = _player.x;
    _prevY = _player.y;
    _player
      ..dir = Dir.up
      ..toX = tx
      ..toY = ty
      ..moving = true
      ..t = 0;
    _bumpDir = null;
  }

  /// Empurra o jogador um tile para baixo (recuo dos textos do Red, como a
  /// recusa do ingresso do Museu de Pewter).
  void stepPlayerDown() {
    if (!_ready || _player.moving || ctrl.modal) return;
    final tx = _player.x, ty = _player.y + 1;
    if (!_canWalk(tx, ty)) return;
    _prevX = _player.x;
    _prevY = _player.y;
    _player
      ..dir = Dir.down
      ..toX = tx
      ..toY = ty
      ..moving = true
      ..t = 0;
    _bumpDir = null;
  }

  /// Carrega outro mapa sem transição e posiciona o jogador (testes).
  void debugLoadMap(String id, int x, int y, Dir dir) {
    if (!_ready) return;
    _loadMap(id);
    debugPlace(x, y, dir);
    syncState();
  }

  /// Usado após derrota para voltar ao Centro de Cura.
  void teleport(String id, int x, int y) => _warpTo(id, x, y, Dir.down);

  /// Troca de mapa imediata usada pelo blackout sob a tela preta.
  void teleportImmediate(String id, int x, int y) {
    if (!_ready) {
      syncState();
      return;
    }
    _fadeTimeline?.cancel();
    _fadeTimeline = null;
    _pendingWarp = null;
    _encounterActive = false;
    _encounterThen = null;
    _alertNpc = null;
    _alertTrainer = null;
    _alertTimer = 0;
    _bumpDir = null;
    _spinnerPath.clear();
    if (Maps.all.containsKey(id)) _loadMap(id);
    _player
      ..x = x
      ..y = y
      ..toX = x
      ..toY = y
      ..dir = Dir.down
      ..moving = false
      ..t = 0
      ..walkT = 0;
    _prevX = x;
    _prevY = y;
    _updateCamera();
    syncState();
  }

  void setBlackoutScreen(bool active) => _blackoutScreen = active;

  void flashPoison() => _poisonFlashUntil = _fxClock.frame + 4;

  /// Transição de encontro: congela o jogador, toca o aviso e o cry,
  /// pisca a tela na paleta do [kind] e só então chama [then] (início da
  /// batalha).
  void startEncounter(
    String species,
    void Function() then, {
    EncounterKind kind = EncounterKind.wild,
  }) {
    if (_encounterActive || _transitioning) {
      then();
      return;
    }
    final transition = EncounterTransition.of(kind);
    _encounterActive = true;
    _encounterT = 0;
    _encounterThen = then;
    _encounterTransition = transition;
    AudioService.instance.sfx('sfx_encounter', priority: 95);
    if (transition.trainerAlert) {
      AudioService.instance.sfx('sfx_alert', priority: 70);
    }
    if (species.isNotEmpty) {
      AudioService.instance.cry(species, priority: 96);
    }
  }

  void startFishingAnim() {
    _fishing = true;
    _fishingT = 0;
    _fishingDir = _player.dir;
  }

  void stopFishingAnim() {
    _fishing = false;
    _fishingT = 0;
  }

  void showPlayerEmote(String emote) {
    _emoteNpc = _player;
    _emoteText = emote;
    _emoteTimer = 1.2;
  }

  void faceNpc(String npcId, String dir) {
    final facing = DirX.fromName(dir);
    for (final n in _npcs) {
      if (n.def?.id == npcId ||
          n.def?.properties['textId']?.toString() == npcId) {
        n.dir = facing;
        return;
      }
    }
  }

  void showEmote(String npcId, String emote) {
    for (final n in _npcs) {
      if (n.def?.id == npcId) {
        _emoteNpc = n;
        _emoteText = emote;
        _emoteTimer = 1.2;
        return;
      }
    }
  }

  // Interage com o tile à frente ao apertar A.
  void interact() {
    if (!_ready || _player.moving || ctrl.modal || ctrl.scriptRunning) return;
    final tx = _player.x + _player.dir.dx, ty = _player.y + _player.dir.dy;

    // Evento oculto tem prioridade na interação.
    final hidden = map.hiddenEventAt(tx, ty);
    if (hidden != null && _dispatchHiddenEvent(hidden)) return;

    // Porta de cartão-chave abre se houver o item.
    final cardDoor = map.cardKeyDoorAt(tx, ty);
    if (cardDoor != null && !ctrl.state.flags.contains(cardDoor.flag)) {
      if (ctrl.state.itemCount('card_key') <= 0) {
        AudioService.instance.sfx('sfx_menu_error');
        ctrl.showDialog(['Droga! Precisa de um\nCARTÃO-CHAVE!']);
      } else {
        ctrl.state.flags.add(cardDoor.flag);
        map.openCardKeyDoor(cardDoor);
        AudioService.instance.sfx('sfx_item');
        ctrl.showDialog([
          'Bingo!',
          'O CARTÃO-CHAVE\nabriu a porta!',
        ]);
      }
      return;
    }

    // Item no chão pode ser pego uma vez.
    final item = map.itemAt(tx, ty);
    if (item != null) {
      if (!floorItemVisible(item, ctrl.state.flags)) return;
      if (item.flag == null || !ctrl.state.flags.contains(item.flag)) {
        if (item.flag != null) ctrl.state.flags.add(item.flag!);
        if (item.script != null && item.script!.isNotEmpty) {
          ctrl.runScript(item.script!);
          return;
        }
        ctrl.giveItem(item.itemId, item.count);
        final itemDef = Data.items[item.itemId];
        final name = itemDef?.name ?? item.itemId;
        if (!(itemDef?.isKey ?? false)) {
          AudioService.instance.sfx('sfx_item');
        }
        ctrl.showDialog(['Você achou $name!'], iconAsset: itemDef?.iconAsset);
        return;
      }
    }

    // Fala com NPC ou empurra pedra à frente.
    for (final n in _npcs) {
      if (n.x == tx && n.y == ty) {
        n.dir = _player.dir.opposite;
        final def = n.def!;
        if (isBoulderNpc(def)) {
          ctrl.showDialog(['Isto exige FORÇA para mover!']);
          return;
        }
        ctrl.interactNpc(def, playerX: _player.x, playerY: _player.y);
        return;
      }
    }

    // No Red, balcões (tiles de "talking over") estendem o alcance da
    // interação para dois tiles: fala-se com o atendente atrás do balcão.
    if (map.isSolid(tx, ty)) {
      final bx = tx + _player.dir.dx, by = ty + _player.dir.dy;
      for (final n in _npcs) {
        if (n.x == bx && n.y == by) {
          n.dir = _player.dir.opposite;
          final def = n.def!;
          if (isBoulderNpc(def)) return;
          ctrl.interactNpc(def, playerX: _player.x, playerY: _player.y);
          return;
        }
      }
    }

    // Árvore precisa de CORTE para ser removida.
    final tree = map.cutTreeAt(tx, ty);
    if (tree != null) {
      if (!FieldMoves.canCut(ctrl.state)) {
        ctrl.showDialog(['Isto precisa de CORTE!']);
        return;
      }
      map.cutTree(tree);
      AudioService.instance.sfx('sfx_cut');
      ctrl.showDialog(['Usou CORTE!']);
      return;
    }

    // Água à frente permite iniciar a pesca.
    if (map.isWater(tx, ty) &&
        !map.isWater(_player.x, _player.y) &&
        FieldMoves.canFish(ctrl.state)) {
      ctrl.startFishing(map);
      return;
    }

    // Placas e textos disparam scripts ou diálogos.
    final signScript = map.signScripts['$tx,$ty'];
    if (signScript != null) {
      ctrl.runScript(signScript, textId: map.signTextIds['$tx,$ty']);
      return;
    }
    final signTextId = map.signTextIds['$tx,$ty'];
    if (signTextId == 'TEXT_CELADONMARTELEVATOR') {
      ctrl.openCeladonMartElevator();
      return;
    }
    if (ctrl.isVendingMachineTextId(signTextId)) {
      ctrl.openVendingMachine();
      return;
    }
    final prizeVendor = Data.prizeVendorForTextId(signTextId);
    if (prizeVendor != null) {
      ctrl.openPrizeVendor(prizeVendor);
      return;
    }
    final boundScript = Scripts.scriptForTextId(signTextId);
    if (boundScript != null) {
      ctrl.runScript(boundScript, textId: signTextId);
      return;
    }
    final sign = map.signs['$tx,$ty'];
    if (sign != null) {
      ctrl.showDialog([sign]);
    }
  }

  // PC da casa do Bill tem evento especial.
  void _useBillsHousePc() {
    if (map.id != 'bills_house') {
      ctrl.openPc();
      return;
    }
    final flags = ctrl.state.flags;
    final left = flags.contains('event_left_bills_house_after_helping');
    final used = flags.contains('event_used_cell_separator_on_bill');
    final said = flags.contains('event_bill_said_use_cell_separator');
    if (!left && said && !used) {
      ctrl.showDialog(
        [
          '<PLAYER> iniciou o\n'
              'Separador de\n'
              'Células do\n'
              'TELEPORTER!',
        ],
        onDone: () {
          AudioService.instance.sfx('sfx_switch');
          AudioService.instance.sfx('sfx_shrink');
          flags
            ..add('event_used_cell_separator_on_bill')
            ..add('event_met_bill_2')
            ..add('event_met_bill');
          syncNpcs();
        },
      );
      return;
    }
    if (!left) {
      ctrl.showDialog(['TELEPORTER está\nexibido no monitor\ndo PC.']);
      return;
    }
    ctrl.openPc();
  }

  /// Executa um evento oculto. Devolve `true` quando consumiu o A.
  bool _dispatchHiddenEvent(HiddenEvent hidden) {
    // Alguns eventos exigem encarar certa direção.
    final facing = requiredHiddenFacing(hidden.function, hidden.arg);
    if (facing != null && _player.dir != facing) return false;

    switch (hidden.function) {
      case 'HiddenItems':
        final itemId = hidden.arg?.toString() ?? '';
        final flag = hiddenItemFlag(map.id, hidden);
        if (itemId.isEmpty || ctrl.state.flags.contains(flag)) return false;
        ctrl.state.flags.add(flag);
        ctrl.giveItem(itemId, 1);
        final itemDef = Data.items[itemId];
        final name = itemDef?.name ?? itemId;
        if (!(itemDef?.isKey ?? false)) {
          AudioService.instance.sfx('sfx_item');
        }
        ctrl.showDialog(['Você achou $name!'], iconAsset: itemDef?.iconAsset);
        return true;
      case 'HiddenCoins':
        return _pickHiddenCoins(hidden);
      case 'StartSlotMachine':
        return _useSlotMachine(hidden);
      case 'GymTrashScript':
        _useTrashCan((hidden.arg as num?)?.toInt() ?? 0);
        return true;
      case 'PrintTrashText':
        ctrl.showDialog(['Só tem lixo aqui.']);
        return true;
      case 'GymStatues':
        ctrl.showDialog(_statueLines());
        return true;
      case 'OpenPokemonCenterPC':
      case 'OpenRedsPC':
        ctrl.openPc();
        return true;
      case 'BillsHousePC':
        _useBillsHousePc();
        return true;
      case 'PrintBenchGuyText':
        ctrl.showDialog(_benchGuyLines());
        return true;
      case 'DisplayOakLabRightPoster':
        ctrl.showDialog(
          ctrl.state.dexOwned.length >= 2
              ? ['Todos os tipos de POKéMON têm\nforças e fraquezas.']
              : ['A opção SALVAR fica\nna tela do MENU.'],
        );
        return true;
      case 'PrintCinnabarQuiz':
        return _useCinnabarQuiz(hidden.arg);
      case 'Mansion1Script_Switches':
      case 'Mansion2Script_Switches':
      case 'Mansion3Script_Switches':
      case 'Mansion4Script_Switches':
        _useMansionSwitch();
        return true;
      case 'Route15GateLeftBinoculars':
        AudioService.instance.cry('articuno', priority: 96);
        ctrl.showDialog([
          'Olhou pelos binóculos...',
          'Um grande pássaro\nbrilhante voa em\ndireção ao mar.',
        ]);
        return true;
      case 'AerodactylFossil':
        ctrl.showDialog([
          'FÓSSIL DE AERODACTYL',
          'Um POKéMON primitivo\ne raro.',
        ]);
        return true;
      case 'KabutopsFossil':
        ctrl.showDialog([
          'FÓSSIL DE KABUTOPS',
          'Um POKéMON primitivo\ne raro.',
        ]);
        return true;
      case 'CableClubLeftGameboy':
        if (_player.dir != Dir.right) return false;
        ctrl.showDialog(['Só um momento.']);
        return true;
      case 'CableClubRightGameboy':
        if (_player.dir != Dir.left) return false;
        ctrl.showDialog(['Só um momento.']);
        return true;
    }
    final lines = _staticHiddenLines(hidden.function);
    if (lines != null) {
      ctrl.showDialog(lines);
      return true;
    }
    return false;
  }

  List<String>? _staticHiddenLines(String function) => switch (function) {
        'PrintBookcaseText' => ['Cheio de livros sobre POKéMON!'],
        'PrintMagazinesText' => [
            'Revistas de POKéMON!',
            'Cadernos de POKéMON!',
            'Gráficos de POKéMON!',
          ],
        'PrintNewBikeText' => ['Uma BICICLETA nova e brilhante!'],
        'PrintFightingDojoText' => ['DOJÔ DE LUTA'],
        'PrintFightingDojoText2' => ['Inimigos por todo lado!'],
        'PrintFightingDojoText3' => ['Quem semeia vento\ncolhe tempestade!'],
        'PrintIndigoPlateauHQText' => [
            'PLATÔ INDIGO',
            'SEDE DA LIGA POKéMON',
          ],
        'PrintRedSNESText' => [
            '${ctrl.state.playerName} está jogando o SNES!',
            '...Tudo bem!',
            'Hora de ir!',
          ],
        'DisplayOakLabEmailText' => [
            'Há uma mensagem de e-mail aqui!',
            '...',
            'Chamando todos os treinadores POKéMON!',
            'Os melhores da LIGA POKéMON estão prontos!',
          ],
        'DisplayOakLabLeftPoster' => ['Aperte START para abrir o MENU!'],
        _ => null,
      };

  List<String> _benchGuyLines() {
    final maps = {
      'viridian_pokecenter': 'Os CENTROS POKéMON curam seus POKéMON cansados!',
      'pewter_pokecenter':
          'Aaah...\nQuando JIGGLYPUFF canta, os POKéMON ficam sonolentos...',
      'cerulean_pokecenter':
          'O BILL tem muitos POKéMON!\nEle também coleciona raros!',
      'lavender_pokecenter':
          'Dizem que CUBONE usa um crânio...\nAs pessoas pagam caro por um!',
      'vermilion_pokecenter':
          'Um POKéMON de nível alto é mais forte...\nMas todos têm fraquezas de tipo.',
      'celadon_pokecenter': 'Se eu tivesse uma BICICLETA, iria à CICLOVIA!',
      'fuchsia_pokecenter': 'Se você estuda POKéMON, visite a ZONA DO SAFÁRI!',
      'cinnabar_pokecenter':
          'POKéMON ainda aprendem golpes depois de cancelar a evolução.',
      'mt_moon_pokecenter': 'Se você tem muitos POKéMON, guarde-os no PC!',
      'rock_tunnel_pokecenter': 'Ouvi dizer que FANTASMAS assombram LAVENDER!',
      'celadon_hotel': 'Minha irmã me trouxe nestas férias!',
    };
    if (map.id == 'saffron_pokecenter') {
      return silphGiovanniDefeated(ctrl.state.flags)
          ? ['A EQUIPE ROCKET foi embora!\nPodemos sair em segurança!']
          : [
              'Seria ótimo se a ELITE DOS QUATRO viesse e derrubasse a EQUIPE ROCKET!'
            ];
    }
    return [
      maps[map.id] ?? 'O ar do SAFÁRI é ótimo para descansar!',
    ];
  }

  // Coleta moedas escondidas com flag única.
  bool _pickHiddenCoins(HiddenEvent hidden) {
    final state = ctrl.state;
    if (!state.hasCoinCase) {
      ctrl.showDialog(['É preciso uma COIN CASE!']);
      return true;
    }
    final flag = hiddenCoinFlag(map.id, hidden);
    final amount = hiddenCoinAmount(hidden.arg);
    if (amount == 0 || state.flags.contains(flag)) return false;
    state.flags.add(flag);
    state.addCoins(amount);
    AudioService.instance.sfx('sfx_coin');
    ctrl.showDialog(['Você achou $amount moedas!']);
    return true;
  }

  // Caça-níqueis exige Coin Case e fichas.
  bool _useSlotMachine(HiddenEvent hidden) {
    final arg = hidden.arg?.toString();
    final special = switch (arg) {
      'slots_outoforder' => 'FORA DE SERVIÇO\nEstá quebrada.',
      'slots_outtolunch' => 'FORA PARA O ALMOÇO\nEstá reservada.',
      'slots_someoneskeys' => 'Chaves de alguém!\nJá voltam.',
      _ => null,
    };
    if (special != null) {
      ctrl.showDialog([special]);
      return true;
    }
    final state = ctrl.state;
    if (!state.hasCoinCase) {
      ctrl.showDialog(['É preciso uma COIN CASE!']);
      return true;
    }
    if (state.coins <= 0) {
      ctrl.showDialog(['Você não tem moedas!']);
      return true;
    }
    ctrl.openSlots();
    return true;
  }

  // Quiz de Cinnabar abre o portão ao acertar.
  bool _useCinnabarQuiz(Object? rawArg) {
    final parts = rawArg?.toString().split('_') ?? const [];
    if (parts.length < 3) {
      ctrl.showDialog(['O quiz está quebrado.']);
      return true;
    }
    final answer = parts[0] == 'true' ? 1 : 0; // 0 = SIM, 1 = NÃO
    final index = int.tryParse(parts[2]) ?? 0;
    if (index < 1 || index > 6) return false;
    ctrl.showDialog(
      [
        'QUIZ POKéMON!',
        'Acerte e a porta abre!',
        'Erre e enfrente um treinador!',
        _cinnabarQuizQuestion(index),
      ],
      choices: ['SIM', 'NÃO'],
      onChoice: (choice) {
        if (choice != answer) {
          AudioService.instance.sfx('sfx_menu_error');
          ctrl.showDialog(['Resposta errada!']);
          return;
        }
        ctrl.state.flags.add(cinnabarGateFlag(index));
        map.applyGymGates(ctrl.state.flags);
        AudioService.instance.sfx('sfx_select');
        ctrl.showDialog(['Você acertou!', 'Pode passar!']);
      },
    );
    return true;
  }

  String _cinnabarQuizQuestion(int index) => switch (index) {
        1 => 'CATERPIE evolui para BUTTERFREE?',
        2 => 'Existem 9 insígnias certificadas da LIGA?',
        3 => 'POLIWAG evolui 3 vezes?',
        4 => 'Golpes elétricos funcionam contra POKéMON de terra?',
        5 => 'POKéMON da mesma espécie e nível não são idênticos?',
        _ => 'TM28 contém TUMBA?',
      };

  // Interruptor da Mansão alterna portas secretas.
  void _useMansionSwitch() {
    ctrl.showDialog(
      ['Um interruptor secreto!', 'Apertar?'],
      choices: ['SIM', 'NÃO'],
      onChoice: (choice) {
        if (choice != 0) {
          ctrl.showDialog(['Ainda não!']);
          return;
        }
        final flags = ctrl.state.flags;
        if (!flags.add(mansionSwitchFlag)) {
          flags.remove(mansionSwitchFlag);
        }
        map.applySwitchDoors(on: flags.contains(mansionSwitchFlag));
        AudioService.instance.sfx('sfx_warp');
        ctrl.showDialog(['Quem não apertaria?']);
      },
    );
  }

  List<String> _statueLines() {
    final raw = map.properties['gym'];
    final city = raw is Map ? raw['city']?.toString() : null;
    final leader = raw is Map ? raw['leader']?.toString() : null;
    final badge = raw is Map ? (raw['badge'] as num?)?.toInt() : null;
    final won = badge != null && ctrl.state.hasBadge(badge);
    final winners = won
        ? '${ctrl.state.rivalName}\n${ctrl.state.playerName}'
        : ctrl.state.rivalName;
    return [
      '${city ?? map.name}\nGINÁSIO POKéMON\nLÍDER: ${leader ?? '???'}',
      'TREINADORES QUE VENCERAM:\n$winners',
    ];
  }

  /// Lixeiras do Ten. Surge: a 1ª trava sorteia uma lixeira; acertar abre a
  /// segunda, que sorteia uma vizinha; errar a segunda reinicia as travas.
  void _useTrashCan(int can) {
    final flags = ctrl.state.flags;
    if (flags.contains(trashSecondOpenedFlag)) {
      ctrl.showDialog(['Só tem lixo aqui.']);
      return;
    }
    if (!flags.contains(trashFirstOpenedFlag)) {
      var first = trashCanTarget(flags, trashFirstPrefix);
      if (first == null) {
        first = _rng.nextInt(gymTrashCans.length);
        setTrashCanTarget(flags, trashFirstPrefix, first);
      }
      if (can != first) {
        ctrl.showDialog(['Só tem lixo aqui.']);
        return;
      }
      flags.add(trashFirstOpenedFlag);
      setTrashCanTarget(
        flags,
        trashSecondPrefix,
        trashSecondCan(can, _rng.nextInt(16)),
      );
      AudioService.instance.sfx('sfx_select');
      ctrl.showDialog([
        'Tem um interruptor sob o lixo!',
        'A 1ª trava elétrica abriu!',
      ]);
      return;
    }

    final second = trashCanTarget(flags, trashSecondPrefix);
    if (can == second) {
      flags.add(trashSecondOpenedFlag);
      map.setDoor(closed: false);
      AudioService.instance.sfx('sfx_warp');
      ctrl.showDialog([
        'A 2ª trava elétrica abriu!',
        'A porta motorizada abriu!',
      ]);
      return;
    }

    flags.remove(trashFirstOpenedFlag);
    flags.removeWhere((f) => f.startsWith(trashSecondPrefix));
    setTrashCanTarget(
      flags,
      trashFirstPrefix,
      _rng.nextInt(gymTrashCans.length),
    );
    ctrl.showDialog([
      'Só tem lixo aqui.',
      'As travas elétricas foram reiniciadas!',
    ]);
  }

  /// Copia a posição atual para o estado salvável.
  void syncState() {
    final s = ctrl.state;
    s.mapId = map.id;
    s.x = _player.x;
    s.y = _player.y;
    s.dir = _player.dir.index;
  }

  String get playerFacing => _player.dir.name;

  /// Reaplica portas/interruptores após um script alterar flags.
  void applyFlagTiles() {
    map.setDoor(closed: !ctrl.state.flags.contains(trashSecondOpenedFlag));
    map.applySwitchDoors(on: ctrl.state.flags.contains(mansionSwitchFlag));
    map.applyGymGates(ctrl.state.flags);
    map.applyCardKeyDoors(ctrl.state.flags);
  }

  // Centraliza câmera no jogador dentro dos limites.
  void _updateCamera() {
    final px = _player.drawX + 8, py = _player.drawY + 8;
    final mw = map.width * 16.0, mh = map.height * 16.0;
    final view = _viewRect;
    final halfW = view.width > 0 ? view.width / 2 : 80.0;
    final halfH = view.height > 0 ? view.height / 2 : 72.0;
    final cx =
        mw <= halfW * 2 ? mw / 2 : px.clamp(halfW, mw - halfW).toDouble();
    final cy =
        mh <= halfH * 2 ? mh / 2 : py.clamp(halfH, mh - halfH).toDouble();
    camera.viewfinder.position = Vector2(cx, cy);
  }

  // -------------------------------------------------- máquina de cura
  bool get healing => _healing;
  (int, int)? get healMachine => _healMachine;

  /// Dispara a animação da máquina de cura (chamada pela enfermeira).
  void startHealMachine() {
    if (_healing) return;
    _Actor? nurse;
    // Encontra a enfermeira do Centro Pokémon.
    for (final n in _npcs) {
      if (n.def?.role == NpcRole.nurse) {
        nurse = n;
        break;
      }
    }
    if (nurse == null) return;
    _healing = true;
    _healT = 0;
    _healPartyCount = ctrl.state.team.length;
    _healLastLit = 0;
    _healJingle = false;
    _healMachine = (nurse.x - 2, nurse.y - 1);
    _healNurse = nurse;
    _nurseDir = nurse.dir;
    nurse.dir = Dir.left;
    AudioService.instance.sfx('sfx_healing_machine');
  }

  // Toca sons e encerra a sequência de cura.
  void _updateHealSequence(double dt) {
    if (_bowT > 0) {
      _bowT -= dt;
      if (_bowT <= 0) {
        _bowT = 0;
        _bowNurse = null;
      }
    }
    if (!_healing) return;
    _healT += dt;
    final count = _healPartyCount;
    final lit = WorldHealSequence.litBalls(_healT, count);
    if (lit > _healLastLit) {
      _healLastLit = lit;
      AudioService.instance.sfx('sfx_healing_machine');
    }
    if (!_healJingle && WorldHealSequence.flashing(_healT, count)) {
      _healJingle = true;
      AudioService.instance.playJingle('jingle_heal');
    }
    if (_healT >= WorldHealSequence.totalSecondsFor(count)) {
      _endHealSequence();
    }
  }

  // Finaliza cura e inclina a enfermeira.
  void _endHealSequence() {
    if (!_healing) return;
    _healing = false;
    _healT = 0;
    _healMachine = null;
    final nurse = _healNurse;
    final dir = _nurseDir;
    if (nurse != null && dir != null) {
      nurse.dir = dir;
      _bowNurse = nurse;
      _bowT = 0.6;
    }
    _healNurse = null;
    _nurseDir = null;
  }

  // ------------------------------------------------------------ desenho
  // Desenha tiles, objetos, atores e efeitos.
  void renderWorld(Canvas canvas) {
    if (!_ready) return;
    _shadowPaint.color = _c(0x50000000);
    _darkPaint.color = _c(0xA00A1220);
    _blackPaint.color = _c(0xFF000000);
    // Limita o desenho aos tiles visíveis na câmera.
    final view = _viewRect;
    final x0 = max(0, (view.left / 16).floor());
    final x1 = min(map.width - 1, (view.right / 16).ceil());
    final y0 = max(0, (view.top / 16).floor());
    final y1 = min(map.height - 1, (view.bottom / 16).ceil());

    // Primeira camada: chão e animações dos tiles.
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final idx = map.tileAt(x, y);
        if (idx < 0) continue;
        canvas.drawImageRect(
          _tiles,
          _render.source(idx),
          _render.destination(x, y),
          _paint,
        );
        if (idx == 3) {
          _drawWorldAnim(canvas, 'world_water', x, y,
              frame: waterAnimFrame(_time));
          final mask = _render.coastMask(x, y);
          if (mask != 0) {
            canvas.drawImageRect(
              _waterCoast,
              Rect.fromLTWH(
                (mask % 16) * 16.0,
                (mask ~/ 16) * 16.0,
                16,
                16,
              ),
              _render.destination(x, y),
              _paint,
            );
          }
        } else if (idx == 1) {
          _drawWorldAnim(canvas, 'world_grass', x, y);
        } else if (idx == 10) {
          _drawWorldAnim(canvas, 'world_flower', x, y,
              frame: flowerAnimFrame(_time));
        } else if (idx == 4) {
          _drawWorldAnim(canvas, 'world_tree', x, y);
        } else if (idx == 7) {
          final entering =
              _player.moving && _player.toX == x && _player.toY == y;
          _drawWorldAnim(canvas, 'world_door', x, y,
              frame: doorFrame(entering: entering, progress: _player.t));
        } else if (stairsAt(tile: idx)) {
          _drawWorldAnim(canvas, 'world_stairs', x, y);
        } else if (towerLightAt(
          tile: idx,
          above: map.tileAt(x, y - 1),
          left: map.tileAt(x - 1, y),
        )) {
          _drawWorldAnim(canvas, 'world_tower', x, y);
        } else if (pcAt(tile: idx, left: map.tileAt(x - 1, y))) {
          _drawWorldAnim(canvas, 'world_pc', x, y,
              frame: pcScreenOn(_time) ? 1 : 0);
        }
      }
    }

    // Segunda camada: sombras sobre o chão.
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final idx = map.shadowAt(x, y);
        if (idx < 0) continue;
        canvas.drawImageRect(
          _tiles,
          _render.source(idx),
          _render.destination(x, y),
          _paint,
        );
      }
    }

    // Objetos: esteiras, placas e itens no chão.
    _drawMapObjects(canvas, x0, x1, y0, y1);

    // Ordena atores por profundidade antes de desenhar.
    _actorBuffer
      ..clear()
      ..addAll(_npcs)
      ..add(_player)
      ..sort(_compareActorDepth);
    // Desenha cada ator com sombra e sprite.
    for (final a in _actorBuffer) {
      final hop = identical(a, _player) && _hopping ? ledgeHopOffset(a.t) : 0.0;
      final isHero = a.sprite == 'red' || a.sprite == 'girl';
      final surfing =
          isHero && map.isWater(a.x, a.y) && canWalkOnWater(ctrl.state.flags);
      if (identical(a, _player) && !surfing && _owShadow != null) {
        canvas.drawImageRect(
          _owShadow!,
          const Rect.fromLTWH(0, 0, 8, 8),
          Rect.fromLTWH(a.drawX + 4, a.drawY + 10, 8, 8),
          _paint,
        );
      }
      if (a.sprite == 'red' && !surfing && _owWalk != null) {
        final bike =
            identical(a, _player) && FieldMoves.canRideBike(ctrl.state);
        final sheet = bike && _owBike != null ? _owBike! : _owWalk!;
        final pose = _poseFor(a, WalkSheetKind.red);
        _drawSheetFrame(canvas, sheet, pose, a.drawX, a.drawY + hop);
        if (identical(a, _player) && _hopping && _owSmoke != null) {
          final smokeFrame = (_time * 14).floor() % 4;
          canvas.drawImageRect(
            _owSmoke!,
            const Rect.fromLTWH(0, 0, 8, 8),
            Rect.fromLTWH(
              a.drawX + 4 + (smokeFrame - 1.5) * 1.5,
              a.drawY + 10,
              8,
              8,
            ),
            _paint,
          );
        }
        continue;
      }
      if (surfing) {
        if (a.sprite == 'red' && _owSurf != null) {
          final pose = _poseFor(a, WalkSheetKind.red);
          _drawSheetFrame(canvas, _owSurf!, pose, a.drawX, a.drawY + hop);
          continue;
        }
        final surf = FxAtlas.maybe(
          isHero ? 'world_player_special' : 'world_${a.sprite}_special',
        );
        final surfImg =
            surf == null ? null : FxAtlas.decodedImage(surf.image, gb: _gb);
        if (surf != null && surfImg != null) {
          canvas.drawImageRect(
            surfImg,
            surf.frameRect(1),
            Rect.fromLTWH(a.drawX, a.drawY + hop, 16, 16),
            _paint,
          );
          continue;
        }
      }
      final anim = a.def != null ? null : FxAtlas.maybe('world_${a.sprite}');
      final animImg =
          anim == null ? null : FxAtlas.decodedImage(anim.image, gb: _gb);
      if (anim != null && animImg != null) {
        final frame = worldCharFrame(
          dirIndex: a.dir.index,
          moving: a.moving && !ctrl.modal,
          progress: a.t,
          altFoot: false,
        );
        canvas.drawImageRect(
          animImg,
          anim.frameRect(frame),
          Rect.fromLTWH(a.drawX, a.drawY + hop, 16, 16),
          _paint,
        );
        continue;
      }
      final img = _gb
          ? (_spritesGb[a.sprite] ?? _sprites[a.sprite])
          : _sprites[a.sprite];
      if (img == null) {
        // Encontros estáticos (Voltorb/Electrode e as aves/Mewtwo) usam o
        // sprite genérico `static`; desenha a Poké Bola ou um aldeão até a
        // arte própria da Fase 3 para não ficarem invisíveis no mapa.
        if (a.sprite == 'static') {
          if (a.def?.properties['originalSprite'] == 'SPRITE_POKE_BALL') {
            final ball = _pickIcon('poke_ball') ?? _pickIcon('ball');
            if (ball != null) {
              canvas.drawImageRect(
                ball,
                Rect.fromLTWH(
                    0, 0, ball.width.toDouble(), ball.height.toDouble()),
                Rect.fromLTWH(a.drawX, a.drawY + hop, 16, 16),
                _paint,
              );
              continue;
            }
          }
          final species = a.def?.properties['staticSpecies'];
          final mon = species is String
              ? (_gb
                  ? (_speciesSpritesGb[species] ?? _speciesSprites[species])
                  : _speciesSprites[species])
              : null;
          if (mon != null) {
            canvas.drawImageRect(
              mon,
              Rect.fromLTWH(0, 0, mon.width.toDouble(), mon.height.toDouble()),
              Rect.fromLTWH(a.drawX, a.drawY + hop, 16, 16),
              _paint,
            );
            continue;
          }
          final fallback = _gb
              ? (_spritesGb['monster'] ?? _sprites['monster'])
              : _sprites['monster'];
          if (fallback != null) {
            final pose = _poseFor(a, WalkSheetKind.npc);
            _drawSheetFrame(canvas, fallback, pose, a.drawX, a.drawY + hop,
                horizontal: true);
            continue;
          }
        }
        continue;
      }
      final pose = a.sprite == 'boulder'
          ? const WalkPose(frame: 0, mirror: false)
          : _poseFor(a, WalkSheetKind.npc);
      final bow = identical(a, _bowNurse) && _bowT > 0 ? 2.0 : 0.0;
      _drawSheetFrame(canvas, img, pose, a.drawX, a.drawY + hop + bow,
          horizontal: true);
    }

    if (_fishing && _owRod != null) _drawFishing(canvas);

    // Terceira camada: telhados e copas acima dos atores.
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final idx = map.aboveAt(x, y);
        if (idx < 0) continue;
        canvas.drawImageRect(
          _tiles,
          _render.source(idx),
          _render.destination(x, y),
          _paint,
        );
      }
    }

    // Mapa escuro fica coberto até liberar Flash.
    if (map.isDark && !FieldMoves.canFlash(ctrl.state)) {
      canvas.drawRect(view, _darkPaint);
    }

    final screen = view;

    if (_alertNpc != null) _drawAlert(canvas, _alertNpc!, '!');
    if (_emoteNpc != null) _drawAlert(canvas, _emoteNpc!, _emoteText);
    if (_healing) _drawHealSequence(canvas);

    if (_encounterActive) _drawEncounterFlash(canvas, view);

    // Fade, veneno e blackout cobrem a tela.
    if (_fade > 0) {
      _overlayPaint.color =
          _c(0xFF071120).withValues(alpha: _fade.clamp(0.0, 1.0));
      canvas.drawRect(screen, _overlayPaint);
    }
    if (_poisonFlashUntil > _fxClock.frame) {
      _overlayPaint.color = _c(0xAA444444);
      canvas.drawRect(screen, _overlayPaint);
    }
    if (_blackoutScreen) {
      canvas.drawRect(screen, _blackPaint);
    }
  }

  // Indica batida parada para animar o empurrão.
  bool get _bumping =>
      _bumpDir != null &&
      !_player.moving &&
      !ctrl.modal &&
      !ctrl.scriptRunning &&
      !_transitioning;

  WalkPose _poseFor(_Actor a, WalkSheetKind kind) {
    final moving = a.moving && !ctrl.modal;
    final bumping = identical(a, _player) && _bumping;
    final phase = (moving || bumping) ? walkPhaseAt(a.walkT) : 0;
    return walkAnimationFrame(a.dir, phase, kind: kind);
  }

  // Recorta quadro da folha e espelha quando precisa.
  void _drawSheetFrame(
    Canvas canvas,
    ui.Image sheet,
    WalkPose pose,
    double left,
    double top, {
    bool horizontal = false,
  }) {
    final src = actorSheetSourceRect(pose, horizontal: horizontal);
    if (pose.mirror) {
      canvas.save();
      canvas.translate(left + 16, 0);
      canvas.scale(-1, 1);
      canvas.drawImageRect(sheet, src, Rect.fromLTWH(0, top, 16, 16), _paint);
      canvas.restore();
    } else {
      canvas.drawImageRect(
          sheet, src, Rect.fromLTWH(left, top, 16, 16), _paint);
    }
  }

  Image? _pickIcon(String id) =>
      _gb ? (_itemIconsGb[id] ?? _itemIcons[id]) : _itemIcons[id];

  // Desenha esteiras, placas e itens no mapa.
  void _drawMapObjects(Canvas canvas, int x0, int x1, int y0, int y1) {
    final spinners = map.properties['spinners'];
    if (spinners is List && _owSpinners != null) {
      for (final entry in spinners) {
        if (entry is! List || entry.length < 3) continue;
        final x = (entry[0] as num?)?.toInt() ?? 0;
        final y = (entry[1] as num?)?.toInt() ?? 0;
        if (x < x0 || x > x1 || y < y0 || y > y1) continue;
        final path = entry[2].toString();
        final frame = switch (path.isEmpty ? '' : path[0]) {
          'U' => 0,
          'D' => 1,
          'L' => 2,
          'R' => 3,
          _ => 0,
        };
        canvas.drawImageRect(
          _owSpinners!,
          Rect.fromLTWH(frame * 8.0, 0, 8, 8),
          Rect.fromLTWH(x * 16.0 + 4, y * 16.0 + 4, 8, 8),
          _paint,
        );
      }
    }
    for (final trigger in _render.plateTriggers) {
      final pressed = trigger.contains(_player.x, _player.y);
      final frame = plateFrame(pressed: pressed, time: _time);
      for (var y = trigger.y; y < trigger.y + trigger.height; y++) {
        for (var x = trigger.x; x < trigger.x + trigger.width; x++) {
          if (x < x0 || x > x1 || y < y0 || y > y1) continue;
          _drawWorldAnim(canvas, 'world_plate', x, y, frame: frame);
        }
      }
    }

    for (final (x, y) in _render.signTiles) {
      if (x < x0 || x > x1 || y < y0 || y > y1) continue;
      _drawWorldAnim(canvas, 'world_sign', x, y);
    }

    for (final item in map.items) {
      if (!floorItemVisible(item, ctrl.state.flags)) continue;
      if (item.x < x0 || item.x > x1 || item.y < y0 || item.y > y1) continue;
      final img = _pickIcon(item.itemId);
      if (img == null) continue;
      final bob = floorItemBob(_time, item.x, item.y);
      final left = item.x * 16.0;
      final top = item.y * 16.0;
      canvas.drawOval(Rect.fromLTWH(left + 4, top + 12, 8, 3), _shadowPaint);
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromLTWH(left, top + bob, 16, 16),
        _paint,
      );
    }
  }

  // Pisca a tela na cor da transição de encontro.
  void _drawEncounterFlash(Canvas canvas, Rect view) {
    final raw = _encounterTransition.flashColor(
      _encounterT,
      reduced: ctrl.reduceFlashes,
    );
    final color = PaletteService.resolveColor(
      _gb ? PaletteMode.gb : PaletteMode.sgb,
      raw,
    );
    if (_owTransition != null && color.a > 0) {
      _transitionPaint.colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
      canvas.drawImageRect(
        _owTransition!,
        const Rect.fromLTWH(0, 0, 8, 8),
        view,
        _transitionPaint,
      );
      return;
    }
    _flashPaint.color = color;
    canvas.drawRect(view, _flashPaint);
  }

  // Desenha animação ambiente do tile no quadro certo.
  void _drawWorldAnim(Canvas canvas, String key, int x, int y, {int? frame}) {
    final s = FxAtlas.maybe(key);
    final img = s == null ? null : FxAtlas.decodedImage(s.image, gb: _gb);
    if (s == null || img == null) return;
    final f = frame ??
        worldAnimFrame(
          frames: s.frames,
          fps: s.fps,
          time: _time,
          x: x,
          y: y,
        );
    canvas.drawImageRect(
      img,
      s.frameRect(f),
      _render.destination(x, y),
      _paint,
    );
  }

  // Desenha monitor e esferas da máquina de cura.
  void _drawHealSequence(Canvas canvas) {
    final machine = _healMachine;
    if (machine == null) return;
    final (mx, my) = machine;
    final count = _healPartyCount;
    final lit = WorldHealSequence.litBalls(_healT, count);
    final flashing = WorldHealSequence.flashing(_healT, count);
    final blink = ((_healT * 8).floor() % 2) == 0;
    final p = _uiPaint;
    final baseX = mx * 16.0;
    final baseY = my * 16.0;

    // Monitor da máquina (cobre o gráfico estático e pisca no fim).
    p.color = _c(0xFF4A3B2A);
    canvas.drawRect(Rect.fromLTWH(baseX + 10, baseY + 2, 12, 12), p);
    p.color = _c(0xFFF0E6D2);
    canvas.drawRect(Rect.fromLTWH(baseX + 11, baseY + 3, 10, 10), p);
    p.color = _c(0xFF3A3A3A);
    canvas.drawRect(Rect.fromLTWH(baseX + 12, baseY + 4, 8, 8), p);
    if (_owHeal != null) {
      final screenOn = !flashing || blink;
      if (screenOn) {
        canvas.drawImageRect(
          _owHeal!,
          const Rect.fromLTWH(0, 0, 8, 8),
          Rect.fromLTWH(baseX + 12, baseY + 4, 8, 8),
          _paint,
        );
      }
    }

    // 6 Pokébolas em 2 colunas x 3 linhas, acendendo uma por membro.
    for (var i = 0; i < WorldHealSequence.balls; i++) {
      final col = i % 2;
      final row = i ~/ 2;
      final x = baseX + (col == 0 ? 2 : 25);
      final y = baseY + 17 + row * 5;
      final on = i < lit;
      final bright = flashing && blink && on;
      p.color = _c(0xFF1B241A);
      canvas.drawRect(Rect.fromLTWH(x - 1, y - 1, 7, 7), p);
      if (!on) {
        p.color = _c(0xFF6E6E6E);
        canvas.drawRect(Rect.fromLTWH(x, y, 5, 3), p);
        p.color = _c(0xFFC4C4C4);
        canvas.drawRect(Rect.fromLTWH(x, y + 3, 5, 2), p);
      } else {
        p.color = bright ? _c(0xFFF8D038) : _c(0xFFC03030);
        canvas.drawRect(Rect.fromLTWH(x, y, 5, 3), p);
        p.color = _c(0xFFFFFFFF);
        canvas.drawRect(Rect.fromLTWH(x, y + 3, 5, 2), p);
      }
      p.color = _c(0xFF1B241A);
      canvas.drawRect(Rect.fromLTWH(x, y + 2, 5, 1), p);
      if (bright) {
        p.color = _c(0xFFFFFFFF);
        canvas.drawRect(Rect.fromLTWH(x + 2, y - 3, 1, 2), p);
        canvas.drawRect(Rect.fromLTWH(x + 1, y - 2, 3, 1), p);
      }
    }

    final nurse = _healNurse;
    if (nurse != null && flashing) {
      final bob = sin(_healT * 10).abs() * 2;
      _drawHeart(canvas, nurse.drawX + 6, nurse.drawY - 10 - bob, p);
    }
  }

  void _drawHeart(Canvas canvas, double x, double y, Paint p) {
    p.color = _c(0xFFE84858);
    canvas.drawRect(Rect.fromLTWH(x, y, 5, 4), p);
    canvas.drawRect(Rect.fromLTWH(x - 1, y + 1, 7, 2), p);
    canvas.drawRect(Rect.fromLTWH(x + 1, y + 4, 3, 1), p);
    p.color = _c(0xFFFFB0B8);
    canvas.drawRect(Rect.fromLTWH(x + 1, y + 1, 1, 1), p);
  }

  // Desenha peixe e vara conforme a direção da pesca.
  void _drawFishing(Canvas canvas) {
    final a = _player;
    final dir = _fishingDir;
    final bob = sin(_fishingT * 12).abs() * 1.0;
    final fish = switch (dir) {
      Dir.up => _owFishBack,
      Dir.left || Dir.right => _owFishSide,
      Dir.down => _owFishFront,
    };
    if (fish != null) {
      Rect dst = Rect.fromLTWH(a.drawX, a.drawY + 8 - bob, 16, 8);
      if (dir == Dir.right) {
        canvas.save();
        canvas.translate(a.drawX + 16, 0);
        canvas.scale(-1, 1);
        canvas.drawImageRect(
          fish,
          const Rect.fromLTWH(0, 0, 16, 8),
          Rect.fromLTWH(0, a.drawY + 8 - bob, 16, 8),
          _paint,
        );
        canvas.restore();
      } else {
        canvas.drawImageRect(
          fish,
          const Rect.fromLTWH(0, 0, 16, 8),
          dst,
          _paint,
        );
      }
    }
    final rod = _owRod!;
    final rodDst = switch (dir) {
      Dir.down => Rect.fromLTWH(a.drawX + 8, a.drawY + 2, 8, 24),
      Dir.up => Rect.fromLTWH(a.drawX, a.drawY - 16, 8, 24),
      Dir.left => Rect.fromLTWH(a.drawX - 8, a.drawY + 2, 24, 8),
      Dir.right => Rect.fromLTWH(a.drawX + 16, a.drawY + 2, 24, 8),
    };
    if (dir == Dir.left || dir == Dir.right) {
      // O desenho nativo da vara é vertical; gira 90° para os lados.
      canvas.save();
      canvas.translate(
          rodDst.left + rodDst.width / 2, rodDst.top + rodDst.height / 2);
      canvas.rotate(dir == Dir.left ? -pi / 2 : pi / 2);
      canvas.drawImageRect(
        rod,
        const Rect.fromLTWH(0, 0, 8, 24),
        const Rect.fromLTWH(-12, -4, 24, 8),
        _paint,
      );
      canvas.restore();
    } else {
      canvas.drawImageRect(
        rod,
        const Rect.fromLTWH(0, 0, 8, 24),
        rodDst,
        _paint,
      );
    }
  }

  // Balão de alerta ou emote sobre o ator.
  void _drawAlert(Canvas canvas, _Actor n, String text) {
    final bounce = sin(_time * 14).abs() * 1.5;
    final emote = switch (text) {
      'happy' => _owHappy,
      'question' => _owQuestion,
      _ => _owShock,
    };
    if (emote != null) {
      canvas.drawImageRect(
        emote,
        const Rect.fromLTWH(0, 0, 16, 16),
        Rect.fromLTWH(n.drawX, n.drawY - 16 - bounce, 16, 16),
        _paint,
      );
      return;
    }
    final left = n.drawX + 4;
    final top = n.drawY - 12 - bounce;
    final p = _uiPaint;
    p.color = _c(0xFFFFFFFF);
    canvas.drawRect(Rect.fromLTWH(left, top, 9, 10), p);
    p.color = _c(0xFF1B241A);
    canvas.drawRect(Rect.fromLTWH(left, top, 9, 1), p);
    canvas.drawRect(Rect.fromLTWH(left, top + 9, 9, 1), p);
    canvas.drawRect(Rect.fromLTWH(left, top, 1, 10), p);
    canvas.drawRect(Rect.fromLTWH(left + 8, top, 1, 10), p);
    canvas.drawRect(Rect.fromLTWH(left + 4, top + 2, 1.5, 4), p);
    canvas.drawRect(Rect.fromLTWH(left + 4, top + 7, 1.5, 1.5), p);
  }
}
