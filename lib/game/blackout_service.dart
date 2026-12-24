/// Regras puras do blackout do Red (`engine/events/black_out.asm`).
library;

import 'maps.dart';
import 'models.dart';

// Informações do blackout para a interface mostrar depois.
class BlackoutResult {
  final int oldMoney;
  final int newMoney;
  final String mapId;
  final int x;
  final int y;
  final bool wasSafari;
  final bool wasBiking;
  final bool wasSurfing;
  final int repelSteps;

  const BlackoutResult({
    required this.oldMoney,
    required this.newMoney,
    required this.mapId,
    required this.x,
    required this.y,
    required this.wasSafari,
    required this.wasBiking,
    required this.wasSurfing,
    required this.repelSteps,
  });
}

// Regras de quando o jogador perde todos os Pokémon.
class BlackoutService {
  BlackoutService._();

  static const fallbackMap = 'reds_house_2f';
  static const fallbackX = 3;
  static const fallbackY = 2;
  static const rivalIntroTrainerId = 'trainer_oaks_lab_4_3';

  /// Primeira luta contra o rival no laboratório não apaga (`HandlePlayerBlackOut`).
  static bool isIntroRivalException({
    required String mapId,
    String? trainerId,
  }) =>
      mapId == 'oaks_lab' && trainerId == rivalIntroTrainerId;

  /// Aplica reset, metade do dinheiro, cura e retorno ao último Centro.
  static BlackoutResult apply(GameState state) {
    final oldMoney = state.money;
    state.money = oldMoney ~/ 2;

    // Guarda o que precisa ser restaurado ou informado depois.
    final wasSafari = state.flags.contains('event_in_safari_zone');
    final wasBiking = state.flags.contains('bike');
    final wasSurfing = state.flags.contains('surf');
    final repel = state.repelSteps;

    state.flags
      ..remove('bike')
      ..remove('surf')
      ..remove('event_in_safari_zone')
      ..remove('event_safari_game_over');
    state.repelSteps = 0;
    state.safariBalls = 0;
    state.safariSteps = 0;

    final target = _safeCenter(state);
    state
      ..lastCenterMap = target.$1
      ..lastCenterX = target.$2
      ..lastCenterY = target.$3
      ..mapId = target.$1
      ..x = target.$2
      ..y = target.$3
      ..dir = 0;
    state.healAll();

    return BlackoutResult(
      oldMoney: oldMoney,
      newMoney: state.money,
      mapId: state.mapId,
      x: state.x,
      y: state.y,
      wasSafari: wasSafari,
      wasBiking: wasBiking,
      wasSurfing: wasSurfing,
      repelSteps: repel,
    );
  }

  static (String, int, int) safeCenter(GameState state) => _safeCenter(state);

  /// Ponto seguro do Centro para [map], na frente da enfermeira e com saída.
  static (int, int)? centerSpawnFor(MapDef map) {
    final nurses = map.npcs.where((n) => n.role == NpcRole.nurse);
    if (nurses.isEmpty) return null;

    bool safe(int x, int y) => isSafeSpawn(map, x, y);
    bool occupied(int x, int y) => map.npcs.any((n) => n.x == x && n.y == y);

    // Tenta um ponto perto da enfermeira e livre para andar.
    for (final nurse in nurses) {
      final d = nurse.dir;
      final candidates = <(int, int)>[
        (nurse.x + d.dx * 2, nurse.y + d.dy * 2),
        (nurse.x + d.dx, nurse.y + d.dy),
      ];
      final counter = (nurse.x + d.dx, nurse.y + d.dy);
      if (!map.inBounds(counter.$1, counter.$2) ||
          !map.isSolid(counter.$1, counter.$2)) {
        candidates.add(counter);
      }
      for (final (x, y) in candidates) {
        if (safe(x, y) && !occupied(x, y)) return (x, y);
      }
      for (var radius = 1; radius <= 4; radius++) {
        for (var dy = -radius; dy <= radius; dy++) {
          final dx = radius - dy.abs();
          for (final sx in dx == 0 ? const [0] : [dx, -dx]) {
            final x = nurse.x + sx, y = nurse.y + dy;
            if (safe(x, y) && !occupied(x, y)) return (x, y);
          }
        }
      }
    }
    return null;
  }

  /// Um ponto é seguro se existe, não é sólido e alcança alguma saída.
  static bool isSafeSpawn(MapDef map, int x, int y) {
    if (!map.inBounds(x, y) || map.isSolid(x, y)) return false;
    if (map.warps.isEmpty) return true;
    // Usa busca em largura para confirmar que há saída.
    final seen = <int>{};
    final queue = <(int, int)>[(x, y)];
    while (queue.isNotEmpty) {
      final (cx, cy) = queue.removeAt(0);
      if (!map.inBounds(cx, cy) || map.isSolid(cx, cy)) continue;
      if (!seen.add(cy * map.width + cx)) continue;
      for (final w in map.warps) {
        if (w.x == cx && w.y == cy) return true;
      }
      queue
        ..add((cx + 1, cy))
        ..add((cx - 1, cy))
        ..add((cx, cy + 1))
        ..add((cx, cy - 1));
    }
    return false;
  }

  /// Corrige saves antigos: jogador preso atrás do balcão e último Centro
  /// inválido/sem saída. Mantém coordenadas válidas já gravadas.
  static bool recoverState(GameState state) {
    if (!Maps.isLoaded) return false;
    var changed = false;

    final currentId = state.mapId;
    if (Maps.all.containsKey(currentId)) {
      final map = Maps.get(currentId);
      final hasNurse = map.npcs.any((n) => n.role == NpcRole.nurse);
      if (hasNurse && !isSafeSpawn(map, state.x, state.y)) {
        final spawn = centerSpawnFor(map);
        if (spawn != null) {
          state
            ..x = spawn.$1
            ..y = spawn.$2;
          changed = true;
        }
      }
    }

    // Corrige também o último Centro guardado no save.
    final centerId = state.lastCenterMap;
    if (Maps.all.containsKey(centerId)) {
      final map = Maps.get(centerId);
      if (!isSafeSpawn(map, state.lastCenterX, state.lastCenterY)) {
        final spawn = centerSpawnFor(map);
        if (spawn != null) {
          state
            ..lastCenterX = spawn.$1
            ..lastCenterY = spawn.$2;
          changed = true;
        } else {
          state
            ..lastCenterMap = fallbackMap
            ..lastCenterX = fallbackX
            ..lastCenterY = fallbackY;
          changed = true;
        }
      }
    } else if (centerId.isNotEmpty) {
      state
        ..lastCenterMap = fallbackMap
        ..lastCenterX = fallbackX
        ..lastCenterY = fallbackY;
      changed = true;
    }
    return changed;
  }

  static (String, int, int) _safeCenter(GameState state) {
    final mapId = state.lastCenterMap;
    final x = state.lastCenterX;
    final y = state.lastCenterY;
    if (!Maps.isLoaded) {
      return (mapId.isEmpty ? fallbackMap : mapId, x, y);
    }
    if (Maps.all.containsKey(mapId)) {
      final map = Maps.get(mapId);
      if (isSafeSpawn(map, x, y)) return (mapId, x, y);
      final spawn = centerSpawnFor(map);
      if (spawn != null) return (mapId, spawn.$1, spawn.$2);
    }
    if (Maps.all.containsKey(fallbackMap) &&
        isSafeSpawn(Maps.get(fallbackMap), fallbackX, fallbackY)) {
      return (fallbackMap, fallbackX, fallbackY);
    }
    if (Maps.all.containsKey('pallet_town') &&
        isSafeSpawn(Maps.get('pallet_town'), 5, 6)) {
      return ('pallet_town', 5, 6);
    }
    return (mapId.isEmpty ? fallbackMap : mapId, x, y);
  }
}
