/// Controlador central: estado do jogo, diálogos, batalhas e ações de menu.
/// Mantém a lógica separada da interface (widgets apenas observam/chamam).
library;

import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:shared_preferences/shared_preferences.dart';
import 'app_state.dart';
import 'audio.dart';
import 'battle.dart';
import 'data.dart';
import 'encounter_transition.dart';
import 'field_moves.dart';
import 'haptics.dart';
import 'input.dart';
import 'key_bindings.dart';
import 'maps.dart';
import 'models.dart';
import 'options.dart';
import 'platform_info.dart';
import 'rare_candy_logic.dart';
import 'ruleset.dart';
import 'script/script_engine.dart';
import 'script/scripts.dart';
import 'tm_logic.dart';
import 'tutorial.dart';
import 'world/day_cycle.dart';
import 'world/encounters.dart';
import 'world/weather.dart';
import 'world_game.dart';

class DialogRequest {
  final List<String> pages;
  final List<String> choices;
  final String? iconAsset;
  final void Function(int)? onChoice;
  final VoidCallback? onDone;
  DialogRequest(this.pages,
      {this.choices = const [], this.iconAsset, this.onChoice, this.onDone});
}

class GameController extends ChangeNotifier implements ScriptHost {
  GameController({PlatformInfo? platform})
      : platform = platform ?? const IoPlatformInfo() {
    input.onButtonDown = (b) {
      if (b.isDir || b == Btn.a || b == Btn.b) Haptics.light();
    };
  }

  final PlatformInfo platform;
  final Random _rng = Random();

  GameState state = Data.isGen1 ? GameState.newGen1Game() : GameState.newGame();
  final InputRouter input = InputRouter();
  final ScreenStack screens = ScreenStack();

  RpgGame? game;
  bool hasSave = false;
  bool touchControls = false;
  int selectedSlot = 0;
  List<SaveSlotInfo?> saveSlots = const [null, null, null];

  DialogRequest? dialog;
  Battle? battle;
  ShopDef? activeShop;
  bool dexOpen = false;
  bool pcOpen = false;
  bool endingOpen = false;
  bool encounterPending = false;
  String? hint;
  Timer? _hintTimer;
  double _playTimeCarry = 0;

  NpcDef? _battleNpc;
  String? _battleTrainerId;
  String? _battleStaticFlag;
  bool _scriptBattle = false;
  bool _scriptRunning = false;
  Completer<BattleResult>? _battleCompleter;

  bool get inGame => game != null;
  bool get modal => screens.top != AppScreen.overworld;

  static const _touchKey = 'gpmon_touch';

  Future<void> init() async {
    touchControls = platform.isMobile;
    await AudioService.instance.init();
    try {
      final p = await SharedPreferences.getInstance();
      touchControls = p.getBool(_touchKey) ?? platform.isMobile;
    } catch (_) {}
    state.options['touchControls'] = touchControls;
    _applyInputRepeat();
    _applyLanguage();
    _applyHaptics();
    await refreshSaves();
    notifyListeners();
  }

  /// Acumula o tempo de jogo em segundos inteiros (usado pelo ciclo dia/noite).
  void tickPlayTime(double dt) {
    if (dt <= 0) return;
    _playTimeCarry += dt;
    if (_playTimeCarry < 1) return;
    final whole = _playTimeCarry.floor();
    _playTimeCarry -= whole;
    state.playTimeSeconds += whole;
  }

  Future<void> refreshSaves() async {
    SaveService.lastDiscardedSaveVersion = null;
    saveSlots = await SaveService.listSlots();
    await SaveService.purgeInvalidSlots();
    hasSave = saveSlots.any((slot) => slot != null);
  }

  bool get muted => AudioService.instance.muted;

  String get textSpeed =>
      normalizeTextSpeed(state.options['textSpeed'] as String?);
  bool get battleAnimations => state.options['battleAnimations'] != false;
  String get colorMode =>
      normalizeColorMode(state.options['colorMode'] as String?);
  String get screenMode =>
      normalizeScreenMode(state.options['screenMode'] as String?);
  String get dpadSensitivity =>
      normalizeDpadSensitivity(state.options['dpadSensitivity'] as String?);
  String get textSize =>
      normalizeTextSize(state.options['textSize'] as String?);
  double get textScale => textScaleFactor(textSize);
  bool get highContrast => state.options['highContrast'] == true;
  bool get reduceFlashes => state.options['reduceFlashes'] == true;
  bool get vibration => state.options['vibration'] != false;
  String get language =>
      normalizeLanguage(state.options['language'] as String?);

  KeyBindings get keyBindings => KeyBindings.fromOptions(state.options);

  /// Enquanto true, o Shell ignora eventos de teclado (captura de remap).
  bool capturingKey = false;

  void bindKey(Btn btn, LogicalKeyboardKey key) {
    final bindings = keyBindings..bind(btn, key);
    state.options['keyBindings'] = bindings.toJson();
    notifyListeners();
  }

  void resetKeyBindings() {
    state.options.remove('keyBindings');
    notifyListeners();
  }

  void _applyInputRepeat() {
    final (delay, interval) = dpadRepeatTiming(dpadSensitivity);
    input.repeatDelay = Duration(milliseconds: delay);
    input.repeatInterval = Duration(milliseconds: interval);
  }

  void cycleDpadSensitivity(int delta) {
    state.options['dpadSensitivity'] = nextDpadSensitivity(
      dpadSensitivity,
      delta,
    );
    _applyInputRepeat();
    notifyListeners();
  }

  void cycleTextSize(int delta) {
    state.options['textSize'] = nextTextSize(textSize, delta);
    notifyListeners();
  }

  void toggleHighContrast() {
    state.options['highContrast'] = !highContrast;
    notifyListeners();
  }

  void toggleReduceFlashes() {
    state.options['reduceFlashes'] = !reduceFlashes;
    notifyListeners();
  }

  void toggleVibration() {
    state.options['vibration'] = !vibration;
    _applyHaptics();
    notifyListeners();
  }

  void _applyHaptics() => Haptics.enabled = vibration;

  void cycleLanguage(int delta) {
    state.options['language'] = nextLanguage(language, delta);
    _applyLanguage();
    notifyListeners();
  }

  void _applyLanguage() {
    Data.language = language;
  }

  void setTextSpeed(String value) {
    state.options['textSpeed'] = normalizeTextSpeed(value);
    notifyListeners();
  }

  void cycleTextSpeed(int delta) =>
      setTextSpeed(nextTextSpeed(textSpeed, delta));

  void toggleBattleAnimations() {
    state.options['battleAnimations'] = !battleAnimations;
    notifyListeners();
  }

  void cycleColorMode([int delta = 1]) {
    state.options['colorMode'] = nextColorMode(colorMode, delta);
    notifyListeners();
  }

  void cycleScreenMode([int delta = 1]) {
    state.options['screenMode'] = nextScreenMode(screenMode, delta);
    game?.refreshViewport();
    notifyListeners();
  }

  int get bgmStep => (AudioService.instance.bgmVolume * 8).round().clamp(0, 8);
  int get sfxStep => (AudioService.instance.sfxVolume * 8).round().clamp(0, 8);
  int get masterStep =>
      (AudioService.instance.masterVolume * 8).round().clamp(0, 8);

  Future<void> toggleMute() async {
    await AudioService.instance.toggleMute();
    state.options['sound'] = !AudioService.instance.muted;
    notifyListeners();
  }

  Future<void> setBgmVolume(double value) async {
    final v = value.clamp(0.0, 1.0);
    state.options['volumeBgm'] = v;
    await AudioService.instance.setBgmVolume(v);
    notifyListeners();
  }

  Future<void> setSfxVolume(double value) async {
    final v = value.clamp(0.0, 1.0);
    state.options['volumeSfx'] = v;
    await AudioService.instance.setSfxVolume(v);
    notifyListeners();
  }

  Future<void> setMasterVolume(double value) async {
    final v = value.clamp(0.0, 1.0);
    state.options['volumeMaster'] = v;
    await AudioService.instance.setMasterVolume(v);
    notifyListeners();
  }

  Future<void> adjustBgm(int delta) =>
      setBgmVolume(volumeStepValue(nextVolumeStep(bgmStep, delta)));

  Future<void> adjustSfx(int delta) =>
      setSfxVolume(volumeStepValue(nextVolumeStep(sfxStep, delta)));

  Future<void> adjustMaster(int delta) =>
      setMasterVolume(volumeStepValue(nextVolumeStep(masterStep, delta)));

  /// Aplica volumes/SOM salvos no estado ao [AudioService].
  Future<void> applyAudioOptions() async {
    final o = state.options;
    await AudioService.instance.setVolumes(
      master: (o['volumeMaster'] as num?)?.toDouble(),
      bgm: (o['volumeBgm'] as num?)?.toDouble(),
      sfx: (o['volumeSfx'] as num?)?.toDouble(),
    );
    final sound = o['sound'] != false;
    if (sound == AudioService.instance.muted) {
      await AudioService.instance.setMuted(!sound);
    }
  }

  void setSelectedSlot(int slot) {
    selectedSlot = slot.clamp(0, SaveService.slotCount - 1);
    notifyListeners();
  }

  // ------------------------------------------------------------ ciclo de jogo
  GameState _freshState() =>
      Data.isGen1 ? GameState.newGen1Game() : GameState.newGame();

  void newGame() {
    // Opções escolhidas no título (som, texto, paleta, controles) continuam.
    final options = Map<String, dynamic>.from(state.options);
    state = _freshState();
    state.options.addAll(options);
    _enter();
  }

  /// Abre a intro do professor (gênero + nomes) antes de começar o jogo.
  ///
  /// Mantém [state] atual para preservar as opções escolhidas no título;
  /// [completeNewGame] é quem cria o estado definitivo. Testes e atalhos podem
  /// continuar usando [newGame] para entrar direto com os nomes padrão.
  void startNewGame() {
    _resetHint();
    input.reset();
    input.onWorldPress = null;
    game = null;
    dialog = null;
    battle = null;
    activeShop = null;
    dexOpen = false;
    pcOpen = false;
    encounterPending = false;
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _battleCompleter = null;
    screens.resetTo(AppScreen.newGameIntro);
    notifyListeners();
  }

  /// Conclui a intro e entra no mundo com o nome/gênero escolhidos.
  void completeNewGame({
    required String playerName,
    required String rivalName,
    required String gender,
  }) {
    final options = Map<String, dynamic>.from(state.options);
    final name = playerName.trim();
    final rival = rivalName.trim();
    state = _freshState()
      ..playerName = name.isEmpty ? 'JOGADOR' : name
      ..rivalName = rival.isEmpty ? 'DAVI' : rival
      ..gender = gender == 'girl' ? 'girl' : 'boy';
    state.options.addAll(options);
    _enter();
  }

  Future<void> continueGame({int? slot}) async {
    final useSlot = slot ?? selectedSlot;
    final s = await SaveService.load(slot: useSlot);
    if (s == null) return;
    selectedSlot = useSlot;
    state = s;
    _enter();
  }

  void _enter() {
    _resetHint();
    input.reset();
    input.onWorldPress = (b) {
      if (modal || game == null) return;
      switch (b) {
        case Btn.a:
          game!.interact();
        case Btn.b:
        case Btn.start:
          openPause();
        case Btn.select:
          unawaited(toggleMute());
        default:
          break;
      }
    };
    dialog = null;
    battle = null;
    activeShop = null;
    dexOpen = false;
    pcOpen = false;
    encounterPending = false;
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _battleCompleter = null;
    screens.resetTo(AppScreen.overworld);
    _applyInputRepeat();
    _applyLanguage();
    _applyHaptics();
    game = RpgGame(this);
    unawaited(applyAudioOptions());
    notifyListeners();
  }

  void exitToTitle() {
    _resetHint();
    game = null;
    dialog = null;
    battle = null;
    activeShop = null;
    dexOpen = false;
    pcOpen = false;
    encounterPending = false;
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _battleCompleter = null;
    screens.resetTo(AppScreen.title);
    input.reset();
    init();
  }

  void toggleTouch() {
    touchControls = !touchControls;
    state.options['touchControls'] = touchControls;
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
      // A fonte Gen 1 ainda não tem script de introdução; entra direto no mapa.
      if (Scripts.isLoaded && Scripts.engine.get('intro_home') != null) {
        runScript('intro_home');
      } else {
        onMapEntered(state.mapId);
      }
    } else {
      onMapEntered(state.mapId);
    }
  }

  /// Exibe uma dica contextual uma única vez ao entrar em um mapa.
  void onMapEntered(String mapId) {
    final next = nextTutorialHint(state, mapId);
    if (next == null) return;
    state.flags.add('hint:${next.id}');
    hint = Data.string(next.textKey, next.fallback);
    _hintTimer?.cancel();
    _hintTimer = Timer(const Duration(seconds: 7), clearHint);
    game?.overlays.add('hint');
    notifyListeners();
  }

  void clearHint() {
    _hintTimer?.cancel();
    _hintTimer = null;
    if (hint == null) return;
    hint = null;
    game?.overlays.remove('hint');
    notifyListeners();
  }

  void _resetHint() {
    _hintTimer?.cancel();
    _hintTimer = null;
    hint = null;
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  Future<bool> saveGame({int? slot}) async {
    // O mapa pode ainda não ter carregado (ex.: autosave durante o onLoad).
    try {
      game?.syncState();
    } catch (_) {}
    final ok = await SaveService.save(state, slot: slot ?? selectedSlot);
    if (ok) {
      await refreshSaves();
    }
    return ok;
  }

  /// Autosave de segurança ao ir para segundo plano.
  ///
  /// Só grava com o jogo em andamento e fora de batalha/cutscene, para não
  /// capturar um estado transitório (time trocando, script no meio etc.).
  Future<bool> autosave() async {
    if (!inGame || game == null) return false;
    if (battle != null || dialog != null || _scriptRunning) return false;
    final top = screens.top;
    if (top == AppScreen.battle ||
        top == AppScreen.dialog ||
        top == AppScreen.newGameIntro) {
      return false;
    }
    return saveGame();
  }

  Future<bool> deleteSlot(int slot) async {
    final ok = await SaveService.delete(slot);
    await refreshSaves();
    if (ok) notifyListeners();
    return ok;
  }

  // ------------------------------------------------------------ diálogos
  void showDialog(
    List<String> pages, {
    List<String> choices = const [],
    String? iconAsset,
    void Function(int)? onChoice,
    VoidCallback? onDone,
  }) {
    dialog = DialogRequest(pages,
        choices: choices,
        iconAsset: iconAsset,
        onChoice: onChoice,
        onDone: onDone);
    screens.push(AppScreen.dialog);
    game?.overlays.add('dialog');
    notifyListeners();
  }

  /// Versão aguardável, usada pelos scripts. Retorna o índice escolhido
  /// (ou null quando não havia escolhas).
  Future<int?> showDialogAsync(
    List<String> pages, {
    List<String> choices = const [],
    String? iconAsset,
  }) {
    final completer = Completer<int?>();
    showDialog(
      pages.isEmpty ? const [''] : pages,
      choices: choices,
      iconAsset: iconAsset,
      onChoice: (i) {
        if (!completer.isCompleted) completer.complete(i);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete(null);
      },
    );
    return completer.future;
  }

  void closeDialog(int choice) {
    final d = dialog;
    dialog = null;
    game?.overlays.remove('dialog');
    if (screens.top == AppScreen.dialog) screens.pop();
    notifyListeners();
    if (d == null) return;
    if (d.choices.isNotEmpty) d.onChoice?.call(choice);
    d.onDone?.call();
  }

  // ------------------------------------------------------------ scripts
  Future<void> runScript(String id) async {
    if (!Scripts.isLoaded) return;
    if (_scriptRunning) return;
    _scriptRunning = true;
    try {
      await Scripts.run(id, this);
    } catch (e) {
      showDialog(['Erro no evento: $e']);
    } finally {
      _scriptRunning = false;
    }
  }

  @override
  Future<void> showText(List<String> pages) async {
    if (pages.isEmpty) return;
    await showDialogAsync(pages);
  }

  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async {
    final choice = await showDialogAsync(pages, choices: labels);
    return choice ?? -1;
  }

  @override
  Future<bool> runBattle(String trainerId) async {
    final trainer = Data.trainers[trainerId];
    if (trainer == null) {
      showDialog(['Treinador desconhecido: $trainerId']);
      return false;
    }
    _battleNpc = null;
    _battleTrainerId = trainerId;
    _scriptBattle = true;
    _battleCompleter = Completer<BattleResult>();
    _registerTrainerSeen(trainer);
    await _startTrainerTransition(trainerId, trainer);
    final result = await _battleCompleter!.future;
    if (result == BattleResult.win) {
      if (trainer.afterLines.isNotEmpty) {
        await showDialogAsync(trainer.afterLines);
      }
      return true;
    }
    return false;
  }

  /// Constrói a batalha de [trainer] com o fundo do mapa atual.
  Battle _trainerBattle(TrainerDef trainer) => Battle(
        playerTeam: state.team,
        enemyTeam: _buildTrainerTeam(trainer),
        state: state,
        isTrainer: true,
        trainerName: trainer.name,
        trainerSprite: trainer.sprite,
        battleBg: _battleBgKey(),
        battleWeather: _battleWeatherKey(),
        battleDayPhase: _battleDayPhaseKey(),
        ruleset: gen1Ruleset,
        rng: _rng,
      );

  /// Toca a transição de encontro (flash + jingle + cry) antes de iniciar a
  /// batalha de treinador. Sem jogo ativo (testes), inicia direto.
  Future<void> _startTrainerTransition(
    String trainerId,
    TrainerDef trainer,
  ) async {
    final g = game;
    final battle = _trainerBattle(trainer);
    if (g == null) {
      _beginBattle(battle);
      return;
    }
    final lead = trainer.team.isEmpty
        ? ''
        : _resolveTrainerSpecies(trainer.team.first.species);
    final done = Completer<void>();
    encounterPending = true;
    g.startEncounter(
      lead,
      () {
        encounterPending = false;
        _beginBattle(battle);
        if (!done.isCompleted) done.complete();
      },
      kind: encounterKindForTrainer(trainerId, trainer.sprite),
    );
    await done.future;
  }

  List<Creature> _buildTrainerTeam(TrainerDef trainer) {
    return [
      for (final mon in trainer.team)
        Creature.create(_resolveTrainerSpecies(mon.species), mon.level,
            rng: _rng)
    ];
  }

  String _resolveTrainerSpecies(String species) {
    if (species != 'rivalStarter') return species;
    final starterFlag = state.flags.firstWhere(
      (f) => f.startsWith('starter:'),
      orElse: () => 'starter:${Data.starters.first}',
    );
    final starter = starterFlag.substring('starter:'.length);
    return Data.rivalPickFor(starter);
  }

  @override
  void setFlag(String flag) {
    if (flag.isEmpty) return;
    state.flags.add(flag);
  }

  @override
  void clearFlag(String flag) => state.flags.remove(flag);

  @override
  bool hasFlag(String flag) => state.flags.contains(flag);

  @override
  int get badgeCount => state.badgeCount;

  @override
  int itemCount(String itemId) => state.itemCount(itemId);

  @override
  bool hasSpecies(String speciesId) => state.hasSpecies(speciesId);

  @override
  void giveItem(String itemId, int count) {
    if (itemId.isEmpty || count <= 0) return;
    state.addItem(itemId, count);
    if (Data.items[itemId]?.isKey ?? false) {
      AudioService.instance.playJingle('jingle_key');
    }
  }

  @override
  bool takeItem(String itemId, int count) {
    if (itemId.isEmpty || count <= 0) return false;
    if (state.itemCount(itemId) < count) return false;
    for (var i = 0; i < count; i++) {
      state.useItem(itemId);
    }
    return true;
  }

  @override
  bool takeSpecies(String speciesId) => state.removeSpecies(speciesId);

  @override
  void giveCreature(String species, int level) {
    final c = Creature.create(species, level, rng: _rng);
    state.addCreature(c);
  }

  @override
  void giveMoney(int amount) {
    state.addMoney(amount);
    if (amount > 0) AudioService.instance.sfx('sfx_coin');
  }

  @override
  void healParty() {
    state.healAll();
    AudioService.instance.sfx('sfx_heal');
  }

  @override
  Future<void> warp(String mapId, int x, int y, String dir) async {
    game?.warpToNamed(mapId, x, y, dir);
  }

  @override
  void playSfx(String asset) {
    if (asset.isNotEmpty) AudioService.instance.sfx(asset);
  }

  @override
  void playBgm(String asset) {
    if (asset.isNotEmpty) AudioService.instance.playBgm(asset);
  }

  @override
  void emote(String npcId, String emote) => game?.showEmote(npcId, emote);

  @override
  void openShop(String shopId) {
    final shop = Data.shops[shopId];
    if (shop == null) {
      showDialog(['Não há loja aqui.', 'Volte mais tarde!']);
      return;
    }
    activeShop = shop;
    screens.push(AppScreen.shop);
    game?.overlays.add('shop');
    notifyListeners();
  }

  void closeShop() {
    activeShop = null;
    game?.overlays.remove('shop');
    if (screens.top == AppScreen.shop) screens.pop();
    notifyListeners();
  }

  @override
  void openPc() {
    pcOpen = true;
    screens.push(AppScreen.pc);
    game?.overlays.add('pc');
    notifyListeners();
  }

  void closePc() {
    pcOpen = false;
    game?.overlays.remove('pc');
    if (screens.top == AppScreen.pc) screens.pop();
    notifyListeners();
  }

  @override
  void openDex() {
    dexOpen = true;
    screens.push(AppScreen.dex);
    game?.overlays.add('dex');
    notifyListeners();
  }

  void closeDex() {
    dexOpen = false;
    game?.overlays.remove('dex');
    if (screens.top == AppScreen.dex) screens.pop();
    notifyListeners();
  }

  @override
  Future<void> fade(bool out) async {
    final g = game;
    if (g == null) return;
    await g.scriptFade(out);
  }

  // ------------------------------------------------------------ NPCs
  /// Script explícito do NPC ou o vinculado ao `textId` (scripts Gen 1).
  String? _npcScript(NpcDef npc) {
    final explicit = npc.script;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return Scripts.scriptForTextId(npc.properties['textId']?.toString());
  }

  void interactNpc(NpcDef npc) {
    final script = _npcScript(npc);
    if (script != null && script.isNotEmpty && Scripts.isLoaded) {
      runScript(script);
      return;
    }
    if (npc.properties['staticSpecies'] is String) {
      startStatic(npc);
      return;
    }
    // No Red o Oak entrega o inicial no laboratório; o NPC carrega o sprite
    // original, mas o gerador genérico de mapas o marcou como `talk`.
    final isOak = Data.isGen1 &&
        npc.properties['originalSprite'] == 'SPRITE_OAK' &&
        state.mapId == 'oaks_lab';
    switch (isOak ? NpcRole.prof : npc.role) {
      case NpcRole.nurse:
        showDialog(
          ['Bem-vindo ao Centro de Cura!', 'Deseja curar suas criaturas?'],
          choices: ['SIM', 'NÃO'],
          onChoice: (i) {
            if (i == 0) {
              state.healAll();
              AudioService.instance.sfx('sfx_heal');
              showDialog(
                  ['Pronto! Suas criaturas estão saudáveis!', 'Volte sempre!']);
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
            choices: [
              for (final id in Data.starters)
                Data.species[id]!.name.toUpperCase()
            ],
            onChoice: (i) {
              final id = Data.starters[i];
              final c = Creature.create(id, 5, rng: _rng);
              state.addCreature(c);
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
        } else if (npc.trainerId != null) {
          startTrainer(npc);
        }
      case NpcRole.talk:
        showDialog(npc.lines);
      case NpcRole.shop:
        openShop(npc.properties['shopId']?.toString() ?? '');
      case NpcRole.pc:
        openPc();
      case NpcRole.dex:
        openDex();
      case NpcRole.trigger:
        break;
    }
  }

  // ------------------------------------------------------------ batalha
  void startWild(
    MapDef m, {
    String? tableId,
    EncounterMethod method = EncounterMethod.grass,
  }) {
    if (encounterPending) return;
    final forced = tableId == null ? null : Data.encounters[tableId];
    final methodId = encounterTableIdFor(m, method);
    final table = forced ?? Data.encounters[methodId ?? m.encounterId ?? m.id];
    final rareWild = forced != null &&
        (forced.requiresFlag != null || forced.requiresBadges > 0);
    String? species;
    int? level;
    if (table != null && table.slots.isNotEmpty) {
      // Repelente: tenta slots até achar um nível acima do líder.
      final tries = state.repelActive ? 32 : 1;
      for (var i = 0; i < tries; i++) {
        final slot = table.pick(_rng)!;
        final lvl =
            slot.minLevel + _rng.nextInt(slot.maxLevel - slot.minLevel + 1);
        if (!state.repelBlocks(lvl)) {
          species = slot.species;
          level = lvl;
          break;
        }
      }
    } else if (m.wildPool.isNotEmpty) {
      final tries = state.repelActive ? 32 : 1;
      for (var i = 0; i < tries; i++) {
        final lvl = m.wildMin + _rng.nextInt(m.wildMax - m.wildMin + 1);
        if (!state.repelBlocks(lvl)) {
          species = m.wildPool[_rng.nextInt(m.wildPool.length)];
          level = lvl;
          break;
        }
      }
    }
    if (species == null || level == null) return;
    state.registerSeen(species);
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _scriptBattle = false;
    final battle = Battle(
      playerTeam: state.team,
      enemyTeam: [Creature.create(species, level, rng: _rng)],
      state: state,
      rareWild: rareWild,
      battleBg: m.battleBg,
      battleWeather: weatherForMap(
        m.id,
        battleBg: m.battleBg,
        properties: m.properties,
      ).name,
      battleDayPhase: _battleDayPhaseKey(),
      ruleset: gen1Ruleset,
      rng: _rng,
    );
    final legendary = Data.species[species]?.rarity == Rarity.legendary;
    final g = game;
    if (g == null) {
      _beginBattle(battle);
      return;
    }
    encounterPending = true;
    AudioService.instance.sfx('sfx_encounter', priority: 95);
    g.startEncounter(
      species,
      () {
        encounterPending = false;
        _beginBattle(battle);
      },
      kind: encounterKindForWild(
        m.battleBg,
        rare: rareWild || legendary,
      ),
    );
  }

  /// Pesca (T3 liga a Vara a este ponto de entrada).
  void startFishing(MapDef m, {String? tableId}) =>
      startWild(m, tableId: tableId, method: EncounterMethod.fishing);

  void startTrainer(NpcDef npc) {
    final script = _npcScript(npc);
    if (script != null && script.isNotEmpty && Scripts.isLoaded) {
      runScript(script);
      return;
    }
    final trainerId = npc.trainerId;
    if (trainerId == null) {
      showDialog(npc.lines);
      return;
    }
    final trainer = Data.trainers[trainerId];
    if (trainer == null) {
      showDialog(npc.lines);
      return;
    }
    _battleNpc = npc;
    _battleTrainerId = trainerId;
    _scriptBattle = false;
    _registerTrainerSeen(trainer);
    showDialog(npc.lines, onDone: () {
      unawaited(_startTrainerTransition(trainerId, trainer));
    });
  }

  /// Encontro estático (ex.: lendários e Voltorb disfarçados do Red).
  void startStatic(NpcDef npc) {
    final species = npc.properties['staticSpecies']?.toString();
    if (species == null || species.isEmpty) return;
    final flag = 'static:${npc.id}';
    if (state.flags.contains(flag)) {
      showDialog(npc.afterLines.isEmpty ? npc.lines : npc.afterLines);
      return;
    }
    final level = (npc.properties['staticLevel'] as num?)?.toInt() ?? 5;
    final m = Maps.isLoaded ? Maps.all[state.mapId] : null;
    state.registerSeen(species);
    _battleNpc = npc;
    _battleTrainerId = null;
    _battleStaticFlag = flag;
    _scriptBattle = false;
    final b = Battle(
      playerTeam: state.team,
      enemyTeam: [Creature.create(species, level, rng: _rng)],
      state: state,
      battleBg: m?.battleBg ?? _battleBgKey(),
      battleWeather: _battleWeatherKey(),
      battleDayPhase: _battleDayPhaseKey(),
      ruleset: gen1Ruleset,
      rng: _rng,
    );
    if (npc.lines.isEmpty) {
      _beginBattle(b);
    } else {
      showDialog(npc.lines, onDone: () => _beginBattle(b));
    }
  }

  String _battleBgKey() {
    if (!Maps.isLoaded) return 'grass';
    return Maps.all[state.mapId]?.battleBg ?? 'grass';
  }

  String _battleWeatherKey() {
    if (!Maps.isLoaded) return 'none';
    final m = Maps.all[state.mapId];
    if (m == null) return 'none';
    return weatherForMap(
      m.id,
      battleBg: m.battleBg,
      properties: m.properties,
    ).name;
  }

  String _battleDayPhaseKey() => dayPhaseForSeconds(state.playTimeSeconds).name;

  void _registerTrainerSeen(TrainerDef trainer) {
    for (final mon in trainer.team) {
      state.registerSeen(_resolveTrainerSpecies(mon.species));
    }
  }

  void _beginBattle(Battle b) {
    battle = b;
    screens.push(AppScreen.battle);
    AudioService.instance.playBgm(_battleBgm(b));
    game?.overlays.add('battle');
    notifyListeners();
  }

  bool _isLeaderBattle(String? id) =>
      id == 'lider' ||
      id == 'lider2' ||
      id == 'champion' ||
      (id?.startsWith('elite') ?? false);

  String _battleBgm(Battle b) {
    if (!b.isTrainer) {
      final enemy = b.enemyTeam.isEmpty
          ? null
          : Data.species[b.enemyTeam.first.speciesId];
      if (enemy?.rarity == Rarity.legendary) return 'bgm_legendary';
      return 'bgm_battle_wild';
    }
    if (_isLeaderBattle(_battleTrainerId)) return 'bgm_battle_leader';
    return 'bgm_battle_trainer';
  }

  String _victoryJingle(Battle b) {
    if (!b.isTrainer) return 'bgm_victory_wild';
    if (_isLeaderBattle(_battleTrainerId)) return 'bgm_victory_leader';
    return 'bgm_victory_trainer';
  }

  void finishBattle(BattleResult r) {
    final b = battle;
    battle = null;
    game?.overlays.remove('battle');
    if (screens.top == AppScreen.battle) screens.pop();
    notifyListeners();

    final npc = _battleNpc;
    final trainerId = _battleTrainerId;
    final trainer = trainerId == null ? null : Data.trainers[trainerId];
    final staticFlag = _battleStaticFlag;
    final scripted = _scriptBattle;
    final completer = _battleCompleter;
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _scriptBattle = false;
    _battleCompleter = null;

    if (b == null) {
      if (completer != null && !completer.isCompleted) completer.complete(r);
      return;
    }

    switch (r) {
      case BattleResult.caught:
        final c = b.captured;
        if (c != null) {
          final box = state.addCreature(c);
          showDialog([
            box < 0
                ? '${c.name} entrou para a sua equipe!'
                : '${c.name} foi enviado para a caixa ${box + 1}!'
          ]);
        }
        AudioService.instance.playMap(state.mapId);
      case BattleResult.win:
        for (final c in state.team) {
          state.registerCaught(c.speciesId);
        }
        var earnedBadge = false;
        if (trainerId != null && trainer != null) {
          state.flags.add('beat:$trainerId');
          var badgePrize = 0;
          final badgeIndex = trainer.badge;
          if (badgeIndex != null &&
              badgeIndex >= 0 &&
              badgeIndex < 8 &&
              !state.hasBadge(badgeIndex)) {
            state.setBadge(badgeIndex);
            badgePrize = 500;
            earnedBadge = true;
          }
          final prize =
              trainer.strongestLevel * trainer.moneyBonus + badgePrize;
          state.addMoney(prize);
          AudioService.instance.sfx('sfx_coin');
          if (trainerId == 'champion') {
            finishLeague();
          } else if (!scripted && npc != null && npc.afterLines.isNotEmpty) {
            showDialog([
              'Você recebeu ¥$prize!',
              if (badgePrize > 0) 'Insígnia conquistada! +¥$badgePrize',
              ...npc.afterLines,
            ]);
          } else if (!scripted) {
            showDialog([
              'Você recebeu ¥$prize!',
              if (badgePrize > 0) 'Insígnia conquistada! +¥$badgePrize',
            ]);
          }
        }
        if (staticFlag != null) {
          state.flags.add(staticFlag);
          if (npc != null && npc.afterLines.isNotEmpty) {
            showDialog(npc.afterLines);
          }
        }
        AudioService.instance.playJingle(
          earnedBadge ? 'jingle_badge' : _victoryJingle(b),
          thenBgm: AudioService.instance.mapBgmAsset(state.mapId),
        );
      case BattleResult.lose:
        state.healAll();
        game?.teleport(state.healMap, state.healX, state.healY);
        AudioService.instance.sfx('sfx_heal');
        AudioService.instance.playMap(state.healMap);
        showDialog([
          'Você ficou sem criaturas aptas...',
          'Você correu para o Centro de Cura e elas foram curadas.',
        ]);
      case BattleResult.run:
        AudioService.instance.playMap(state.mapId);
    }

    if (completer != null && !completer.isCompleted) completer.complete(r);
  }

  /// Ensina o golpe de um TM e consome o item apenas quando o golpe entra.
  TmTeachResult teachTm(String tmId, Creature creature, {int? replaceSlot}) {
    final tm = Data.tms[tmId];
    if (tm == null) {
      return const TmTeachResult(TmTeachStatus.invalid, 'TM desconhecida.');
    }
    if (state.itemCount(tm.item) <= 0) {
      return const TmTeachResult(
          TmTeachStatus.invalid, 'Você não tem essa TM.');
    }
    final result = TmLogic.teach(creature, tm.move, replaceSlot: replaceSlot);
    if (result.learned) {
      // HMs são reutilizáveis; TMs são consumidas ao ensinar.
      if (!tm.hm) state.useItem(tm.item);
      AudioService.instance.sfx('sfx_select');
    }
    return result;
  }

  /// Corda de Fuga: volta ao último Centro de Cura e consome o item.
  bool useEscapeRope() {
    if (state.itemCount('escape_rope') <= 0) return false;
    state.useItem('escape_rope');
    game?.teleport(state.healMap, state.healX, state.healY);
    AudioService.instance.sfx('sfx_save');
    AudioService.instance.playMap(state.healMap);
    return true;
  }

  /// Doce Raro: sobe um nível fora da batalha e consome só quando aplica.
  String useRareCandyOutside(Creature creature) {
    final result = RareCandyLogic.apply(creature);
    if (result.raised) state.useItem('rare_candy');
    return result.message;
  }

  /// Usa um golpe de campo disponível (Surf também aceita a flag da história).
  bool canUseFieldMove(FieldMove move) => move == FieldMove.surf
      ? FieldMoves.canSurf(state)
      : FieldMoves.knows(state, move);

  /// Encerra a jornada após a vitória sobre o Campeão da Liga.
  ///
  /// Idempotente: a flag `ending` impede duplicar o Hall da Fama em revanches.
  /// Saves antigos que já têm `champion` continuam válidos (raros liberados).
  void finishLeague() {
    if (state.flags.contains('ending')) return;
    state.flags
      ..add('champion')
      ..add('ending');
    state.hallOfFame.add(_hallEntry());
    showDialog(
      [
        'Você venceu o Campeão da Liga GPMON!',
        'Uma nova lenda nasce hoje.',
      ],
      onDone: openEnding,
    );
  }

  Map<String, dynamic> _hallEntry() {
    final now = DateTime.now();
    final date = '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final time =
        '${(state.playTimeSeconds ~/ 3600).toString().padLeft(2, '0')}:'
        '${((state.playTimeSeconds % 3600) ~/ 60).toString().padLeft(2, '0')}';
    return {
      'name': state.playerName,
      'team': [
        for (final c in state.team)
          {'species': c.speciesId, 'name': c.name, 'level': c.level}
      ],
      'badges': state.badgeCount,
      'time': time,
      'date': date,
    };
  }

  void openEnding() {
    endingOpen = true;
    screens.push(AppScreen.hallOfFame);
    game?.overlays.add('ending');
    AudioService.instance.playJingle('bgm_victory_leader');
    notifyListeners();
  }

  void showCredits() {
    if (screens.top == AppScreen.hallOfFame) screens.push(AppScreen.credits);
    notifyListeners();
  }

  void showHall() {
    if (screens.top == AppScreen.credits) screens.pop();
    notifyListeners();
  }

  void closeEnding({bool toTitle = false}) {
    endingOpen = false;
    game?.overlays.remove('ending');
    while (screens.top == AppScreen.hallOfFame ||
        screens.top == AppScreen.credits) {
      screens.pop();
    }
    if (toTitle) {
      exitToTitle();
    } else {
      notifyListeners();
    }
  }

  // ------------------------------------------------------------ pausa
  void openPause() {
    if (modal || game == null) return;
    screens.push(AppScreen.menu);
    game!.overlays.add('pause');
    notifyListeners();
  }

  void closePause() {
    game?.overlays.remove('pause');
    if (screens.top == AppScreen.menu) screens.pop();
    notifyListeners();
  }

  /// Usa uma Poção fora de batalha. Retorna mensagem para exibir.
  String usePotionOutside(Creature c) => useMedicineOutside(c, 'potion');

  /// Usa um item de medicina (cura, status ou revive) fora de batalha.
  String useMedicineOutside(Creature c, String itemId) {
    final item = Data.items[itemId];
    if (item == null) return 'Item desconhecido.';
    final name = item.name;
    if (state.itemCount(itemId) <= 0) return 'Você não tem $name!';
    final kind = item.effect['kind'] as String? ?? 'heal';
    switch (kind) {
      case 'heal':
        final amount = item.effectInt('amount', 20);
        final cures = item.effect['cureStatus'] == true;
        if (c.fainted) return '${c.name} está sem energia!';
        if (c.hp >= c.maxHp && !(cures && c.status != Status.none)) {
          return 'Não terá efeito.';
        }
        if (!state.useItem(itemId)) return 'Você não tem $name!';
        c.hp = min(c.maxHp, c.hp + amount);
        if (cures && c.status != Status.none) {
          c.status = Status.none;
          c.sleepTurns = 0;
        }
        notifyListeners();
        return '${c.name} recuperou HP!';
      case 'status':
        final curesAll = item.effect['curesAll'] == true;
        final cures =
            (item.effect['cures'] as List?)?.cast<String>() ?? const <String>[];
        if (c.fainted) return '${c.name} está sem energia!';
        if (c.status == Status.none ||
            !(curesAll || cures.contains(_statusId(c.status)))) {
          return 'Não terá efeito.';
        }
        if (!state.useItem(itemId)) return 'Você não tem $name!';
        c.status = Status.none;
        c.sleepTurns = 0;
        notifyListeners();
        return '${c.name} ficou curado!';
      case 'revive':
        if (!c.fainted) return 'Não terá efeito.';
        final frac = (item.effect['fraction'] as num?)?.toDouble() ?? 0.5;
        if (!state.useItem(itemId)) return 'Você não tem $name!';
        c.hp = frac >= 1 ? c.maxHp : max(1, (c.maxHp * frac).round());
        c.status = Status.none;
        c.sleepTurns = 0;
        notifyListeners();
        return '${c.name} foi revivido!';
      default:
        return 'Use este item durante a batalha.';
    }
  }

  static String _statusId(Status status) => switch (status) {
        Status.poison => 'poison',
        Status.toxic => 'toxic',
        Status.burn => 'burn',
        Status.freeze => 'freeze',
        Status.sleep => 'sleep',
        Status.paralysis => 'paralysis',
        Status.none => 'none',
      };
}
