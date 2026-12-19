import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/gym_rewards.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';

class _SilentBackend implements AudioBackend {
  @override
  Future<void> init({required int sfxVoices}) async {}
  @override
  Future<void> preload(Iterable<String> assets) async {}
  @override
  Future<void> playBgm(String asset,
      {String? intro, required double volume, required bool loop}) async {}
  @override
  Future<void> stopBgm() async {}
  @override
  Future<void> pauseBgm() async {}
  @override
  Future<void> resumeBgm() async {}
  @override
  Future<void> setBgmVolume(double value) async {}
  @override
  Future<void> fadeBgmTo(double value, int milliseconds) async {}
  @override
  Future<void> playSfx(int voice, String asset,
      {required double volume, required bool loop}) async {}
  @override
  Future<void> stopSfx(int voice) async {}
  @override
  Future<void> stopAllSfx() async {}
  @override
  Future<void> playJingle(String asset, {required double volume}) async {}
  @override
  Future<void> stopJingle() async {}
  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await AudioService.instance.init(
      backend: _SilentBackend(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  test('os oito líderes têm insígnia e TM válidas', () {
    expect(gymRewards, hasLength(8));
    final badges = <int>{};
    final tms = <String>{};
    for (final entry in gymRewards.entries) {
      final reward = entry.value;
      expect(reward.mapId, entry.key);
      expect(badges.add(reward.badge), isTrue, reason: 'insígnia repetida');
      expect(tms.add(reward.tm), isTrue, reason: 'TM repetida');

      final leaders = Data.trainers.values
          .where((t) => t.mapId == reward.mapId)
          .where((t) => t.trainerClass == reward.trainerClass)
          .toList();
      expect(leaders, hasLength(1), reason: 'líder ausente em ${entry.key}');
      expect(leaders.single.badge, reward.badge);
      expect(Data.items[reward.tm], isNotNull,
          reason: 'item ${reward.tm} ausente');
    }
  });

  test('Giovanni fora do ginásio não concede insígnia', () {
    final giovannis = Data.trainers.values
        .where((t) => t.trainerClass == 'giovanni')
        .toList();
    expect(giovannis.length, greaterThan(1));
    final withBadge = giovannis.where((t) => t.badge != null).toList();
    expect(withBadge, hasLength(1));
    expect(withBadge.single.mapId, 'viridian_gym');
    expect(withBadge.single.badge, 7);
  });

  test('vencer Brock concede a insígnia e a TM34 uma única vez', () {
    final npc = Maps.get('pewter_gym').npcs.firstWhere(
          (n) => n.properties['textId'] == 'TEXT_PEWTERGYM_BROCK',
        );

    final c = GameController();
    addTearDown(c.dispose);
    c.state.mapId = 'pewter_gym';
    c.state.team.add(Creature.create('bulbasaur', 20));

    c.startTrainer(npc);
    if (c.dialog != null) c.closeDialog(0);
    expect(c.battle, isNotNull);

    c.finishBattle(BattleResult.win);
    expect(c.state.hasBadge(0), isTrue);
    expect(c.state.itemCount('tm34'), 1);
    expect(c.dialog, isNotNull);
    expect(c.dialog!.pages.join('\n'), contains('Insígnia'));
    expect(c.dialog!.pages.join('\n'), contains('TM34'));
    c.closeDialog(0);

    c.startTrainer(npc);
    if (c.dialog != null) c.closeDialog(0);
    expect(c.battle, isNotNull);
    c.finishBattle(BattleResult.win);
    expect(c.state.itemCount('tm34'), 1,
        reason: 'a TM não deve ser entregue de novo');
  });
}
