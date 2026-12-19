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
import 'daycare_logic.dart';
import 'encounter_transition.dart';
import 'field_moves.dart';
import 'gym_rewards.dart';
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
import 'shiny.dart';
import 'tm_logic.dart';
import 'test_mode_logic.dart';
import 'tutorial.dart';
import 'world/day_cycle.dart';
import 'world/encounters.dart';
import 'world/fishing.dart';
import 'world/weather.dart';
import 'world_game.dart';

class DialogRequest {
  final List<String> pages;
  final List<String> choices;
  final String? iconAsset;
  final String? tradeGive;
  final String? tradeReceive;
  final void Function(int)? onChoice;
  final VoidCallback? onDone;
  DialogRequest(this.pages,
      {this.choices = const [],
      this.iconAsset,
      this.tradeGive,
      this.tradeReceive,
      this.onChoice,
      this.onDone});
}

/// Faixas de latitude da Rota 23 e a insígnia exigida pelo guarda (índice
/// do bitmask; 1 = Onda ... 7 = Liga). A linha 35 libera o lado direito.
const Map<int, int> route23BadgeRows = {
  35: 7,
  56: 6,
  85: 5,
  96: 4,
  105: 3,
  119: 2,
  136: 1,
};

/// Flags de "já mostrou a insígnia" usadas pelos guardas da Rota 23.
const Map<int, String> route23PassedBadgeFlags = {
  1: 'event_passed_cascadebadge_check',
  2: 'event_passed_thunderbadge_check',
  3: 'event_passed_rainbowbadge_check',
  4: 'event_passed_soulbadge_check',
  5: 'event_passed_marshbadge_check',
  6: 'event_passed_volcanobadge_check',
  7: 'event_passed_earthbadge_check',
};

const Map<String, int> _route23GuardBadges = {
  'TEXT_ROUTE23_GUARD1': 7,
  'TEXT_ROUTE23_GUARD2': 6,
  'TEXT_ROUTE23_SWIMMER1': 5,
  'TEXT_ROUTE23_SWIMMER2': 4,
  'TEXT_ROUTE23_GUARD3': 3,
  'TEXT_ROUTE23_GUARD4': 2,
  'TEXT_ROUTE23_GUARD5': 1,
};

const Set<String> _routeGateGuardTextIds = {
  'TEXT_ROUTE16GATE1F_GUARD',
  'TEXT_ROUTE18GATE1F_GUARD',
  'TEXT_ROUTE22GATE_GUARD',
};

class GameController extends ChangeNotifier implements ScriptHost {
  GameController({PlatformInfo? platform, Random? rng})
      : platform = platform ?? const IoPlatformInfo(),
        _rng = rng ?? Random() {
    input.onButtonDown = (b) {
      if (b.isDir || b == Btn.a || b == Btn.b) Haptics.light();
    };
  }

  final PlatformInfo platform;
  final Random _rng;

  GameState state = GameState.newGame();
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
  bool slotsOpen = false;
  bool testModeOpen = false;
  bool endingOpen = false;
  bool textEntryActive = false;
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

  /// Opção de QA escolhida em OPÇÕES (pode ser desligada sem apagar o save).
  bool get testModeOption => testModeOptionEnabled(state.options);

  /// Modo Teste ativo: opção ligada e save já marcado com `testMode: true`.
  bool get testModeEnabled => testModeOption && state.testMode;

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
      normalizeTextSpeed(optionString(state.options['textSpeed']));
  bool get battleAnimations => state.options['battleAnimations'] != false;
  String get colorMode =>
      normalizeColorMode(optionString(state.options['colorMode']));
  String get screenMode =>
      normalizeScreenMode(optionString(state.options['screenMode']));
  String get dpadSensitivity =>
      normalizeDpadSensitivity(optionString(state.options['dpadSensitivity']));
  String get textSize =>
      normalizeTextSize(optionString(state.options['textSize']));
  double get textScale => textScaleFactor(textSize);
  bool get highContrast => state.options['highContrast'] == true;
  bool get reduceFlashes => state.options['reduceFlashes'] == true;
  bool get vibration => state.options['vibration'] != false;
  String get language =>
      normalizeLanguage(optionString(state.options['language']));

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

  bool get dayNightEnabled => dayNightOptionEnabled(state.options);

  bool get dynamicWeatherEnabled => weatherOptionEnabled(state.options);

  void toggleDayNight() {
    state.options['dayNight'] = !dayNightEnabled;
    notifyListeners();
  }

  void toggleWeather() {
    state.options['weather'] = !dynamicWeatherEnabled;
    notifyListeners();
  }

  /// Liga/desliga a opção de QA. Ligar marca o save permanentemente; desligar
  /// esconde o painel mas preserva `testMode: true` no arquivo.
  void toggleTestMode() {
    final next = !testModeOption;
    state.options['testMode'] = next;
    if (next) state.testMode = true;
    notifyListeners();
  }

  bool get shinyEnabled => shinyOptionEnabled(state.options);

  void toggleShiny() {
    state.options['shinyEnabled'] = !shinyEnabled;
    notifyListeners();
  }

  /// Cria uma criatura e rola shiny somente quando a opção está ligada.
  Creature _newCreature(String species, int level) {
    final c = Creature.create(species, level, rng: _rng);
    if (rollShiny(_rng, enabled: shinyEnabled)) c.shiny = true;
    return c;
  }

  // ------------------------------------------------------------ Modo Teste (QA)
  void openTestPanel() {
    if (!testModeEnabled || testModeOpen) return;
    testModeOpen = true;
    screens.push(AppScreen.testPanel);
    game?.overlays.add('test_panel');
    notifyListeners();
  }

  void closeTestPanel() {
    textEntryActive = false;
    if (!testModeOpen) return;
    testModeOpen = false;
    game?.overlays.remove('test_panel');
    if (screens.top == AppScreen.testPanel) screens.pop();
    notifyListeners();
  }

  /// Teleporta para um mapa conhecido usando um tile andável de entrada.
  String testTeleportTo(String mapId) {
    if (!testModeEnabled) return '';
    if (!Maps.all.containsKey(mapId)) {
      return Data.format('test_unknown', {'name': mapId}, 'Mapa desconhecido.');
    }
    final map = Maps.get(mapId);
    final entry = safeTestEntry(map);
    state
      ..mapId = mapId
      ..x = entry.x
      ..y = entry.y
      ..dir = Dir.down.index;
    closeTestPanel();
    final g = game;
    if (g != null) {
      g.warpToNamed(mapId, entry.x, entry.y, 'down');
    } else {
      notifyListeners();
    }
    return Data.format(
      'test_teleported',
      {'map': testMapNamePt(map)},
      'Teleportado para {map}.',
    );
  }

  /// Cria uma criatura no time (ou próxima caixa) para QA.
  String testGenerateCreature(String speciesId, {int level = 50}) {
    if (!testModeEnabled) return '';
    final sp = Data.species[speciesId];
    if (sp == null) {
      return Data.format('test_unknown', {'name': speciesId}, 'Desconhecido.');
    }
    try {
      final box = state.addCreature(Creature.create(speciesId, level));
      notifyListeners();
      final where = box < 0
          ? Data.string('test_team', 'equipe')
          : Data.format(
              'test_box', {'number': '${box + 1}'}, 'caixa ${box + 1}');
      return Data.format(
        'test_generated',
        {'name': sp.name, 'level': '$level', 'where': where},
        '${sp.name} Nv$level adicionado.',
      );
    } on StateError {
      return Data.string('test_boxes_full', 'Todas as caixas estão cheias.');
    }
  }

  /// Força um encontro selvagem da espécie escolhida no mapa atual.
  String testSpawnWild(String speciesId, {int level = 50}) {
    if (!testModeEnabled) return '';
    final sp = Data.species[speciesId];
    if (sp == null) {
      return Data.format('test_unknown', {'name': speciesId}, 'Desconhecido.');
    }
    final map = Maps.get(state.mapId);
    closeTestPanel();
    _launchWildBattle(
      map,
      speciesId,
      level,
      rareWild: sp.isRare || sp.rarity == Rarity.legendary,
    );
    return Data.format(
      'test_wild_spawned',
      {'name': sp.name, 'level': '$level'},
      'Encontro forçado: ${sp.name} Nv$level.',
    );
  }

  /// Dá 99 unidades de todos os itens (TMs/HMs inclusos) e 999 Master Balls.
  String testGiveAllItems() {
    if (!testModeEnabled) return '';
    for (final id in Data.items.keys) {
      state.addItem(id, 99);
    }
    state.items['master_ball'] = 999;
    notifyListeners();
    return Data.format(
      'test_items_given',
      {'count': '${Data.items.length}'},
      'Itens dados: {count}.',
    );
  }

  /// Maximiza insígnias, dinheiro e moedas do Cassino.
  String testMaxMoneyAndBadges() {
    if (!testModeEnabled) return '';
    state
      ..badges = 0xFF
      ..money = GameState.maxMoney
      ..coins = GameState.maxCoins;
    notifyListeners();
    return Data.string(
        'test_boost_given', 'Insígnias, dinheiro e moedas no máximo.');
  }

  /// Marca todas as 151 espécies como vistas e capturadas na GPDex.
  String testCompleteDex() {
    if (!testModeEnabled) return '';
    final ids = Data.species.keys;
    state.dexSeen.addAll(ids);
    state.dexOwned.addAll(ids);
    notifyListeners();
    return Data.format(
      'test_dex_complete',
      {'count': '${ids.length}'},
      'GPDex completa: {count}.',
    );
  }

  /// Ativa flags de progresso/eventos conhecidos para destravar QA.
  String testApplyStoryFlags() {
    if (!testModeEnabled) return '';
    final flags = collectTestModeFlags();
    state.flags.addAll(flags);
    notifyListeners();
    return Data.format(
      'test_flags_set',
      {'count': '${flags.length}'},
      'Flags ativadas: {count}.',
    );
  }

  /// Remove flags de estáticos e recarrega o mapa atual para eles voltarem.
  String testResetStaticEncounters() {
    if (!testModeEnabled) return '';
    final before = state.flags.length;
    state.flags.removeWhere(isResettableStaticFlag);
    final removed = before - state.flags.length;
    game?.reloadMapForTest();
    notifyListeners();
    return Data.format(
      'test_statics_reset',
      {'count': '$removed'},
      'Estáticos reiniciados: {count}.',
    );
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
      master: normalizeVolume(o['volumeMaster'], 1.0),
      bgm: normalizeVolume(o['volumeBgm'], 0.55),
      sfx: normalizeVolume(o['volumeSfx'], 0.80),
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
  GameState _freshState() => GameState.newGame();

  void newGame() {
    // Opções escolhidas no título (som, texto, paleta, controles) continuam.
    final options = Map<String, dynamic>.from(state.options);
    state = _freshState();
    state.options.addAll(options);
    state.testMode = testModeOptionEnabled(state.options);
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
    slotsOpen = false;
    testModeOpen = false;
    textEntryActive = false;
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
    String gameVersion = 'red',
  }) {
    final options = Map<String, dynamic>.from(state.options);
    final name = playerName.trim();
    final rival = rivalName.trim();
    state = _freshState()
      ..playerName = name.isEmpty ? 'JOGADOR' : name
      ..rivalName = rival.isEmpty ? 'DAVI' : rival
      ..gender = gender == 'girl' ? 'girl' : 'boy'
      ..gameVersion = gameVersion == 'blue' ? 'blue' : 'red';
    state.options.addAll(options);
    state.testMode = testModeOptionEnabled(state.options);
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
    slotsOpen = false;
    testModeOpen = false;
    textEntryActive = false;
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
    slotsOpen = false;
    testModeOpen = false;
    textEntryActive = false;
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
    FieldMoves.markTownVisited(state, mapId);
    if (mapId == 'safari_zone_gate') {
      if (safariActive) {
        _safariLeaveEarly();
      } else if (state.flags.contains('event_safari_game_over')) {
        state.flags.remove('event_safari_game_over');
        showDialog(['Conseguiu uma boa colheita?\nVolte sempre!']);
      }
    }
    _syncSafariHud();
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
    String? tradeGive,
    String? tradeReceive,
    void Function(int)? onChoice,
    VoidCallback? onDone,
  }) {
    dialog = DialogRequest(pages,
        choices: choices,
        iconAsset: iconAsset,
        tradeGive: tradeGive,
        tradeReceive: tradeReceive,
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
        trainerClass: trainer.trainerClass,
        trainerPortrait: trainer.portrait,
        trainerPalette: trainer.palette,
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
      kind: encounterKindForTrainer(
        trainerId,
        trainer.sprite,
        trainerClass: trainer.trainerClass,
      ),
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
    final c = _newCreature(species, level);
    state.addCreature(c);
  }

  @override
  void giveMoney(int amount) {
    state.addMoney(amount);
    if (amount > 0) AudioService.instance.sfx('sfx_coin');
  }

  @override
  int get moneyCount => state.money;

  @override
  void takeMoney(int amount) => state.addMoney(-amount);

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
    AudioService.instance.sfx('sfx_pc_on');
    pcOpen = true;
    screens.push(AppScreen.pc);
    game?.overlays.add('pc');
    notifyListeners();
  }

  void closePc() {
    AudioService.instance.sfx('sfx_pc_off');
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

  void openSlots() {
    if (slotsOpen) return;
    slotsOpen = true;
    screens.push(AppScreen.slots);
    game?.overlays.add('slots');
    notifyListeners();
  }

  void closeSlots() {
    if (!slotsOpen) return;
    slotsOpen = false;
    game?.overlays.remove('slots');
    if (screens.top == AppScreen.slots) screens.pop();
    notifyListeners();
  }

  void refresh() => notifyListeners();

  @override
  Future<void> fade(bool out) async {
    final g = game;
    if (g == null) return;
    await g.scriptFade(out);
  }

  // ------------------------------------------------------------ Safari
  bool get safariActive => state.flags.contains('event_in_safari_zone');

  bool get safariHudVisible =>
      safariActive &&
      state.mapId.startsWith('safari_zone_') &&
      state.mapId != 'safari_zone_gate' &&
      !modal;

  void _syncSafariHud() {
    final g = game;
    if (g == null) return;
    final show = safariActive &&
        state.mapId.startsWith('safari_zone_') &&
        state.mapId != 'safari_zone_gate';
    if (show) {
      g.overlays.add('safari_hud');
    } else {
      g.overlays.remove('safari_hud');
    }
  }

  /// Worker do portão também é acionado ao tentar entrar sem pagar.
  void promptSafariGate() => _safariJoinPrompt();

  void _safariJoinPrompt() {
    if (safariActive) {
      showDialog(['Boa sorte na caçada!']);
      return;
    }
    showDialog(
      [
        'Bem-vindo à\nZONA DO SAFARI!',
        'Por apenas ¥500, você\npode capturar todos os\nGPMON que quiser no\nparque!',
        'Quer participar da\ncaçada?',
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog(['OK! Volte sempre!']);
          return;
        }
        if (state.money < 500) {
          showDialog(['Ah! Dinheiro\ninsuficiente!']);
          return;
        }
        state.spendMoney(500);
        state.safariBalls = 30;
        state.safariSteps = 502;
        state.flags
          ..add('event_in_safari_zone')
          ..remove('event_safari_game_over');
        _syncSafariHud();
        showDialog(
          [
            'Serão ¥500, por favor!',
            'Só usamos uma ESFERA\nespecial aqui.',
            'Você recebeu 30\nESFERAS DE SAFARI!',
            'Avisaremos pelo\nalto-falante quando o\ntempo ou as ESFERAS\nacabarem!',
          ],
          onDone: () {
            game?.warpToNamed('safari_zone_center', 14, 25, 'down');
          },
        );
      },
    );
  }

  void _interactSafariWorker2() {
    showDialog(
      ['Olá! É a primeira\nvez que vem aqui?'],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog(['Desculpe, você já\né de casa!']);
          return;
        }
        showDialog([
          'A ZONA DO SAFARI tem\n4 áreas.',
          'Cada área tem tipos\ndiferentes de GPMON.\nUse ESFERAS DE SAFARI\npara capturá-los!',
          'Quando o tempo ou as\nESFERAS DE SAFARI\nacabarem, o jogo\ntermina para você!',
          'Antes de ir, abra uma\nCAIXA de GPMON vazia\npara ter espaço!',
        ]);
      },
    );
  }

  /// Soma 1 EXP à criatura na Creche Pokémon a cada passo no overworld.
  void tickDaycareStep() => DaycareLogic(state).tickStep();

  /// Consome um passo do Jogo do Safari; dispara o game over ao zerar.
  bool tickSafariStep() {
    if (!safariActive) return false;
    if (state.safariSteps > 0) state.safariSteps--;
    notifyListeners();
    if (state.safariSteps <= 0) {
      _safariGameOver();
      return true;
    }
    return false;
  }

  void _safariLeaveEarly() {
    if (!safariActive) return;
    showDialog(
      ['Está indo embora\nmais cedo?'],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog(['Boa sorte na caçada!']);
          game?.warpToNamed('safari_zone_center', 14, 25, 'down');
          return;
        }
        state.flags
          ..remove('event_in_safari_zone')
          ..remove('event_safari_game_over');
        state.safariBalls = 0;
        state.safariSteps = 0;
        _syncSafariHud();
        showDialog(['Devolva as ESFERAS\nDE SAFARI que sobraram.']);
      },
    );
  }

  void _safariGameOver() {
    if (!safariActive) return;
    final timeUp = state.safariBalls > 0;
    state.flags
      ..remove('event_in_safari_zone')
      ..add('event_safari_game_over');
    state.safariBalls = 0;
    state.safariSteps = 0;
    _syncSafariHud();
    AudioService.instance.sfx('sfx_safari_pa');
    showDialog(
      [
        if (timeUp) 'PA: Ding-dong!\n\nO tempo acabou!',
        'PA: Seu JOGO DE\nSAFARI acabou!',
      ],
      onDone: () {
        game?.warpToNamed('safari_zone_gate', 4, 1, 'down');
      },
    );
  }

  // ------------------------------------------------------------ NPCs
  /// Script explícito do NPC ou o vinculado ao `textId` (scripts Gen 1).
  String? _npcScript(NpcDef npc) {
    final explicit = npc.script;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return Scripts.scriptForTextId(npc.properties['textId']?.toString());
  }

  static const _vendingTextIds = {
    'TEXT_CELADONMARTROOF_VENDING_MACHINE1',
    'TEXT_CELADONMARTROOF_VENDING_MACHINE2',
    'TEXT_CELADONMARTROOF_VENDING_MACHINE3',
  };
  static const _vendingDrinks = [
    ('fresh_water', 'FRESH WATER', 200),
    ('soda_pop', 'SODA POP', 300),
    ('lemonade', 'LEMONADE', 350),
  ];
  static const _girlDrinkOrder = ['fresh_water', 'soda_pop', 'lemonade'];

  bool isVendingMachineTextId(String? textId) =>
      _vendingTextIds.contains(textId);

  /// Máquina de bebidas do Terraço do Centro Comercial de Celadon
  /// (`vending_machine.asm`): vende as três bebidas do Red.
  void openVendingMachine() {
    showDialog(
      [
        'É uma máquina de\nbebidas!',
        'Aqui está o menu!',
        'Dinheiro: ¥${state.money}',
      ],
      choices: [
        for (final d in _vendingDrinks) '${d.$2}  ¥${d.$3}',
        'CANCELAR',
      ],
      onChoice: (i) {
        if (i < 0 || i >= _vendingDrinks.length) {
          showDialog(['Não está com sede!']);
          return;
        }
        final d = _vendingDrinks[i];
        if (!state.spendMoney(d.$3)) {
          showDialog(['Ops! Você não tem\ndinheiro suficiente!']);
          return;
        }
        giveItem(d.$1, 1);
        AudioService.instance.sfx('sfx_item');
        showDialog(['${d.$2} saiu!']);
      },
    );
  }

  String _drinkLabel(String id) {
    for (final d in _vendingDrinks) {
      if (d.$1 == id) return d.$2;
    }
    return id;
  }

  String? _girlTmForDrink(String drink) => switch (drink) {
        'fresh_water' => 'tm13',
        'soda_pop' => 'tm48',
        'lemonade' => 'tm49',
        _ => null,
      };

  void _interactCeladonMartGirl() {
    final drinks = [
      for (final id in _girlDrinkOrder)
        if (state.itemCount(id) > 0) id,
    ];
    if (drinks.isEmpty) {
      showDialog([
        'Estou com sede!\nQuero algo para beber!',
      ]);
      return;
    }
    showDialog(
      [
        'Estou com sede!\nQuero algo para beber!',
        'Dar uma bebida a ela?',
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) return;
        showDialog(
          ['Qual bebida você quer dar?'],
          choices: [for (final id in drinks) _drinkLabel(id)],
          onChoice: (j) {
            if (j < 0 || j >= drinks.length) return;
            final drink = drinks[j];
            final tm = _girlTmForDrink(drink)!;
            final flagName = switch (tm) {
              'tm13' => 'event_got_tm13',
              'tm48' => 'event_got_tm48',
              _ => 'event_got_tm49',
            };
            if (state.flags.contains(flagName)) {
              showDialog(['Não, obrigada!\nNem estou com sede\nagora!']);
              return;
            }
            state.useItem(drink);
            giveItem(tm, 1);
            state.flags.add(flagName);
            AudioService.instance.sfx('sfx_item');
            showDialog([
              'Ah, que delícia!\nMuito obrigada!',
              'Você recebeu a\n${Data.items[tm]?.name ?? tm.toUpperCase()}!',
            ]);
          },
        );
      },
    );
  }

  static const saffronGuardFlag =
      'status:wstatusflags1:bit_gave_saffron_guards_drink';
  static const _saffronDrinkIds = ['fresh_water', 'soda_pop', 'lemonade'];
  static const _saffronGuardTextIds = {
    'TEXT_ROUTE5GATE_GUARD',
    'TEXT_ROUTE6GATE_GUARD',
    'TEXT_ROUTE7GATE_GUARD',
    'TEXT_ROUTE8GATE_GUARD',
  };

  bool get saffronGuardDrinkGiven => state.flags.contains(saffronGuardFlag);

  /// Consome a primeira bebida da lista do Red (Fresh Water > Soda Pop >
  /// Lemonade), marca a flag global dos guardas e mostra a fala de agradecimento.
  bool tryGiveSaffronGuardDrink() {
    for (final id in _saffronDrinkIds) {
      if (state.itemCount(id) <= 0) continue;
      state.useItem(id);
      state.flags.add(saffronGuardFlag);
      AudioService.instance.playJingle('jingle_key');
      showDialog([
        'Uau, que sede!',
        'Posso ficar com esta\nbebida? Muito obrigado!',
        'Glub, glub...\nSe quiser ir para\nSAFFRON CITY, pode\npassar! Vou dividir\ncom os outros guardas.',
      ]);
      return true;
    }
    return false;
  }

  void _interactSaffronGuard() {
    if (saffronGuardDrinkGiven) {
      showDialog(['Oi! Obrigado pelas\nbebidas geladas!']);
      return;
    }
    if (tryGiveSaffronGuardDrink()) return;
    showDialog([
      'Estou de guarda aqui\nhoje. Nossa, como\nestou com sede!',
      'Ah, espere aí!\nEssa passagem está\nbloqueada.',
    ]);
  }

  static const _oaksAideTextIds = {
    'TEXT_ROUTE2GATE_OAKS_AIDE',
    'TEXT_ROUTE11GATE2F_OAKS_AIDE',
    'TEXT_ROUTE15GATE2F_OAKS_AIDE',
  };

  ({int require, String item, String flag, List<String> explanation})?
      _oaksAideFor(String? textId) => switch (textId) {
            'TEXT_ROUTE2GATE_OAKS_AIDE' => (
                require: 10,
                item: 'hm05',
                flag: 'event_got_hm05',
                explanation: [
                  'A MO CLARÃO ilumina\naté mesmo a mais\nescura das cavernas.',
                ],
              ),
            'TEXT_ROUTE11GATE2F_OAKS_AIDE' => (
                require: 30,
                item: 'itemfinder',
                flag: 'event_got_itemfinder',
                explanation: [
                  'Existem itens no chão\nque não podem ser vistos.',
                  'O LOCALIZADOR detecta\num item perto de você.',
                  'Ele não é muito\npreciso, então você\nainda vai ter que\nprocurar um pouco!',
                ],
              ),
            'TEXT_ROUTE15GATE2F_OAKS_AIDE' => (
                require: 50,
                item: 'exp_all',
                flag: 'event_got_exp_all',
                explanation: [
                  'Com o PARTILHA EXP., os\npontos de EXP. serão\ndivididos entre todos\nos POKéMON com você,\nmesmo se não batalharem.',
                  'Entretanto, ele reduz\na quantia de EXP. que\ncada POKéMON receberá.',
                  'Se você não precisar\ndisso, guarde-o no PC.',
                ],
              ),
            _ => null,
          };

  /// Ajudantes do Prof. Carvalho (`OaksAideScript`): oferecem HM05 (10),
  /// LOCALIZADOR (30) e PARTILHA EXP. (50) conforme as espécies registradas
  /// como capturadas na Pokédex.
  void _interactOaksAide(String textId) {
    final spec = _oaksAideFor(textId)!;
    final itemName = Data.items[spec.item]?.name ?? spec.item.toUpperCase();
    if (state.flags.contains(spec.flag)) {
      showDialog(spec.explanation);
      return;
    }
    showDialog(
      [
        'Oi! Lembra de mim?\nSou AJUDANTE do\nPROF. CARVALHO!',
        'Se você capturar\n${spec.require} espécies\nde POKéMON, eu te\ndou um $itemName!',
        'Então! Você já\ncapturou pelo menos\n${spec.require} espécies\nde POKéMON?',
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog([
            'Ah, entendi.',
            'Quando tiver ${spec.require}\nespécies, volte\npara pegar o $itemName.',
          ]);
          return;
        }
        final owned = state.dexOwned.length;
        if (owned < spec.require) {
          showDialog([
            'Vamos ver...',
            'Opa! Você só tem\n$owned espécies de\nPOKéMON!',
            'Precisa de ${spec.require}\nespécies para ganhar\no $itemName.',
          ]);
          return;
        }
        giveItem(spec.item, 1);
        state.flags.add(spec.flag);
        showDialog([
          'Ótimo! Você tem\n$owned espécies de\nPOKéMON!',
          'Parabéns!',
          'Aqui está o seu\n$itemName!',
          '<PLAYER> recebeu o\n$itemName!',
        ]);
      },
    );
  }

  // ------------------------------------------------------------ creche
  /// Creche Pokémon da Rota 5 (`Daycare.asm`): aceita um POKéMON (sem HM),
  /// soma 1 EXP por passo e devolve por (níveis ganhos + 1) × ¥100.
  void _interactDaycare() {
    final logic = DaycareLogic(state);
    if (logic.inUse) {
      _withdrawDaycare(logic);
      return;
    }
    showDialog(
      [
        Data.string(
          'daycare_intro',
          'Eu cuido de uma\nCRECHE Pokémon!\nGostaria que eu\ncuidasse de um de\nseus POKéMON?',
        ),
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog([
            Data.string('daycare_come_again', 'Tudo bem então,\nvolte sempre.'),
          ]);
          return;
        }
        if (state.team.length <= 1) {
          showDialog([
            Data.string(
              'daycare_only_one',
              'Você só tem um\nPOKéMON com você.',
            ),
          ]);
          return;
        }
        final labels = [
          for (final c in state.team) c.name,
          Data.string('daycare_cancel', 'CANCELAR'),
        ];
        showDialog(
          [
            Data.string(
              'daycare_which_mon',
              'Qual POKéMON\ndeveria cuidar?',
            ),
          ],
          choices: labels,
          onChoice: (j) {
            if (j < 0 || j >= state.team.length) {
              showDialog([
                Data.string(
                    'daycare_come_again', 'Tudo bem então,\nvolte sempre.'),
              ]);
              return;
            }
            if (!logic.deposit(j)) {
              showDialog([
                Data.string(
                  'daycare_cant_hm',
                  'Não posso aceitar um\nPOKéMON que conhece\num golpe HM.',
                ),
              ]);
              return;
            }
            final mon = state.daycareMon!;
            AudioService.instance.cry(mon.speciesId);
            showDialog([
              Data.format(
                'daycare_will_look_after',
                {'name': mon.name},
                'Certo, vou cuidar\nde {name}\npor um tempo.',
              ),
              Data.string(
                'daycare_come_see_me',
                'Venha me ver\ndaqui a pouco.',
              ),
            ]);
          },
        );
      },
    );
  }

  void _withdrawDaycare(DaycareLogic logic) {
    final q = logic.quote()!;
    final name = q.mon.name;
    final pages = <String>[
      if (q.grown == 0)
        Data.format(
          'daycare_needs_more_time',
          {'name': name},
          'Já voltou? Seu {name}\nprecisa de mais tempo\ncomigo.',
        )
      else
        Data.format(
          'daycare_grown',
          {'name': name, 'grown': '${q.grown}'},
          'Seu {name}\ncresceu muito!\n\nEm nível, cresceu\n{grown}!\n\nNão sou ótimo?',
        ),
    ];
    if (state.team.length >= 6) {
      pages.add(Data.string(
        'daycare_no_room',
        'Você não tem espaço\npara este POKéMON!',
      ));
      showDialog(pages);
      return;
    }
    pages.add(Data.format(
      'daycare_owe',
      {'cost': '${q.cost}'},
      'Você me deve ¥{cost}\npela devolução\ndeste POKéMON.',
    ));
    showDialog(
      pages,
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog([
            Data.string('daycare_come_again', 'Tudo bem então,\nvolte sempre.'),
          ]);
          return;
        }
        if (state.money < q.cost) {
          showDialog([
            Data.string(
              'daycare_no_money',
              'Ah, você não tem\ndinheiro suficiente!',
            ),
          ]);
          return;
        }
        state.spendMoney(q.cost);
        logic.withdraw();
        AudioService.instance.sfx('sfx_buy');
        AudioService.instance.cry(q.mon.speciesId);
        showDialog([
          Data.format(
            'daycare_heres_mon',
            {'name': name},
            'Obrigado! Aqui está\nseu {name}!',
          ),
          Data.format(
            'daycare_got_back',
            {'name': name},
            'Você recebeu\n{name} de volta!',
          ),
        ]);
      },
    );
  }

  /// Guardas dos portões da Ciclovia e da Rota 22.
  void _interactRouteGateGuard(String textId) {
    switch (textId) {
      case 'TEXT_ROUTE16GATE1F_GUARD':
        if (FieldMoves.hasBicycle(state)) {
          showDialog([
            'A CICLOVIA é uma\ndescida à beira-mar.\nÉ um ótimo passeio.',
          ]);
        } else {
          AudioService.instance.sfx('sfx_menu_error');
          showDialog([
            'Não são permitidos\npedestres na\nCICLOVIA!',
          ]);
        }
      case 'TEXT_ROUTE18GATE1F_GUARD':
        if (FieldMoves.hasBicycle(state)) {
          showDialog([
            'A CICLOVIA é toda\nsubida daqui.',
          ]);
        } else {
          AudioService.instance.sfx('sfx_menu_error');
          showDialog([
            'Você precisa de uma\nBICICLETA para a\nCICLOVIA!',
          ]);
        }
      case 'TEXT_ROUTE22GATE_GUARD':
        route22GateCheck();
    }
  }

  /// Portão da Rota 22: exige a Insígnia Rocha (Boulder Badge).
  bool route22GateCheck() {
    if (state.hasBadge(0)) {
      showDialog([
        'Ah! Essa é a\nINSÍGNIA ROCHA!',
        'Pode passar!',
      ]);
      return true;
    }
    AudioService.instance.sfx('sfx_menu_error');
    showDialog([
      'Só treinadores\nrealmente hábeis\npodem passar.',
      'Você ainda não tem\na INSÍGNIA ROCHA!',
      'As regras são regras.\nNão posso deixar\nvocê passar.',
    ]);
    return false;
  }

  /// Guardas e nadadores da Rota 23: cada faixa exige uma insígnia em ordem.
  bool route23CheckBadge(int badge) {
    final name = badgeNames[badge].toUpperCase();
    if (!state.hasBadge(badge)) {
      AudioService.instance.sfx('sfx_menu_error');
      showDialog([
        'Você só pode passar\naqui se tiver a\nINSÍGNIA $name!',
        'Você ainda não tem\na INSÍGNIA $name!',
        'Precisa dela para\nchegar à LIGA\nPOKéMON!',
      ]);
      return false;
    }
    state.flags.add(route23PassedBadgeFlags[badge]!);
    showDialog([
      'Você só pode passar\naqui se tiver a\nINSÍGNIA $name!',
      'Ah! Essa é a\nINSÍGNIA $name!',
      'Certo! Por favor,\npode passar!',
    ]);
    return true;
  }

  void _interactRoute23Guard(String textId) {
    route23CheckBadge(_route23GuardBadges[textId]!);
  }

  void interactNpc(NpcDef npc) {
    if (state.mapId == 'safari_zone_gate' &&
        npc.properties['originalSprite'] == 'SPRITE_SAFARI_ZONE_WORKER') {
      if (npc.properties['textId'] ==
          'TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER2') {
        _interactSafariWorker2();
      } else {
        _safariJoinPrompt();
      }
      return;
    }
    final textId = npc.properties['textId']?.toString();
    if (_saffronGuardTextIds.contains(textId)) {
      _interactSaffronGuard();
      return;
    }
    if (textId == 'TEXT_CELADONMARTROOF_LITTLE_GIRL') {
      _interactCeladonMartGirl();
      return;
    }
    if (_oaksAideTextIds.contains(textId)) {
      _interactOaksAide(textId!);
      return;
    }
    if (_routeGateGuardTextIds.contains(textId)) {
      _interactRouteGateGuard(textId!);
      return;
    }
    if (_route23GuardBadges.containsKey(textId)) {
      _interactRoute23Guard(textId!);
      return;
    }
    if (textId == 'TEXT_DAYCARE_GENTLEMAN') {
      _interactDaycare();
      return;
    }
    final trade = Data.tradeForTextId(textId);
    if (trade != null) {
      _interactTrade(trade);
      return;
    }
    final script = _npcScript(npc);
    if (script != null && script.isNotEmpty && Scripts.isLoaded) {
      runScript(script);
      return;
    }
    if (npc.properties['originalSprite'] == 'SPRITE_GHOST') {
      _interactGhostMarowak(npc);
      return;
    }
    if (npc.properties['staticSpecies'] is String) {
      startStatic(npc);
      return;
    }
    if (npc.properties['originalSprite'] == 'SPRITE_SNORLAX') {
      _interactSnorlax(npc);
      return;
    }
    // No Red o Oak entrega o inicial no laboratório; o NPC carrega o sprite
    // original, mas o gerador genérico de mapas o marcou como `talk`.
    final isOak = npc.properties['originalSprite'] == 'SPRITE_OAK' &&
        state.mapId == 'oaks_lab';
    switch (isOak ? NpcRole.prof : npc.role) {
      case NpcRole.nurse:
        showDialog(
          [
            Data.string('nurse_welcome', 'Bem-vindo ao Centro de Cura!'),
            Data.string('nurse_heal_q', 'Deseja curar suas criaturas?'),
          ],
          choices: [
            Data.string('yes', 'SIM'),
            Data.string('no', 'NÃO'),
          ],
          onChoice: (i) {
            if (i == 0) {
              state.healAll();
              AudioService.instance.sfx('sfx_heal');
              showDialog([
                Data.string(
                    'nurse_healing', 'OK, vamos precisar delas um instante.'),
                Data.string(
                    'nurse_done', 'Suas criaturas estão em ótima forma!'),
                Data.string('nurse_bye', 'Esperamos ver você de novo!'),
              ]);
            } else {
              showDialog([Data.string('nurse_decline', 'Até logo!')]);
            }
          },
        );
      case NpcRole.prof:
        if (state.flags.contains('starter') &&
            state.itemCount('oaks_parcel') > 0) {
          state.useItem('oaks_parcel');
          state.flags.add('event_got_pokedex');
          giveItem('pokedex', 1);
          showDialog([
            'CARVALHO: Ah, o PACOTE! Muito obrigado!',
            'Você foi até a CIDADE VERMILION? Ótimo!',
            'Preciso te pedir um favor. Aqui está a POKéDEX!',
            'Registre todos os POKéMON deste mundo!',
          ]);
        } else if (state.flags.contains('starter')) {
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
              final c = _newCreature(id, 5);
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

  // ------------------------------------------------------------ trocas
  String _tradeText(String key, TradeDef trade) {
    final give = Data.species[trade.giveSpecies]?.name ??
        trade.giveSpecies.toUpperCase();
    final receive = Data.species[trade.receiveSpecies]?.name ??
        trade.receiveSpecies.toUpperCase();
    return Data.format(key, {'give': give, 'receive': receive});
  }

  /// Troca dentro do jogo (`DoInGameTradeDialogue`): oferece a troca, confere
  /// a espécie na equipe, preserva o nível, aplica o apelido do NPC e grava
  /// a flag `event_traded_<id>` para não repetir.
  void _interactTrade(TradeDef trade) {
    final flag = 'event_traded_${trade.id}';
    if (state.flags.contains(flag)) {
      showDialog([_tradeText('trade_${trade.dialogSet}_after', trade)]);
      return;
    }
    showDialog(
      [_tradeText('trade_${trade.dialogSet}_want', trade)],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog([_tradeText('trade_${trade.dialogSet}_no', trade)]);
          return;
        }
        final index =
            state.team.indexWhere((c) => c.speciesId == trade.giveSpecies);
        if (index < 0) {
          showDialog([_tradeText('trade_${trade.dialogSet}_wrong', trade)]);
          return;
        }
        final given = state.team.removeAt(index);
        final received = _newCreature(trade.receiveSpecies, given.level)
          ..nickname = trade.nickname;
        state.addCreature(received);
        state.flags.add(flag);
        AudioService.instance.sfx('sfx_trade');
        showDialog(
          [
            _tradeText('trade_connect', trade),
            _tradeText('trade_done', trade),
            _tradeText('trade_${trade.dialogSet}_thanks', trade),
          ],
          tradeGive: trade.giveSpecies,
          tradeReceive: trade.receiveSpecies,
        );
      },
    );
  }

  // ------------------------------------------------------------ prêmios
  String _prizeName(PrizeDef prize) => prize.kind == 'tm'
      ? (Data.items[prize.item]?.name ?? prize.item ?? 'PRÊMIO')
      : (Data.species[prize.species]?.name ??
          prize.species?.toUpperCase() ??
          'POKéMON');

  /// Banca de prêmios do Cassino: exige COIN CASE, troca moedas por Pokémon
  /// (nível do Red) ou TMs, como em `prize_menu.asm`.
  void openPrizeVendor(PrizeVendorDef vendor) {
    if (state.itemCount('coin_case') <= 0) {
      showDialog(['É preciso uma COIN CASE!']);
      return;
    }
    final labels = [
      for (final prize in vendor.prizes) '${_prizeName(prize)}  ${prize.price}',
      'NÃO, OBRIGADO',
    ];
    showDialog(
      [
        'Trocamos suas moedas\npor prêmios.',
        'Moedas: ${state.coins}',
        'Qual prêmio você quer?',
      ],
      choices: labels,
      onChoice: (i) {
        if (i < 0 || i >= vendor.prizes.length) return;
        final prize = vendor.prizes[i];
        showDialog(
          ['Então você quer\n${_prizeName(prize)}?'],
          choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
          onChoice: (j) {
            if (j != 0) {
              showDialog(['Ah, tudo bem.']);
              return;
            }
            if (state.coins < prize.price) {
              showDialog(['Desculpe, você precisa\nde mais moedas.']);
              return;
            }
            if (prize.kind == 'tm') {
              state.spendCoins(prize.price);
              giveItem(prize.item!, 1);
              AudioService.instance.sfx('sfx_item');
              showDialog(['Você recebeu\n${_prizeName(prize)}!']);
              return;
            }
            final full = state.team.length >= 6 &&
                state.boxes.every((b) => b.length >= GameState.boxSize);
            if (full) {
              showDialog(['Oops! Você não tem\nespaço suficiente.']);
              return;
            }
            state.spendCoins(prize.price);
            final creature = _newCreature(prize.species!, prize.level);
            state.addCreature(creature);
            AudioService.instance.sfx('sfx_item');
            showDialog(['Você recebeu\n${_prizeName(prize)}!']);
          },
        );
      },
    );
  }

  // ------------------------------------------------------------ batalha
  void startWild(
    MapDef m, {
    String? tableId,
    EncounterMethod method = EncounterMethod.grass,
  }) {
    if (encounterPending) return;
    final encounters = Data.encountersFor(state.gameVersion);
    final forced = tableId == null ? null : encounters[tableId];
    final methodId = encounterTableIdFor(m, method);
    final table = forced ?? encounters[methodId ?? m.encounterId ?? m.id];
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
    _launchWildBattle(m, species, level, rareWild: rareWild);
  }

  void _launchWildBattle(
    MapDef m,
    String species,
    int level, {
    required bool rareWild,
  }) {
    state.registerSeen(species);
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _scriptBattle = false;
    final enemy = _newCreature(species, level);
    final sp = Data.species[species];
    final legendary = sp?.rarity == Rarity.legendary;
    final rare = rareWild || (sp?.isRare ?? false);
    final battle = Battle(
      playerTeam: state.team,
      enemyTeam: [enemy],
      state: state,
      rareWild: rare,
      battleBg: m.battleBg,
      battleWeather: _battleWeatherKey(),
      battleDayPhase: _battleDayPhaseKey(),
      ruleset: gen1Ruleset,
      rng: _rng,
      isSafari: safariActive && m.id.startsWith('safari_zone_'),
    );
    final g = game;
    if (g == null) {
      _beginBattle(battle);
      return;
    }
    encounterPending = true;
    g.startEncounter(
      species,
      () {
        encounterPending = false;
        _beginBattle(battle);
      },
      kind: encounterKindForWild(
        m.battleBg,
        rare: rare || legendary,
      ),
    );
  }

  /// Pesca fiel ao Red: melhor vara da mochila, mensagens originais e a
  /// tabela Old/Good/Super Rod (`assets/data/gen1/fishing.json`).
  void startFishing(MapDef m) {
    if (encounterPending || battle != null) return;
    final rodId = FieldMoves.bestRod(state);
    if (rodId == null) return;
    final rod = Data.fishing[rodId] ?? Data.fishing['old_rod'];
    if (rod == null) return;
    final outcome = Fishing.roll(rod, mapId: m.id, rng: _rng);
    final itemName = Data.items[rod.id]?.name ?? rodId;
    final pages = <String>[
      Data.format(
        'fishing_used',
        {'player': state.playerName, 'item': itemName},
        '{player} usou {item}!',
      ),
    ];
    AudioService.instance.sfx('sfx_heal_ailment');
    game?.startFishingAnim();
    switch (outcome.kind) {
      case FishingOutcomeKind.bite:
        pages.add(Data.string('fishing_bite', 'Oh!\nÉ uma fisgada!'));
        game?.showPlayerEmote('shock');
        showDialog(pages, onDone: () {
          game?.stopFishingAnim();
          final species = outcome.species;
          final level = outcome.level;
          if (species == null || level == null) return;
          _launchWildBattle(m, species, level, rareWild: false);
        });
      case FishingOutcomeKind.noNibble:
        pages.add(Data.string('fishing_no_nibble', 'Nem uma mordida!'));
        showDialog(pages, onDone: () => game?.stopFishingAnim());
      case FishingOutcomeKind.nothingHere:
        pages.add(
          Data.string('fishing_nothing', 'Parece que não há\nnada aqui.'),
        );
        showDialog(pages, onDone: () => game?.stopFishingAnim());
    }
  }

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

  /// Snorlax adormecido: sem a Poké Flauta bloqueia a passagem; com ela,
  /// toca a flauta, acorda e inicia a batalha estática de nível 30.
  void _interactSnorlax(NpcDef npc) {
    final flag = 'static:${npc.id}';
    if (state.flags.contains(flag)) {
      showDialog(['O caminho está livre!']);
      return;
    }
    if (state.itemCount('poke_flute') <= 0) {
      showDialog(
        npc.lines.isEmpty
            ? ['Esse POKéMON dorminhoco está bloqueando a passagem!']
            : npc.lines,
      );
      return;
    }
    AudioService.instance.sfx('sfx_pokeflute');
    showDialog(
      ['Você tocou a POKé FLAUTA!', 'SNORLAX acordou!'],
      onDone: () {
        final m = Maps.isLoaded ? Maps.all[state.mapId] : null;
        state.registerSeen('snorlax');
        _battleNpc = npc;
        _battleTrainerId = null;
        _battleStaticFlag = flag;
        _scriptBattle = false;
        final sp = Data.species['snorlax'];
        final rare = sp?.isRare ?? false;
        final battle = Battle(
          playerTeam: state.team,
          enemyTeam: [_newCreature('snorlax', 30)],
          state: state,
          rareWild: rare,
          battleBg: m?.battleBg ?? _battleBgKey(),
          battleWeather: _battleWeatherKey(),
          battleDayPhase: _battleDayPhaseKey(),
          ruleset: gen1Ruleset,
          rng: _rng,
        );
        _startStaticEncounter('snorlax', battle, rare: rare);
      },
    );
  }

  void _startStaticEncounter(String species, Battle battle,
      {required bool rare}) {
    final g = game;
    if (g == null || !rare) {
      _beginBattle(battle);
      return;
    }
    if (encounterPending) {
      _beginBattle(battle);
      return;
    }
    encounterPending = true;
    g.startEncounter(
      species,
      () {
        encounterPending = false;
        _beginBattle(battle);
      },
      kind: encounterKindForWild(_battleBgKey(), rare: true),
    );
  }

  void _interactGhostMarowak(NpcDef npc) {
    final flag = 'static:${npc.id}';
    if (state.flags.contains(flag)) {
      showDialog(['O espírito da MAROWAK\njá partiu em paz.']);
      return;
    }
    if (state.itemCount('silph_scope') <= 0) {
      showDialog([
        'O FANTASMA está\nbloqueando o caminho!',
        'É preciso o SILFOSCÓPIO\npara identificá-lo!',
      ]);
      return;
    }
    showDialog(
      ['O SILFOSCÓPIO revelou\no FANTASMA!', 'É MAROWAK!'],
      onDone: () => startStatic(npc),
    );
  }

  /// `true` depois de vencer o Campeão e entrar no Hall da Fama.
  bool get _postgameReached =>
      state.hallOfFame.isNotEmpty ||
      state.flags.contains('champion') ||
      state.flags.contains('ending');

  /// Encontro estático (ex.: lendários e Voltorb disfarçados do Red).
  void startStatic(NpcDef npc) {
    final species = npc.properties['staticSpecies']?.toString();
    if (species == null || species.isEmpty) return;
    final staticFlag = 'static:${npc.id}';
    final rawEventFlag = npc.properties['eventFlag']?.toString();
    final flag = rawEventFlag != null && rawEventFlag.isNotEmpty
        ? rawEventFlag
        : staticFlag;
    if (npc.properties['postgameOnly'] == true && !_postgameReached) {
      showDialog([
        'Uma presença misteriosa\n'
            'só se revela depois do\n'
            'Hall da Fama.'
      ]);
      return;
    }
    if (state.flags.contains(flag) || state.flags.contains(staticFlag)) {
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
    final leap = Data.species[species]?.isRare ?? false;
    final b = Battle(
      playerTeam: state.team,
      enemyTeam: [_newCreature(species, level)],
      state: state,
      rareWild: leap,
      battleBg: m?.battleBg ?? _battleBgKey(),
      battleWeather: _battleWeatherKey(),
      battleDayPhase: _battleDayPhaseKey(),
      ruleset: gen1Ruleset,
      rng: _rng,
    );
    if (npc.lines.isEmpty) {
      _startStaticEncounter(species, b, rare: leap);
    } else {
      showDialog(
        npc.lines,
        onDone: () => _startStaticEncounter(species, b, rare: leap),
      );
    }
  }

  String _battleBgKey() {
    if (!Maps.isLoaded) return 'grass';
    return Maps.all[state.mapId]?.battleBg ?? 'grass';
  }

  String _battleWeatherKey() {
    if (!dynamicWeatherEnabled || !Maps.isLoaded) return 'none';
    final m = Maps.all[state.mapId];
    if (m == null) return 'none';
    return weatherForMap(
      m.id,
      battleBg: m.battleBg,
      properties: m.properties,
    ).name;
  }

  String _battleDayPhaseKey() => dayNightEnabled
      ? dayPhaseForSeconds(state.playTimeSeconds).name
      : DayPhase.day.name;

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

  void _markStaticCleared(NpcDef? npc, String flag) {
    state.flags.add(flag);
    if (npc == null) return;
    state.flags.add('static:${npc.id}');
    final eventFlag = npc.properties['eventFlag']?.toString();
    if (eventFlag != null && eventFlag.isNotEmpty) state.flags.add(eventFlag);
    game?.hideNpc(npc.id);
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
        if (staticFlag != null) _markStaticCleared(npc, staticFlag);
        if (c != null) {
          final box = state.addCreature(c);
          final pages = [
            box < 0
                ? '${c.name} entrou para a sua equipe!'
                : '${c.name} foi enviado para a caixa ${box + 1}!'
          ];
          if (b.isSafari && state.safariBalls <= 0) {
            showDialog(pages, onDone: _safariGameOver);
          } else {
            showDialog(pages);
          }
        }
        AudioService.instance.playMap(state.mapId);
      case BattleResult.win:
        for (final c in state.team) {
          state.registerCaught(c.speciesId);
        }
        var earnedBadge = false;
        if (trainerId != null && trainer != null) {
          state.flags.add('beat:$trainerId');
          final gymReward = gymRewardFor(trainer.mapId, trainer.trainerClass);
          var badgePrize = 0;
          final badgeIndex = trainer.badge;
          if (badgeIndex != null &&
              badgeIndex >= 0 &&
              badgeIndex < 8 &&
              !state.hasBadge(badgeIndex)) {
            state.setBadge(badgeIndex);
            badgePrize = 500;
            earnedBadge = true;
            if (gymReward != null) state.addItem(gymReward.tm, 1);
          }
          final tmMessage = earnedBadge && gymReward != null
              ? Data.format(
                  'gym_tm_received',
                  {'tm': Data.items[gymReward.tm]?.name ?? gymReward.tm},
                  'Você recebeu ${gymReward.tm.toUpperCase()}!',
                )
              : null;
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
              if (tmMessage != null) tmMessage,
              ...npc.afterLines,
            ]);
          } else if (!scripted) {
            showDialog([
              'Você recebeu ¥$prize!',
              if (badgePrize > 0) 'Insígnia conquistada! +¥$badgePrize',
              if (tmMessage != null) tmMessage,
            ]);
          }
        }
        if (staticFlag != null) {
          _markStaticCleared(npc, staticFlag);
          if (npc != null &&
              npc.properties['originalSprite'] == 'SPRITE_SNORLAX') {
            showDialog(['SNORLAX acordou e foi embora!']);
          } else if (npc != null && npc.afterLines.isNotEmpty) {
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
        if (b.isSafari && state.safariBalls <= 0) _safariGameOver();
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
  bool canUseFieldMove(FieldMove move) => FieldMoves.canUse(state, move);

  /// VOAR: vai para o ponto de pouso de uma cidade já visitada.
  bool flyTo(String mapId) {
    final dest = flyWarps[mapId];
    if (dest == null ||
        !state.flags.contains(FieldMoves.visitedFlag(mapId)) ||
        !FieldMoves.canFly(state)) {
      return false;
    }
    AudioService.instance.sfx('sfx_fly');
    game?.teleport(dest.mapId, dest.x, dest.y);
    return true;
  }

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
    AudioService.instance.playBgm('bgm_hall_of_fame', force: true);
    notifyListeners();
  }

  void showCredits() {
    if (screens.top == AppScreen.hallOfFame) screens.push(AppScreen.credits);
    AudioService.instance.playJingle('jingle_credits');
    notifyListeners();
  }

  void showHall() {
    if (screens.top == AppScreen.credits) screens.pop();
    AudioService.instance.playBgm('bgm_hall_of_fame', force: true);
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
        final cures = item.effect['cureStatus'] == true ||
            item.effect['curesAll'] == true;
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
