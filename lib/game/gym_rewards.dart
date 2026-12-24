/// Recompensas dos oito líderes de ginásio do Red.
///
/// Fonte: `scripts/<Gym>.asm` (`SetEvent EVENT_..._BADGE`, `ld a, TM..`).
/// A chave é o mapa do ginásio para não premiar outras lutas do mesmo líder
/// (Giovanni também aparece no Esconderijo Rocket e na Silph Co.).
// Dados da recompensa de um líder de ginásio.
class GymReward {
  final String mapId;
  final String trainerClass;
  final int badge;
  final String tm;

  const GymReward({
    required this.mapId,
    required this.trainerClass,
    required this.badge,
    required this.tm,
  });
}

// Tabela de todos os ginásios com insígnia e TM.
const Map<String, GymReward> gymRewards = {
  'pewter_gym': GymReward(
    mapId: 'pewter_gym',
    trainerClass: 'brock',
    badge: 0,
    tm: 'tm34',
  ),
  'cerulean_gym': GymReward(
    mapId: 'cerulean_gym',
    trainerClass: 'misty',
    badge: 1,
    tm: 'tm11',
  ),
  'vermilion_gym': GymReward(
    mapId: 'vermilion_gym',
    trainerClass: 'lt_surge',
    badge: 2,
    tm: 'tm24',
  ),
  'celadon_gym': GymReward(
    mapId: 'celadon_gym',
    trainerClass: 'erika',
    badge: 3,
    tm: 'tm21',
  ),
  'fuchsia_gym': GymReward(
    mapId: 'fuchsia_gym',
    trainerClass: 'koga',
    badge: 4,
    tm: 'tm06',
  ),
  'saffron_gym': GymReward(
    mapId: 'saffron_gym',
    trainerClass: 'sabrina',
    badge: 5,
    tm: 'tm46',
  ),
  'cinnabar_gym': GymReward(
    mapId: 'cinnabar_gym',
    trainerClass: 'blaine',
    badge: 6,
    tm: 'tm38',
  ),
  'viridian_gym': GymReward(
    mapId: 'viridian_gym',
    trainerClass: 'giovanni',
    badge: 7,
    tm: 'tm27',
  ),
};

// Só entrega a recompensa se o mapa e líder baterem.
GymReward? gymRewardFor(String mapId, String trainerClass) {
  final reward = gymRewards[mapId];
  if (reward == null || reward.trainerClass != trainerClass) return null;
  return reward;
}
