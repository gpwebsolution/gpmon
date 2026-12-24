/// Regras puras da abertura de Pallet Town / Laboratório do Carvalho.
library;

// Nomes das flags que marcam o início da jornada em Pallet.
const String followedOakIntoLabFlag = 'followed_oak_into_lab';
const String oakAppearedInPalletFlag = 'oak_appeared_in_pallet';
const String oakLabIntroDoneFlag = 'oak_lab_intro_done';
const String oakAskedToChooseMonFlag = 'event_oak_asked_to_choose_mon';
const String oakStarterFlag = 'starter';
const String oakGotStarterFlag = 'got_starter';

// Mapas considerados ainda dentro do início do jogo.
const Set<String> _startingMaps = {
  'reds_house_1f',
  'reds_house_2f',
  'blues_house',
  'pallet_town',
  'oaks_lab',
};

class OakQuest {
  OakQuest._();

  // Retorna se o jogador já escolheu um inicial.
  static bool starterChosen(Set<String> flags) =>
      flags.contains(oakStarterFlag) ||
      flags.any((f) => f.startsWith('$oakStarterFlag:'));

  static String? starterSpecies(Set<String> flags) {
    for (final flag in flags) {
      if (flag.startsWith('$oakStarterFlag:')) {
        final id = flag.substring(oakStarterFlag.length + 1);
        if (id.isNotEmpty) return id;
      }
    }
    return null;
  }

  /// Marca os eventos da cena de Pallet/Lab sem apagar `starter` histórico.
  static void markOakSceneProgressed(Set<String> flags) {
    flags.add(followedOakIntoLabFlag);
    flags.add(oakAppearedInPalletFlag);
    if (starterChosen(flags)) flags.add(oakGotStarterFlag);
  }

  /// Migra saves antigos que já tinham saído do início de Pallet.
  static void migrateSaveFlags(
    Set<String> flags, {
    required String mapId,
    required int teamCount,
    required int storedCount,
    required int badges,
    required bool hasPokedex,
  }) {
    if (starterChosen(flags)) flags.add(oakStarterFlag);
    if (flags.contains(oakLabIntroDoneFlag) && !starterChosen(flags)) {
      flags.add(oakAskedToChooseMonFlag);
    }
    final progressed = flags.contains(oakStarterFlag) ||
        flags.any((f) => f.startsWith('$oakStarterFlag:')) ||
        teamCount > 0 ||
        storedCount > 0 ||
        badges > 0 ||
        hasPokedex ||
        !_startingMaps.contains(mapId);
    if (!progressed) return;
    markOakSceneProgressed(flags);
    flags.add(oakLabIntroDoneFlag);
  }
}
