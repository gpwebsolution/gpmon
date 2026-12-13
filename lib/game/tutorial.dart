/// Dicas contextuais curtas, mostradas uma vez por progresso do jogador.
library;

import 'models.dart';

class TutorialHint {
  final String id;
  final String textKey;
  final String fallback;

  const TutorialHint(this.id, this.textKey, this.fallback);
}

/// Retorna a próxima dica para [mapId] ainda não vista no save.
///
/// As flags usam o prefixo `hint:` e são gravadas pelo controlador ao exibir.
TutorialHint? nextTutorialHint(GameState state, String mapId) {
  if (!state.flags.contains('intro')) return null;

  bool unseen(TutorialHint hint) => !state.flags.contains('hint:${hint.id}');

  final hasStarter = state.flags.contains('starter');
  final badges = state.badgeCount;

  if (mapId.endsWith('_pokecenter')) {
    const heal = TutorialHint(
      'pokecenter_heal',
      'hint_center_heal',
      'Fale com a enfermeira para curar todo o time.',
    );
    if (state.team.any((c) => c.fainted) && unseen(heal)) return heal;
  }

  switch (mapId) {
    case 'pallet_town':
      const lab = TutorialHint(
        'pallet_lab',
        'hint_pallet_lab',
        'O laboratório do Prof. Carvalho fica ao norte da cidade.',
      );
      if (!hasStarter && unseen(lab)) return lab;
    case 'oaks_lab':
      const starter = TutorialHint(
        'oaks_lab_starter',
        'hint_oaks_lab_starter',
        'Fale com o Prof. Carvalho para escolher sua primeira criatura.',
      );
      if (!hasStarter && unseen(starter)) return starter;
    case 'route_1':
      const grass = TutorialHint(
        'route1_grass',
        'hint_route1_grass',
        'Grama alta esconde criaturas. Enfraqueça e jogue uma Poké Bola!',
      );
      if (hasStarter &&
          badges == 0 &&
          state.dexOwned.isEmpty &&
          unseen(grass)) {
        return grass;
      }
    case 'village':
      const lab = TutorialHint(
        'village_lab',
        'hint_village_lab',
        'O laboratório do Professor fica à direita na vila.',
      );
      if (!hasStarter && unseen(lab)) return lab;
      const balls = TutorialHint(
        'village_balls',
        'hint_village_balls',
        'Compre Esferas na loja antes de ir para a Rota 1.',
      );
      if (hasStarter &&
          badges == 0 &&
          state.itemCount('ball') <= 0 &&
          unseen(balls)) {
        return balls;
      }
    case 'lab':
      const starter = TutorialHint(
        'lab_starter',
        'hint_lab_starter',
        'Fale com o Professor e escolha sua primeira criatura.',
      );
      if (!hasStarter && unseen(starter)) return starter;
    case 'route1':
      const grass = TutorialHint(
        'route1_grass',
        'hint_route1_grass',
        'Grama alta esconde criaturas. Enfraqueça e jogue uma Esfera!',
      );
      if (hasStarter &&
          badges == 0 &&
          state.dexOwned.isEmpty &&
          unseen(grass)) {
        return grass;
      }
    case 'center':
      const heal = TutorialHint(
        'center_heal',
        'hint_center_heal',
        'Fale com a enfermeira para curar todo o time.',
      );
      if (state.team.any((c) => c.fainted) && unseen(heal)) return heal;
    case 'town2':
      const gym = TutorialHint(
        'town2_gym',
        'hint_town2_gym',
        'O Ginásio de Brisa fica no centro da cidade.',
      );
      if (badges < 2 && unseen(gym)) return gym;
    case 'gym':
      const rock = TutorialHint(
        'gym_rock',
        'hint_gym_rock',
        'O Líder Rocha usa criaturas de Pedra. Água e Planta ajudam.',
      );
      if (badges == 0 && unseen(rock)) return rock;
    case 'route2':
      const leader = TutorialHint(
        'route2_leader',
        'hint_route2_leader',
        'O Líder Maré espera no Ginásio de Brisa.',
      );
      if (badges == 1 && unseen(leader)) return leader;
    case 'league_gate':
      const league = TutorialHint(
        'league_badges',
        'hint_league_badges',
        'A Liga exige as duas insígnias da região.',
      );
      if (badges < 2 && unseen(league)) return league;
    case 'cave1':
      const cave = TutorialHint(
        'cave_dark',
        'hint_cave_dark',
        'A caverna é escura; leve itens de cura.',
      );
      if (unseen(cave)) return cave;
  }
  return null;
}
