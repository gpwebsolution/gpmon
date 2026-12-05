/// Controlador central: estado do jogo, diálogos, batalhas e ações de menu.
/// Mantém a lógica separada da interface (widgets apenas observam/chamam).
library;
import 'dart:io' show Platform;
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio.dart';
import 'battle.dart';
import 'data.dart';
import 'input.dart';
import 'maps.dart';
import 'models.dart';
import 'world_game.dart';

class DialogRequest {
  final List<String> pages;
  final List<String> choices;
  final void Function(int)? onChoice;
  final VoidCallback? onDone;
  DialogRequest(this.pages, {this.choices = const [], this.onChoice, this.onDone});
}

class GameController extends ChangeNotifier {
  GameState state = GameState.newGame();
  final InputRouter input = InputRouter();
  final Random _rng = Random();

  RpgGame? game;
  bool inGame = false;
  bool modal = false;
  bool hasSave = false;
  bool touchControls = _defaultTouch();

  DialogRequest? dialog;
  Battle? battle;
  NpcDef? _battleNpc;

  static bool _defaultTouch() {
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  static const _touchKey = 'gpmon_touch';

  Future<void> init() async {
    await AudioService.instance.init();
    try {
      final p = await SharedPreferences.getInstance();
      touchControls = p.getBool(_touchKey) ?? _defaultTouch();
    } catch (_) {}
    hasSave = await SaveService.hasSave();
    notifyListeners();
  }

  bool get muted => AudioService.instance.muted;

  Future<void> toggleMute() async {
    await AudioService.instance.toggleMute();
    notifyListeners();
  }

  // ------------------------------------------------------------ ciclo de jogo
  void newGame() {
    state = GameState.newGame();
    _enter();
  }

  Future<void> continueGame() async {
    final s = await SaveService.load();
    if (s == null) return;
    state = s;
    _enter();
  }

  void _enter() {
    input.reset();
    input.onWorldPress = (b) {
      if (modal || game == null) return;
      if (b == Btn.a) {
        game!.interact();
      } else {
        openPause();
      }
    };
    modal = false;
    dialog = null;
    battle = null;
    game = RpgGame(this);
    inGame = true;
    notifyListeners();
  }

  void exitToTitle() {
    game = null;
    inGame = false;
    modal = false;
    dialog = null;
    battle = null;
    input.reset();
    init();
  }

  void toggleTouch() {
    touchControls = !touchControls;
    _persistTouch();
    notifyListeners();
  }

  Future<void> _persistTouch() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_touchKey, touchControls);
    } catch (_) {}
  }

  void onGameReady() {
    if (!state.flags.contains('intro')) {
      state.flags.add('intro');
      showDialog([
        'Hoje é o grande dia!',
        'Vá ao laboratório do Professor Carvalho, no lado direito da vila.',
      ]);
    }
  }

  Future<bool> saveGame() async {
    game?.syncState();
    final ok = await SaveService.save(state);
    if (ok) hasSave = true;
    return ok;
  }

  // ------------------------------------------------------------ diálogos
  void showDialog(
    List<String> pages, {
    List<String> choices = const [],
    void Function(int)? onChoice,
    VoidCallback? onDone,
  }) {
    dialog = DialogRequest(pages, choices: choices, onChoice: onChoice, onDone: onDone);
    modal = true;
    game?.overlays.add('dialog');
  }

  void closeDialog(int choice) {
    final d = dialog;
    dialog = null;
    game?.overlays.remove('dialog');
    modal = false;
    if (d == null) return;
    if (d.choices.isNotEmpty) d.onChoice?.call(choice);
    d.onDone?.call();
  }

  // ------------------------------------------------------------ NPCs
  void interactNpc(NpcDef npc) {
    switch (npc.role) {
      case NpcRole.nurse:
        showDialog(
          ['Bem-vindo ao Centro de Cura!', 'Deseja curar suas criaturas?'],
          choices: ['SIM', 'NÃO'],
          onChoice: (i) {
            if (i == 0) {
              state.healAll();
              AudioService.instance.sfx('sfx_heal.wav');
              showDialog(['Pronto! Suas criaturas estão saudáveis!', 'Volte sempre!']);
            } else {
              showDialog(['Até logo!']);
            }
          },
        );
      case NpcRole.prof:
        if (state.flags.contains('starter')) {
          showDialog([
            'Cuide bem da sua criatura!',
            'Dica: o Líder Rocha guarda o fim da Rota 1. Derrote-o!',
            'Aperte X ou Esc para abrir o menu e salvar o jogo.',
          ]);
        } else {
          showDialog(
            [
              'Olá! Eu sou o Professor Carvalho.',
              'Este mundo é habitado por criaturas chamadas GPMON.',
              'Escolha seu parceiro inicial!',
            ],
            choices: [for (final id in Data.starters) Data.species[id]!.name.toUpperCase()],
            onChoice: (i) {
              final id = Data.starters[i];
              final c = Creature.create(id, 5);
              state.team.add(c);
              state.flags
                ..add('starter')
                ..add('starter:$id');
              showDialog([
                'Você escolheu ${c.name}!',
                'Explore a Rota 1 ao norte. Use Esferas na grama alta para capturar!',
              ]);
            },
          );
        }
      case NpcRole.trainer:
        if (state.flags.contains('beat:${npc.id}')) {
          showDialog(npc.afterLines);
        } else {
          startTrainer(npc);
        }
      case NpcRole.talk:
        showDialog(npc.lines);
    }
  }

  // ------------------------------------------------------------ batalha
  void startWild(MapDef m) {
    final id = m.wildPool[_rng.nextInt(m.wildPool.length)];
    final lv = m.wildMin + _rng.nextInt(m.wildMax - m.wildMin + 1);
    _battleNpc = null;
    AudioService.instance.sfx('sfx_encounter.wav');
    _beginBattle(Battle(
      playerTeam: state.team,
      enemyTeam: [Creature.create(id, lv)],
      state: state,
    ));
  }

  void startTrainer(NpcDef npc) {
    modal = true;
    showDialog(npc.lines, onDone: () {
      _battleNpc = npc;
      _beginBattle(Battle(
        playerTeam: state.team,
        enemyTeam: npc.team!(state),
        state: state,
        isTrainer: true,
        trainerName: npc.name,
      ));
    });
  }

  void _beginBattle(Battle b) {
    battle = b;
    modal = true;
    AudioService.instance.playBgm('bgm_battle.wav');
    game?.overlays.add('battle');
  }

  void finishBattle(BattleResult r) {
    final b = battle;
    battle = null;
    game?.overlays.remove('battle');
    modal = false;
    if (b == null) return;
    final npc = _battleNpc;
    _battleNpc = null;

    switch (r) {
      case BattleResult.caught:
        final c = b.captured;
        if (c != null) {
          final toTeam = state.team.length < 6;
          if (toTeam) {
            state.team.add(c);
          } else {
            state.box.add(c);
          }
          showDialog(['${c.name} foi ${toTeam ? 'adicionado à sua equipe' : 'enviado para a caixa'}!']);
        }
        AudioService.instance.playMap(state.mapId);
      case BattleResult.win:
        if (npc != null) {
          state.flags.add('beat:${npc.id}');
          if (npc.id == 'lider') state.flags.add('champion');
          showDialog(npc.afterLines);
        }
        AudioService.instance.playJingle(
          'bgm_victory.wav',
          thenBgm: AudioService.instance.mapBgmAsset(state.mapId),
        );
      case BattleResult.lose:
        state.healAll();
        game?.teleport(state.healMap, state.healX, state.healY);
        AudioService.instance.sfx('sfx_heal.wav');
        AudioService.instance.playMap(state.healMap);
        showDialog([
          'Você ficou sem criaturas aptas...',
          'Você correu para o Centro de Cura e elas foram curadas.',
        ]);
      case BattleResult.run:
        AudioService.instance.playMap(state.mapId);
    }
  }

  // ------------------------------------------------------------ pausa
  void openPause() {
    if (modal || game == null) return;
    modal = true;
    game!.overlays.add('pause');
  }

  void closePause() {
    game?.overlays.remove('pause');
    modal = false;
  }

  /// Usa uma Poção fora de batalha. Retorna mensagem para exibir.
  String usePotionOutside(Creature c) {
    if (c.fainted) return '${c.name} está sem energia!';
    if (c.hp >= c.maxHp) return 'Não terá efeito.';
    if (!state.useItem('potion')) return 'Você não tem Poções!';
    c.hp = min(c.maxHp, c.hp + 20);
    notifyListeners();
    return '${c.name} recuperou HP!';
  }
}
