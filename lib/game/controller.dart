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
import 'crash_log.dart';
import 'battle.dart';
import 'blackout_service.dart';
import 'data.dart';
import 'daycare_logic.dart';
import 'encounter_transition.dart';
import 'field_moves.dart';
import 'gym_rewards.dart';
import 'haptics.dart';
import 'input.dart';
import 'key_bindings.dart';
import 'maps.dart';
import 'oak_quest.dart';
import 'models.dart';
import 'options.dart';
import 'party_rules.dart';
import 'poison_service.dart';
import 'platform_info.dart';
import 'rare_candy_logic.dart';
import 'ruleset.dart';
import 'script/script_engine.dart';
import 'script/scripts.dart';
import 'tm_logic.dart';
import 'test_mode_logic.dart';
import 'world/encounters.dart';
import 'world/fishing.dart';
import 'world_game.dart';

// Guarda as páginas, escolhas e efeitos de um diálogo.
class DialogRequest {
  final List<String> pages;
  final List<String> choices;
  final String? iconAsset;
  final String? tradeGive;
  final String? tradeReceive;

  /// Arte grande (ex.: criatura escolhida) mostrada acima do diálogo.
  final String? portraitAsset;

  /// Índice devolvido ao apertar B numa lista de escolhas; `-1` = cancelar
  /// sem escolher. Em SIM/NÃO o padrão é a última opção (NÃO).
  final int? cancelIndex;
  final void Function(int)? onChoice;
  final VoidCallback? onDone;
  DialogRequest(this.pages,
      {this.choices = const [],
      this.iconAsset,
      this.tradeGive,
      this.tradeReceive,
      this.portraitAsset,
      this.cancelIndex,
      this.onChoice,
      this.onDone});

  /// Índice que o botão B devolve, ou -1 quando B apenas fecha a lista.
  int get backChoice {
    final explicit = cancelIndex;
    if (explicit != null) return explicit;
    return choices.length == 2 ? 1 : -1;
  }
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

// Classe central que guarda o estado e controla as ações.
class GameController extends ChangeNotifier
    implements
        ScriptHost,
        StarterDexHost,
        NpcFaceHost,
        JingleHost,
        YesNoHost,
        CryHost,
        FacingHost,
        RandomHost,
        BadgeBitHost,
        DexCountHost,
        DexAtHost,
        TextIdHost,
        BadgeMenuHost,
        DiplomaHost {
  // Configura haptics e destravamento ao criar o controlador.
  GameController({PlatformInfo? platform, Random? rng})
      : platform = platform ?? const IoPlatformInfo(),
        _rng = rng ?? Random() {
    input.onButtonDown = (b) {
      if (b.isDir || b == Btn.a || b == Btn.b) Haptics.light();
    };
    input.onEmergencyUnlock = emergencyUnlock;
  }

  final PlatformInfo platform;
  final Random _rng;

  // Estado do jogo e pilha de telas e entradas.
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
  String? dexInitialSpecies;
  String? _scriptTextId;
  bool textEntryActive = false;
  String? starterDexSpecies;
  Completer<void>? _starterDexCompleter;
  bool encounterPending = false;
  bool _blackoutActive = false;
  String? _mapBanner;
  int _mapBannerToken = 0;
  int _poisonSteps = 0;
  double _playTimeCarry = 0;

  int? nameRaterRenameIndex;
  NpcDef? _battleNpc;
  String? _battleTrainerId;
  String? _battleStaticFlag;
  bool _scriptBattle = false;
  bool _scriptRunning = false;
  bool _leagueEndingPending = false;
  bool _leagueEndingStarted = false;
  Completer<BattleResult>? _battleCompleter;
  int _uiErrorStreak = 0;
  Timer? _uiErrorResetTimer;
  static const int _uiErrorResetThreshold = 3;

  bool get inGame => game != null;
  bool get modal => screens.top != AppScreen.overworld;
  bool get blackoutActive => _blackoutActive;
  bool get scriptRunning => _scriptRunning;

  /// Ferramentas de QA existem apenas em debug ou com
  /// `--dart-define=GPMON_QA=true`; nunca são expostas no jogo normal.
  bool get testModeEnabled =>
      kDebugMode || const bool.fromEnvironment('GPMON_QA');

  static const _touchKey = 'gpmon_touch';

  // Inicializa áudio, preferências de toque e lista de saves.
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

  /// Acumula o tempo de jogo em segundos inteiros.
  void tickPlayTime(double dt) {
    if (dt <= 0) return;
    _playTimeCarry += dt;
    if (_playTimeCarry < 1) return;
    final whole = _playTimeCarry.floor();
    _playTimeCarry -= whole;
    state.playTimeSeconds += whole;
  }

  // Recarrega os slots salvos e remove arquivos inválidos.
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

  // Salva um novo atalho de teclado nas opções.
  void bindKey(Btn btn, LogicalKeyboardKey key) {
    final bindings = keyBindings..bind(btn, key);
    state.options['keyBindings'] = bindings.toJson();
    notifyListeners();
  }

  void resetKeyBindings() {
    state.options.remove('keyBindings');
    notifyListeners();
  }

  // Ajusta a repetição do direcional conforme a sensibilidade escolhida.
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

  // Atualiza o idioma usado pelos textos do jogo.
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

  String get battleStyle =>
      normalizeBattleStyle(state.options['battleStyle'] as String?);

  void cycleBattleStyle(int delta) {
    state.options['battleStyle'] = nextBattleStyle(battleStyle, delta);
    notifyListeners();
  }

  Creature _newCreature(String species, int level) =>
      Creature.create(species, level, rng: _rng);

  // ------------------------------------------------------------ Modo Teste (QA)
  // Abre o painel de QA apenas em modo de teste.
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
    _launchWildBattle(map, speciesId, level);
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

  // Alterna o filtro de cor e redesenha a tela.
  void cycleColorMode([int delta = 1]) {
    state.options['colorMode'] = nextColorMode(colorMode, delta);
    notifyListeners();
  }

  void cycleScreenMode([int delta = 1]) {
    state.options['screenMode'] = nextScreenMode(screenMode, delta);
    game?.refreshViewport();
    notifyListeners();
  }

  // Converte volumes de áudio em passos de zero a oito.
  int get bgmStep => (AudioService.instance.bgmVolume * 8).round().clamp(0, 8);
  int get sfxStep => (AudioService.instance.sfxVolume * 8).round().clamp(0, 8);
  int get masterStep =>
      (AudioService.instance.masterVolume * 8).round().clamp(0, 8);

  // Liga ou desliga todo o som e salva a opção.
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

  // Guarda qual slot de save está selecionado na tela.
  void setSelectedSlot(int slot) {
    selectedSlot = slot.clamp(0, SaveService.slotCount - 1);
    notifyListeners();
  }

  // ------------------------------------------------------------ ciclo de jogo
  GameState _freshState() => GameState.newGame();

  // Cria um jogo novo mantendo as opções do título.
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
    _blackoutActive = false;
    _poisonSteps = 0;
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

  // Carrega o save escolhido e entra no mundo; cancela se vazio.
  Future<void> continueGame({int? slot}) async {
    final useSlot = slot ?? selectedSlot;
    final s = await SaveService.load(slot: useSlot);
    if (s == null) return;
    selectedSlot = useSlot;
    state = s;
    BlackoutService.recoverState(state);
    _enter();
  }

  // Monta o mundo, configura botões do mapa e limpa estados antigos.
  void _enter() {
    input.reset();
    input.onWorldPress = (b) {
      if (modal || game == null || _scriptRunning) return;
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
    _cancelStarterDex();
    dialog = null;
    battle = null;
    activeShop = null;
    dexOpen = false;
    pcOpen = false;
    slotsOpen = false;
    testModeOpen = false;
    textEntryActive = false;
    encounterPending = false;
    _blackoutActive = false;
    _poisonSteps = 0;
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

  // Volta ao título limpando jogo, batalhas, menus e diálogos.
  void exitToTitle() {
    _cancelStarterDex();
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
    _blackoutActive = false;
    _poisonSteps = 0;
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _battleCompleter = null;
    screens.resetTo(AppScreen.title);
    input.reset();
    init();
  }

  // Alterna os controles de toque e salva essa preferência.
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

  // Inicia a introdução na primeira vez ou entra direto no mapa.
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

  // Ao entrar num mapa, aplica eventos especiais e mostra o nome.
  void onMapEntered(String mapId) {
    FieldMoves.markTownVisited(state, mapId);
    if (mapId == 'oaks_lab' &&
        !OakQuest.starterChosen(state.flags) &&
        !state.flags.contains(oakLabIntroDoneFlag)) {
      unawaited(runScript('gen1_oakslabentry'));
    }
    if (mapId == 'route_25') applyRoute25BillToggle(state.flags);
    if (mapId == 'pewter_city') {
      state.flags.remove('event_bought_museum_ticket');
    }
    if (mapId == 'safari_zone_gate') {
      if (safariActive) {
        _safariLeaveEarly();
      } else if (state.flags.contains('event_safari_game_over')) {
        state.flags.remove('event_safari_game_over');
        showDialog(['Conseguiu uma boa colheita?\nVolte sempre!']);
      }
    }
    _syncSafariHud();
    _showMapBanner(mapId);
  }

  /// Nome do mapa exibido por [MapBannerOverlay] e token para reiniciar a
  /// animação mesmo ao entrar duas vezes no mesmo mapa.
  String? get mapBannerName => _mapBanner;
  int get mapBannerToken => _mapBannerToken;

  // Atualiza o nome do mapa e força nova animação do banner.
  void _showMapBanner(String mapId) {
    final raw = Maps.all.containsKey(mapId) ? Maps.get(mapId).name.trim() : '';
    _mapBanner = raw.isEmpty ? null : raw.toUpperCase();
    _mapBannerToken++;
    notifyListeners();
  }

  // Cancela o timer de erros ao destruir o controlador.
  @override
  void dispose() {
    _uiErrorResetTimer?.cancel();
    super.dispose();
  }

  // Sincroniza o mapa e grava o estado no slot escolhido.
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

  // Apaga o save do slot e atualiza a lista de slots.
  Future<bool> deleteSlot(int slot) async {
    final ok = await SaveService.delete(slot);
    await refreshSaves();
    if (ok) notifyListeners();
    return ok;
  }

  // ------------------------------------------------------------ diálogos
  // Troca marcadores como nome do jogador e nível por valores reais.
  String _resolveDialogTokens(String page) {
    final pokemon = Data.string('dialog_token_pokemon', 'POKéMON');
    final level = Data.string('dialog_token_level', 'Nv');
    return page
        .replaceAll('<PK><MN>', pokemon)
        .replaceAll('<PKMN>', pokemon)
        .replaceAll('<PLAYER>', state.playerName)
        .replaceAll('<RIVAL>', state.rivalName)
        .replaceAll('<nivel>', level);
  }

  // Abre um diálogo, tratando texto vazio e registrando erros.
  void showDialog(
    List<String> pages, {
    List<String> choices = const [],
    String? iconAsset,
    String? tradeGive,
    String? tradeReceive,
    String? portraitAsset,
    int? cancelIndex,
    void Function(int)? onChoice,
    VoidCallback? onDone,
  }) {
    final cleaned = pages
        .map(_resolveDialogTokens)
        .where((p) => p.trim().isNotEmpty)
        .toList();
    if (cleaned.isEmpty) {
      if (choices.isNotEmpty) {
        cleaned.add('...');
      } else {
        unawaited(CrashLog.note(
          'showDialog sem páginas de texto; diálogo não foi aberto.',
          stack: StackTrace.current,
        ));
        if (onDone != null) Future<void>.microtask(onDone);
        return;
      }
    }
    dialog = DialogRequest(cleaned,
        choices: choices,
        iconAsset: iconAsset,
        tradeGive: tradeGive,
        tradeReceive: tradeReceive,
        portraitAsset: portraitAsset,
        cancelIndex: cancelIndex,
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
    String? portraitAsset,
  }) {
    final completer = Completer<int?>();
    showDialog(
      pages,
      choices: choices,
      iconAsset: iconAsset,
      portraitAsset: portraitAsset,
      onChoice: (i) {
        if (!completer.isCompleted) completer.complete(i);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete(null);
      },
    );
    return completer.future;
  }

  /// Destrava a interface (START+B por 2 s): fecha overlays modais sem
  /// disparar callbacks de progresso, para não prender o jogador em um erro.
  void emergencyUnlock() {
    if (battle != null || _scriptRunning) return;
    final hadModal = dialog != null || screens.top != AppScreen.overworld;
    _closeModals();
    input.clearHeld();
    if (hadModal) {
      unawaited(CrashLog.note('Interface destravada por START+B.'));
      notifyListeners();
    }
  }

  /// Fecha overlays modais sem disparar callbacks de progresso.
  void _closeModals() {
    _cancelStarterDex();
    dialog = null;
    activeShop = null;
    dexOpen = false;
    pcOpen = false;
    slotsOpen = false;
    testModeOpen = false;
    endingOpen = false;
    nameRaterRenameIndex = null;
    for (final id in const [
      'dialog',
      'pause',
      'shop',
      'pc',
      'dex',
      'slots',
      'test_panel',
      'ending',
      'name_rater',
    ]) {
      game?.overlays.remove(id);
    }
    screens.backToWorld();
    if (screens.top != AppScreen.overworld) {
      screens.resetTo(AppScreen.overworld);
    }
  }

  bool get _canRecoverUi => inGame || screens.contains(AppScreen.overworld);

  /// Recuperação de falha de UI: fecha qualquer overlay modal problemático
  /// sem executar callbacks, devolvendo o controle ao mundo (nunca interrompe
  /// batalha/script).
  void recoverModalError() {
    if (!_canRecoverUi || battle != null || _scriptRunning) return;
    final hadModal = dialog != null || screens.top != AppScreen.overworld;
    if (!hadModal) return;
    _closeModals();
    notifyListeners();
    unawaited(CrashLog.note('Overlay problemático fechado após erro de UI.'));
  }

  /// Contabiliza exceções de UI/build. A partir de três erros seguidos o
  /// jogo força o retorno ao overworld para não ficar preso.
  void recoverFromError() {
    if (!_canRecoverUi) return;
    _uiErrorStreak++;
    _uiErrorResetTimer?.cancel();
    _uiErrorResetTimer = Timer(const Duration(seconds: 5), () {
      _uiErrorStreak = 0;
    });
    if (_uiErrorStreak >= _uiErrorResetThreshold) {
      _uiErrorStreak = 0;
      _uiErrorResetTimer?.cancel();
      _uiErrorResetTimer = null;
      _resetToWorldAfterErrors();
      return;
    }
    recoverModalError();
  }

  // Limpa batalha e overlays, devolvendo o jogador ao mapa.
  void _resetToWorldAfterErrors() {
    final completer = _battleCompleter;
    _battleCompleter = null;
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _scriptBattle = false;
    _scriptRunning = false;
    _blackoutActive = false;
    game?.setBlackoutScreen(false);
    battle = null;
    _closeModals();
    game?.overlays.remove('battle');
    screens.resetTo(AppScreen.overworld);
    input.clearHeld();
    notifyListeners();
    if (completer != null && !completer.isCompleted) {
      completer.complete(BattleResult.run);
    }
    unawaited(CrashLog.note(
      'Interface reiniciada no mundo após $_uiErrorResetThreshold erros '
      'seguidos de UI.',
    ));
  }

  // Fecha a tela do inicial e libera quem esperava.
  void _cancelStarterDex() {
    starterDexSpecies = null;
    game?.overlays.remove('starter_dex');
    final c = _starterDexCompleter;
    _starterDexCompleter = null;
    if (c != null && !c.isCompleted) c.complete();
  }

  // Fecha o diálogo e dispara escolha ou finalização pendente.
  void closeDialog(int choice) {
    final d = dialog;
    dialog = null;
    game?.overlays.remove('dialog');
    if (screens.top == AppScreen.dialog) screens.pop();
    notifyListeners();
    if (d == null) return;
    // -1 (B numa lista sem "NÃO") fecha sem escolher: onChoice não dispara.
    if (d.choices.isNotEmpty && choice >= 0 && choice < d.choices.length) {
      d.onChoice?.call(choice);
    }
    d.onDone?.call();
  }

  // ------------------------------------------------------------ scripts
  // Executa um script de evento do mapa pelo motor.
  Future<void> runScript(String id, {String? textId}) async {
    await _runScriptInternal(id, textId: textId);
  }

  // Controla o script, trata erros e sincroniza o mapa.
  Future<bool> _runScriptInternal(String id, {String? textId}) async {
    if (!Scripts.isLoaded || _scriptRunning) return false;
    _scriptRunning = true;
    final previousTextId = _scriptTextId;
    _scriptTextId = textId;
    var ok = true;
    try {
      await Scripts.run(id, this);
    } catch (e) {
      ok = false;
      showDialog(['Erro no evento: $e']);
    } finally {
      _scriptTextId = previousTextId;
      _scriptRunning = false;
      game?.syncNpcs();
      game?.applyFlagTiles();
      if (_leagueEndingPending && !_leagueEndingStarted) {
        _leagueEndingPending = false;
        _startLeagueEnding();
      }
    }
    return ok;
  }

  @override
  String get currentTextId => _scriptTextId ?? '';

  @override
  Future<void> playCry(String species) => AudioService.instance.cry(species);

  @override
  String get playerFacing =>
      game?.playerFacing ??
      Dir.values[state.dir.clamp(0, Dir.values.length - 1)].name;

  @override
  int nextRandomByte() => _rng.nextInt(256);

  @override
  bool hasBadgeBit(int bit) => state.hasBadge(bit);

  @override
  int get dexOwnedCount => state.dexOwned.length;

  // Mostra introdução, menu de insígnias e despedida em sequência.
  @override
  Future<void> showBadgeMenu({
    required List<String> intro,
    required List<String> prompt,
    required List<String> labels,
    required List<List<String>> descriptions,
    required List<String> farewell,
  }) async {
    await showText(intro);
    while (true) {
      final picked = await showChoice(prompt, labels);
      if (picked < 0) break;
      if (picked < descriptions.length) {
        await showText(descriptions[picked]);
      }
    }
    await showText(farewell);
  }

  // Exibe o certificado com nome do jogador e total capturado.
  @override
  Future<void> showDiploma() async {
    await showText([
      Data.string('diploma_title', 'CERTIFICADO GPMON'),
      Data.format(
        'diploma_body',
        {'name': state.playerName, 'count': '${state.dexOwned.length}'},
        'Certificamos que ${state.playerName} registrou {count} GPMON na Pokédex.',
      ),
      Data.string('diploma_league', 'COMITÊ DA LIGA POKéMON'),
    ]);
  }

  // Abre a Pokédex do inicial e aguarda até ser fechada.
  @override
  Future<void> showStarterDex(String species) async {
    final old = _starterDexCompleter;
    if (old != null && !old.isCompleted) old.complete();
    final completer = Completer<void>();
    _starterDexCompleter = completer;
    starterDexSpecies = species;
    screens.push(AppScreen.starterDex);
    game?.overlays.add('starter_dex');
    notifyListeners();
    await completer.future;
  }

  // Fecha o cadastro do inicial e completa a espera pendente.
  void closeStarterDex() {
    if (starterDexSpecies == null && _starterDexCompleter == null) return;
    starterDexSpecies = null;
    game?.overlays.remove('starter_dex');
    if (screens.top == AppScreen.starterDex) screens.pop();
    final c = _starterDexCompleter;
    _starterDexCompleter = null;
    notifyListeners();
    if (c != null && !c.isCompleted) c.complete();
  }

  // Converte a escolha do menu em resposta sim ou não.
  @override
  Future<bool> showYesNo(List<String> pages, List<String> labels) async {
    final answer = await showChoice(pages, labels);
    return answer == 0;
  }

  @override
  void faceNpc(String npcId, String dir) => game?.faceNpc(npcId, dir);

  @override
  void playJingle(String asset) {
    if (asset.isNotEmpty) AudioService.instance.playJingle(asset);
  }

  @override
  Future<void> showText(List<String> pages) async {
    if (pages.isEmpty) return;
    await showDialogAsync(pages);
  }

  // Retorna a opção escolhida ou menos um quando cancelado.
  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async {
    final choice = await showDialogAsync(pages, choices: labels);
    return choice ?? -1;
  }

  @override
  Future<int> showChoiceWith(
    List<String> pages,
    List<String> labels, {
    String? portrait,
  }) async {
    final asset = portrait == null ? null : Data.species[portrait]?.frontAsset;
    final choice = await showDialogAsync(
      pages,
      choices: labels,
      portraitAsset: asset,
    );
    return choice ?? -1;
  }

  // Prepara e executa a batalha contra um treinador.
  @override
  Future<bool> runBattle(String trainerId) async {
    if (!PartyRules.canBattle(state)) {
      triggerBlackout();
      return false;
    }
    final trainer = Data.trainers[trainerId];
    if (trainer == null) {
      showDialog(['Treinador desconhecido: $trainerId']);
      return false;
    }
    _battleNpc = null;
    _battleTrainerId = trainerId;
    _scriptBattle = true;
    final completer = Completer<BattleResult>();
    _battleCompleter = completer;
    _registerTrainerSeen(trainer);
    await _startTrainerTransition(trainerId, trainer);
    final result = await completer.future;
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
        aiRoutine: trainer.aiRoutine,
        aiUses: trainer.aiUses,
        moveChoiceMods: trainer.moveChoiceMods,
        battleBg: _battleBgKey(),
        ruleset: gen1Ruleset,
        battleStyle: battleStyle,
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
    final team = _teamForTrainer(trainer);
    final lead = team.isEmpty ? '' : _resolveTrainerSpecies(team.first.species);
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

  // Escolhe o time do treinador conforme o inicial do jogador.
  List<TrainerMon> _teamForTrainer(TrainerDef trainer) =>
      trainer.teamFor(_playerStarter);

  // Descobre qual inicial o jogador escolheu nas flags.
  String get _playerStarter {
    final starterFlag = state.flags.firstWhere(
      (f) => f.startsWith('starter:'),
      orElse: () =>
          'starter:${Data.starters.isEmpty ? 'bulbasaur' : Data.starters.first}',
    );
    return starterFlag.substring('starter:'.length);
  }

  // Monta as criaturas do treinador com seus níveis.
  List<Creature> _buildTrainerTeam(TrainerDef trainer) {
    return [
      for (final mon in _teamForTrainer(trainer))
        Creature.create(_resolveTrainerSpecies(mon.species), mon.level,
            rng: _rng)
    ];
  }

  // Troca o marcador do rival pela espécie correta.
  String _resolveTrainerSpecies(String species) {
    if (species != 'rivalStarter') return species;
    return Data.rivalPickFor(_playerStarter);
  }

  // Liga uma flag de progresso e atualiza os NPCs.
  @override
  void setFlag(String flag) {
    if (flag.isEmpty) return;
    state.flags.add(flag);
    game?.syncNpcs();
  }

  // Desliga uma flag de progresso e atualiza os NPCs.
  @override
  void clearFlag(String flag) {
    state.flags.remove(flag);
    game?.syncNpcs();
  }

  @override
  bool hasFlag(String flag) => state.flags.contains(flag);

  @override
  int get badgeCount => state.badgeCount;

  @override
  int itemCount(String itemId) => state.itemCount(itemId);

  @override
  bool hasSpecies(String speciesId) => state.hasSpecies(speciesId);

  // Adiciona itens e toca som especial se for chave.
  @override
  void giveItem(String itemId, int count) {
    if (itemId.isEmpty || count <= 0) return;
    state.addItem(itemId, count);
    if (Data.items[itemId]?.isKey ?? false) {
      AudioService.instance.playJingle('jingle_key');
    }
  }

  // Remove itens se houver quantidade suficiente na mochila.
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

  // Adiciona dinheiro e toca moeda quando o valor é positivo.
  @override
  void giveMoney(int amount) {
    state.addMoney(amount);
    if (amount > 0) AudioService.instance.sfx('sfx_coin');
  }

  @override
  int get moneyCount => state.money;

  /// Enquanto a máquina de cura anima, o diálogo não avança (como no Red).
  bool get dialogLocked => game?.healing ?? false;

  @override
  void takeMoney(int amount) => state.addMoney(-amount);

  /// Mapas com máquina de cura (os 11 Centros Pokémon e o saguão da Liga).
  static bool isHealCenterMap(String mapId) =>
      mapId.endsWith('_pokecenter') || mapId == 'indigo_plateau_lobby';

  // Cura o time e toca a máquina em Centros Pokémon.
  @override
  void healParty() {
    final wasHurt = state.team.any((c) => c.hp < c.maxHp);
    if (isHealCenterMap(state.mapId)) {
      game?.syncState();
      _rememberLastCenter();
    }
    state.healAll();
    if (wasHurt && isHealCenterMap(state.mapId) && game != null) {
      game!.startHealMachine();
    } else {
      AudioService.instance.sfx('sfx_heal');
    }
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

  // Abre a loja pedida ou avisa quando não existe.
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

  // Fecha a loja e remove seu overlay da tela.
  void closeShop() {
    activeShop = null;
    game?.overlays.remove('shop');
    if (screens.top == AppScreen.shop) screens.pop();
    notifyListeners();
  }

  // Abre o PC do jogador com som de ligar.
  @override
  void openPc() {
    AudioService.instance.sfx('sfx_pc_on');
    pcOpen = true;
    screens.push(AppScreen.pc);
    game?.overlays.add('pc');
    notifyListeners();
  }

  // Fecha o PC tocando o som de desligar.
  void closePc() {
    AudioService.instance.sfx('sfx_pc_off');
    pcOpen = false;
    game?.overlays.remove('pc');
    if (screens.top == AppScreen.pc) screens.pop();
    notifyListeners();
  }

  // Abre a Pokédex na primeira criatura disponível.
  @override
  void openDex() {
    dexInitialSpecies = null;
    _showDex();
  }

  @override
  Future<void> openDexAt(String species) async {
    dexInitialSpecies = species;
    _showDex();
  }

  // Exibe a tela da Pokédex evitando abrir duas vezes.
  void _showDex() {
    if (!dexOpen) {
      dexOpen = true;
      screens.push(AppScreen.dex);
      game?.overlays.add('dex');
    }
    notifyListeners();
  }

  // Fecha a Pokédex e limpa a espécie inicial selecionada.
  void closeDex() {
    dexOpen = false;
    dexInitialSpecies = null;
    game?.overlays.remove('dex');
    if (screens.top == AppScreen.dex) screens.pop();
    notifyListeners();
  }

  // Abre a tela de slots de save se estiver fechada.
  void openSlots() {
    if (slotsOpen) return;
    slotsOpen = true;
    screens.push(AppScreen.slots);
    game?.overlays.add('slots');
    notifyListeners();
  }

  // Fecha a tela de slots e remove seu overlay.
  void closeSlots() {
    if (!slotsOpen) return;
    slotsOpen = false;
    game?.overlays.remove('slots');
    if (screens.top == AppScreen.slots) screens.pop();
    notifyListeners();
  }

  // Avisa a interface para redesenhar com o estado atual.
  void refresh() => notifyListeners();

  // Faz a transição de escurecer ou clarear a tela.
  @override
  Future<void> fade(bool out) async {
    final g = game;
    if (g == null) return;
    await g.scriptFade(out);
  }

  // ------------------------------------------------------------ Safari
  // Indica se o jogador está dentro da caçada Safari.
  bool get safariActive => state.flags.contains('event_in_safari_zone');

  bool get safariHudVisible =>
      safariActive &&
      state.mapId.startsWith('safari_zone_') &&
      state.mapId != 'safari_zone_gate' &&
      !modal;

  // Mostra ou esconde o placar do Safari conforme o mapa.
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

  // Explica o Safari, cobra entrada e inicia a caçada.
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
            'Só usamos uma\nPOKé BOLA especial\naqui.',
            'Você recebeu 30\nPOKé BOLAS\nDE SAFARI!',
            'Avisaremos pelo\nalto-falante quando o\ntempo ou as POKé\nBOLAS acabarem!',
          ],
          onDone: () {
            game?.warpToNamed('safari_zone_center', 14, 25, 'down');
          },
        );
      },
    );
  }

  // Explica áreas e regras do Safari ao visitante.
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
          'Cada área tem tipos\ndiferentes de POKéMON.\nUse POKé BOLAS\nDE SAFARI para\ncapturá-los!',
          'Quando o tempo ou as\nPOKé BOLAS DE SAFARI\nacabarem, o jogo\ntermina para você!',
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

  // Pergunta se quer sair cedo e encerra a caçada.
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
        showDialog(['Devolva as POKé BOLAS\nDE SAFARI que sobraram.']);
      },
    );
  }

  // Encerra a caçada, toca alarme e devolve à portaria.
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

  // Diz se o texto pertence a uma máquina de bebidas.
  bool isVendingMachineTextId(String? textId) =>
      _vendingTextIds.contains(textId);

  static const _celadonMartFloors = [
    ('1F', 'celadon_mart_1f'),
    ('2F', 'celadon_mart_2f'),
    ('3F', 'celadon_mart_3f'),
    ('4F', 'celadon_mart_4f'),
    ('5F', 'celadon_mart_5f'),
  ];

  /// Painel do elevador do Centro Comercial de Celadon
  /// (`CeladonMartElevator.asm` / `DisplayElevatorFloorMenu`).
  void openCeladonMartElevator() {
    showDialog(
      ['Para qual andar?'],
      choices: [
        for (final floor in _celadonMartFloors) floor.$1,
        'CANCELAR',
      ],
      onChoice: (i) {
        if (i < 0 || i >= _celadonMartFloors.length) return;
        final floor = _celadonMartFloors[i];
        game?.warpToNamed(floor.$2, 1, 1, 'down');
      },
    );
  }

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

  // Oferece bebidas à garota em troca de TMs específicas.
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

  // Guarda de Saffron pede bebida até liberar a passagem.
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

  // Calcula o custo, cobra e devolve a criatura da creche.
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

  // Comenta sobre o navio S.S. St.ANA conforme a história.
  void _interactVermilionGambler1() {
    if (state.flags.contains('event_ss_anne_left')) {
      showDialog([
        Data.string(
          'vermilion_gambler_departed',
          'Então o S.S. St.ANA\njá partiu!\n\nEle volta em cerca de\num ano.',
        ),
      ]);
      return;
    }
    showDialog([
      Data.string(
        'vermilion_gambler_docked',
        'Você já viu o\nS.S. St.ANA ancorado\nno porto?',
      ),
    ]);
  }

  // Marinheiro confere o bilhete em certas posições.
  void _interactVermilionSailor1(int playerX, int playerY) {
    if (state.flags.contains('event_ss_anne_left')) {
      showDialog([
        Data.string('vermilion_sailor_departed', 'O navio já partiu.'),
      ]);
      return;
    }
    final checksTicket = playerX == 19 && (playerY == 29 || playerY == 31);
    if (!checksTicket) {
      showDialog([
        Data.string('vermilion_sailor_welcome', 'Bem-vindo ao\nS.S. St.ANA!'),
      ]);
      return;
    }
    showDialog([
      Data.string(
        'vermilion_sailor_ticket_q',
        'Bem-vindo ao S.S. St.ANA!\n\nCom licença, você tem\num bilhete?',
      ),
      if (state.itemCount('s_s_ticket') > 0)
        Data.string(
          'vermilion_sailor_ticket_ok',
          '<PLAYER> mostrou\no BILHETE S.S.!\n\nÓtimo! Bem-vindo\nao S.S. St.ANA!',
        )
      else
        Data.string(
          'vermilion_sailor_no_ticket',
          '<PLAYER> não tem\no BILHETE S.S.\nnecessário.\n\nDesculpe!\n\nVocê precisa de um\nbilhete para embarcar.',
        ),
    ]);
  }

  // Escolhe falas de Lavender conforme o resgate do Sr. Fuji.
  bool _interactLavenderStoryNpc(String? textId) {
    final rescued = state.flags.contains('event_rescued_mr_fuji');
    switch (textId) {
      case 'TEXT_MRFUJISHOUSE_SUPER_NERD':
        showDialog([
          rescued
              ? Data.string(
                  'lavender_super_nerd_after',
                  'O SR.FUJI estava\norando sozinho\npela mãe do\nCUBONE.',
                )
              : Data.string(
                  'lavender_super_nerd_before',
                  'Que estranho, o \nSR.FUJI não está\naqui. pra onde\nele foi?',
                ),
        ]);
        return true;
      case 'TEXT_MRFUJISHOUSE_LITTLE_GIRL':
        showDialog(
          rescued
              ? [
                  Data.string(
                    'lavender_little_girl_after',
                    'É tão quentinho!\nOs Pokémon são\nótimos para\nabraçar!',
                  ),
                ]
              : [
                  Data.string(
                    'lavender_little_girl_before_1',
                    'Essa é mesmo a\ncasa do SR.FUJI.',
                  ),
                  Data.string(
                    'lavender_little_girl_before_2',
                    'Ele é realmente\nmuito bondoso!',
                  ),
                  Data.string(
                    'lavender_little_girl_before_3',
                    'Ele cuida de Poké-\nMON órfãos e que\nforam abandonados!',
                  ),
                ],
        );
        return true;
      case 'TEXT_LAVENDERCUBONEHOUSE_BRUNETTE_GIRL':
        showDialog(
          rescued
              ? [
                  Data.string(
                    'lavender_cubone_girl_after_1',
                    'O FANTASMA da\nTORRE Pokémon\nsumiu!',
                  ),
                  Data.string(
                    'lavender_cubone_girl_after_2',
                    'Alguém deve ter\nacalmado a alma\ndele!',
                  ),
                ]
              : [
                  Data.string(
                    'lavender_cubone_girl_before_1',
                    'Eu odeio aqueles\nmalditos ROCKETs!',
                  ),
                  Data.string(
                    'lavender_cubone_girl_before_2',
                    'A pobre mãe desse\nCUBONE...',
                  ),
                  Data.string(
                    'lavender_cubone_girl_before_3',
                    'Foi morta quando\ntentava fugir da\nEQUIPE ROCKET!',
                  ),
                ],
        );
        return true;
      case 'TEXT_LAVENDERMART_COOLTRAINER_M':
        showDialog(
          rescued
              ? [
                  Data.string(
                    'lavender_mart_cooltrainer_after_1',
                    'Achei uma PEPITA\nnas montanhas.',
                  ),
                  Data.string(
                    'lavender_mart_cooltrainer_after_2',
                    'Pensei que não\nservia para nada,\nmas vendi por\n¥5000!',
                  ),
                ]
              : [
                  Data.string(
                    'lavender_mart_cooltrainer_before',
                    'Conhece o item\nREVIVER? Ele\nrevive um Pokémon\nque desmaiou!',
                  ),
                ],
        );
        return true;
      case 'TEXT_LAVENDERTOWN_LITTLE_GIRL':
        showDialog(
          [
            Data.string(
              'lavender_town_girl_ghosts_q',
              'Você acredita em\nFANTASMAS?',
            ),
          ],
          choices: [
            Data.string('yes', 'SIM'),
            Data.string('no', 'NÃO'),
          ],
          onChoice: (i) {
            if (i == 0) {
              showDialog([
                Data.string(
                  'lavender_town_girl_ghosts_yes',
                  'Sério? Então\nexistem pessoas\nque acreditam...',
                ),
              ]);
            } else {
              showDialog([
                Data.string(
                  'lavender_town_girl_ghosts_no_1',
                  'Hahaha, acho que\nnão.',
                ),
                Data.string(
                  'lavender_town_girl_ghosts_no_2',
                  'Aquela mão branca\nno seu ombro,\nela não é real.',
                ),
              ]);
            }
          },
        );
        return true;
    }
    return false;
  }

  /// Jovem de Viridian (`ViridianCityYoungster2Text`): pergunta com SIM/NÃO
  /// se o jogador quer aprender sobre as duas lagartas e explica diferença.
  void _interactViridianYoungster2(NpcDef npc) {
    final pages = npc.lines.isNotEmpty
        ? npc.lines
        : [
            Data.string(
              'viridian_youngster2_want',
              'Você quer saber\nmais sobre os 2\ntipos de lagartas\nPokémon?',
            ),
          ];
    showDialog(
      pages,
      choices: [
        Data.string('yes', 'SIM'),
        Data.string('no', 'NÃO'),
      ],
      onChoice: (i) {
        if (i == 0) {
          showDialog([
            Data.string(
              'viridian_youngster2_yes',
              'CATERPIE não tem\nveneno, mas WEEDLE\ntem.\n\nCuidado com a\nFERROADA VENENOSA\ndele!',
            ),
          ]);
        } else if (i == 1) {
          showDialog([
            Data.string(
              'viridian_youngster2_no',
              'Ah, tudo bem\nentão!',
            ),
          ]);
        }
      },
    );
  }

  /// Velho de Viridian (`ViridianCityOldManText`): pergunta se o jogador
  /// está com pressa; SIM recusa e NÃO mostra como capturar e inicia a demo.
  void _interactViridianOldMan(NpcDef npc) {
    final pages = npc.lines.isNotEmpty
        ? npc.lines
        : [
            Data.string(
              'viridian_old_man_coffee',
              'Ahh, já tomei meu\ncafézinho e agora\nme sinto ótimo!',
            ),
          ];
    showDialog(
      pages,
      choices: [
        Data.string('yes', 'SIM'),
        Data.string('no', 'NÃO'),
      ],
      onChoice: (i) {
        if (i == 0) {
          showDialog([
            Data.string(
              'viridian_old_man_time_is_money',
              'O tempo é dinheiro...\nVá andando então.',
            ),
          ]);
          return;
        }
        if (i != 1) return;
        showDialog(
          [
            Data.string(
              'viridian_old_man_know_how',
              'Vejo que você está\nusando uma POKéDEX.\n\nQuando captura um\nPOKéMON, a POKéDEX\né atualizada.\n\nO quê? Você não\nsabe capturar?\n\nEntão eu vou te\nmostrar como faz!',
            ),
          ],
          onDone: _startOldManTutorial,
        );
      },
    );
  }

  // Inicia a demonstração de captura do Velho com Weedle.
  void _startOldManTutorial() {
    if (!PartyRules.canBattle(state)) {
      triggerBlackout();
      return;
    }
    final m = Maps.isLoaded ? Maps.all[state.mapId] : null;
    state.registerSeen('weedle');
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _scriptBattle = false;
    final battle = Battle(
      playerTeam: state.team,
      enemyTeam: [_newCreature('weedle', 5)],
      state: state,
      battleBg: m?.battleBg ?? _battleBgKey(),
      ruleset: gen1Ruleset,
      battleStyle: battleStyle,
      rng: _rng,
      isOldManTutorial: true,
    );
    _beginBattle(battle);
  }

  // Fala da garota muda após o jogador ganhar a Pokédex.
  void _interactViridianGirl() {
    showDialog([
      state.flags.contains('event_got_pokedex')
          ? Data.string(
              'viridian_girl_after',
              'Quando vou às compras\nem PEWTER, preciso\npegar a trilha da\nFLORESTA DE VIRIDIAN.',
            )
          : Data.string(
              'viridian_girl_before',
              'Ah, Vovô! Não seja\ntão malvado!  É\nque ele ainda não\ntomou o seu café!',
            ),
    ]);
  }

  void _interactViridianGambler() {
    final leaderReturned =
        state.flags.contains('beat:trainer_viridian_gym_2_1') ||
            viridianGymOpen(state.badges);
    showDialog([
      if (leaderReturned)
        Data.string(
          'viridian_gambler_open',
          'O LÍDER do GINÁSIO\nde VIRIDIAN voltou!',
        )
      else ...[
        Data.string(
          'viridian_gambler_closed_1',
          'Esse GINÁSIO Poké-\nMON está sempre\nfechado.',
        ),
        Data.string(
          'viridian_gambler_closed_2',
          'Quem será que pode\nser o seu LÍDER?',
        ),
      ],
    ]);
  }

  void _interactPewterSuperNerd1() {
    showDialog(
      [Data.string('pewter_super_nerd1_q', 'Você já visitou\no MUSEU?')],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i == 0) {
          showDialog([
            Data.string(
              'pewter_super_nerd1_yes',
              'Aqueles fósseis da\nMONTANHA DA LUA\nnão foram\nincríveis?',
            ),
          ]);
          return;
        }
        showDialog([
          Data.string(
            'pewter_super_nerd1_no_1',
            'Sério?\nVocê precisa ir\nde qualquer jeito!',
          ),
          Data.string(
            'pewter_super_nerd1_no_2',
            'É logo ali!\nVocê paga para\nentrar, mas vale\na pena!\nAté mais!',
          ),
        ]);
      },
    );
  }

  void _interactPewterSuperNerd2() {
    showDialog(
      [
        Data.string(
          'pewter_super_nerd2_q',
          'Psssiu!\nSabe o que eu\nestou fazendo?',
        ),
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        showDialog([
          i == 0
              ? Data.string(
                  'pewter_super_nerd2_yes',
                  'Isso mesmo!\nÉ trabalho duro!',
                )
              : Data.string(
                  'pewter_super_nerd2_no',
                  'Estou borrifando\nREPEL para manter\nos POKéMON fora\ndo meu jardim!',
                ),
        ]);
      },
    );
  }

  void _interactPewterYoungster() {
    if (pewterEastOpen(state.badges, state.flags)) {
      showDialog([
        Data.string(
          'pewter_youngster_go',
          'Se você tiver o\nnecessário, vá\nenfrentar o BROCK!',
        ),
      ]);
      return;
    }
    showDialog([
      Data.string(
        'pewter_youngster_follow',
        'Você é um treina-\ndor, certo? BROCK\nestá procurando\npor novos\ndesafiantes!\nMe siga!',
      ),
      Data.string(
        'pewter_youngster_go',
        'Se você tiver o\nnecessário, vá\nenfrentar o BROCK!',
      ),
    ]);
  }

  // Guia de Pewter dá dicas e libera a entrada do ginásio.
  void _interactPewterGymGuide() {
    if (pewterEastOpen(state.badges, state.flags)) {
      showDialog([
        Data.string(
          'pewter_guide_after',
          'Como eu imaginei!\nVocê tem madeira\nde campeão POKéMON!',
        ),
      ]);
      return;
    }
    showDialog(
      [
        Data.string(
          'pewter_guide_pre',
          'Irra! Eu posso ver\nque você tem o\nnecessário para\nse tornar um\nmestre POKéMON!\n\nEu não sou um\ntreinador, mas\nposso te contar\ncomo vencer!\n\nDeixe-me te guiar\naté o topo!',
        ),
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        showDialog([
          i == 0
              ? Data.string(
                  'pewter_guide_yes',
                  'Certo! Vamos\ncomeçar!',
                )
              : Data.string(
                  'pewter_guide_free',
                  'É um serviço\ngrátis! Vamos\ncomeçar!',
                ),
          Data.string(
            'pewter_guide_advice',
            'O 1º POKéMON a\nentrar na batalha\né o do topo da\nLISTA POKéMON!\n\nMudando a ordem\ndos POKéMON, as\nbatalhas podem\nficar mais fáceis!',
          ),
        ]);
      },
    );
  }

  /// Admissão do Museu de Pewter: gatilho das casas (9,4)/(10,4) do 1F.
  void museumTileTrigger() {
    if (state.flags.contains('event_bought_museum_ticket')) return;
    _museumTicketPrompt();
  }

  /// Texto do Cientista 1 conforme a posição do jogador, como no Red:
  /// atrás do balcão explica o ÂMBAR; na frente cobra o ingresso ou lembra
  /// que o passeio pode demorar.
  void museumScientist1Interact(int playerX, int playerY) {
    final behindCounter =
        (playerY == 4 && playerX == 13) || (playerY == 3 && playerX == 12);
    if (behindCounter) {
      showDialog(
        [
          Data.string(
            'museum_amber_q',
            'Você não pode\nentrar pelos fundos!\n\nAh, tudo bem!\nVocê sabe o que é\nÂMBAR?',
          ),
        ],
        choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
        onChoice: (i) {
          showDialog([
            i == 0
                ? Data.string(
                    'museum_amber_lab',
                    'Há um laboratório\nem algum lugar\ntentando reviver\nPOKéMON antigos\ndo ÂMBAR.',
                  )
                : Data.string(
                    'museum_amber_sap',
                    'ÂMBAR é seiva de\nárvore fossilizada.',
                  ),
          ]);
        },
      );
      return;
    }
    if (state.flags.contains('event_bought_museum_ticket')) {
      showDialog([
        Data.string(
          'museum_take_time',
          'Fique à vontade\npara explorar!',
        ),
      ]);
      return;
    }
    if (playerY == 4) {
      _museumTicketPrompt();
      return;
    }
    showDialog([
      Data.string(
        'museum_other_side',
        'Por favor, vá para\no outro lado!',
      ),
    ]);
  }

  void _museumTicketPrompt() {
    showDialog(
      [
        Data.string(
          'museum_ticket_prompt',
          'É ¥50 por um ingresso\nde criança.\n\nQuer entrar?',
        ),
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog(
            [Data.string('museum_come_again', 'Volte sempre!')],
            onDone: () => game?.stepPlayerDown(),
          );
          return;
        }
        if (state.money < 50) {
          showDialog(
            [
              Data.string(
                'museum_no_money',
                'Você não tem\ndinheiro suficiente.',
              ),
              Data.string('museum_come_again', 'Volte sempre!'),
            ],
            onDone: () => game?.stepPlayerDown(),
          );
          return;
        }
        state.spendMoney(50);
        state.flags.add('event_bought_museum_ticket');
        AudioService.instance.sfx('sfx_buy');
        showDialog([
          Data.string('museum_thank_you', 'Certo, ¥50!\nObrigado!'),
        ]);
      },
    );
  }

  void _interactRoute23Guard(String textId) {
    route23CheckBadge(_route23GuardBadges[textId]!);
  }

  /// Recepcionista do Clube do Cabo (single-player): no Red usa
  /// `CableClubNPC`, que não tem texto no mapa. Mantém uma fala curta em vez
  /// de abrir um diálogo vazio.
  void _interactLinkReceptionist() {
    final pages = [
      Data.string(
        'cable_club_welcome',
        'Bem-vindo ao\nCLUBE DO CABO!',
      ),
    ];
    if (!state.flags.contains('event_got_pokedex')) {
      pages.add(
        Data.string(
          'cable_club_preparing',
          'Estamos nos preparando.\nPor favor, aguarde.',
        ),
      );
    } else {
      pages.add(
        Data.string(
          'cable_club_apply',
          'Por favor, inscreva-se\naqui.\n\nAntes de abrir a conexão,\ntemos que salvar o jogo.',
        ),
      );
      pages.add(
        Data.string(
          'cable_club_unavailable',
          'A conexão com o Cabo\nnão está disponível\nagora.',
        ),
      );
    }
    showDialog(pages);
  }

  /// Oponente do Cabo Link (`TEXT_COLOSSEUM_OPPONENT` e
  /// `TEXT_TRADECENTER_OPPONENT`). No Red o diálogo é apenas `!`; os mapas
  /// são de multijogador e no single-player mostram a mesma reação curta.
  void _interactLinkOpponent() {
    showDialog([Data.string('cable_club_opponent', '!')]);
  }

  // Salva o último Centro de Cura como destino de retorno.
  void _rememberLastCenter({int? playerX, int? playerY}) {
    final mapId = state.mapId;
    var x = playerX ?? state.x;
    var y = playerY ?? state.y;
    if (Maps.isLoaded && Maps.all.containsKey(mapId)) {
      final map = Maps.get(mapId);
      if (!BlackoutService.isSafeSpawn(map, x, y)) {
        final spawn = BlackoutService.centerSpawnFor(map);
        if (spawn != null) {
          x = spawn.$1;
          y = spawn.$2;
        }
      }
    }
    state
      ..lastCenterMap = mapId
      ..lastCenterX = x
      ..lastCenterY = y;
  }

  /// Aplica o blackout do Red: metade do dinheiro, reset de campo, cura e
  /// retorno ao último Centro de Cura, com tela preta e mensagem.
  bool triggerBlackout({List<String> extraPages = const []}) {
    if (_blackoutActive) return false;
    _blackoutActive = true;
    final result = BlackoutService.apply(state);
    _syncSafariHud();
    game?.setBlackoutScreen(true);
    if (game != null) {
      game!.teleportImmediate(result.mapId, result.x, result.y);
    }
    AudioService.instance.stopBgm();
    AudioService.instance.sfx('sfx_faint_thud');
    notifyListeners();
    showDialog(
      [
        ...extraPages,
        'Você ficou sem POKéMON aptos...',
        '${state.playerName} apagou!',
        'Você acordou no último Centro de Cura que visitou.',
      ],
      onDone: () {
        _blackoutActive = false;
        game?.setBlackoutScreen(false);
        notifyListeners();
      },
    );
    return true;
  }

  /// Veneno fora de batalha: a cada 4 passos, 1 de dano por envenenado.
  /// Retorna true quando um diálogo/blackout interrompe o passo.
  bool tickOverworldPoison() {
    _poisonSteps++;
    final result = PoisonService.onStep(state, _poisonSteps);
    if (result.anyPoisoned) {
      game?.flashPoison();
      AudioService.instance.sfx('sfx_status_poison', priority: 70);
    }
    final faintPages = [
      for (final name in result.faintedNames) '$name desmaiou!',
    ];
    if (result.blackout) {
      triggerBlackout(extraPages: faintPages);
      return true;
    }
    if (faintPages.isNotEmpty) {
      showDialog(faintPages);
      return true;
    }
    if (result.anyPoisoned) notifyListeners();
    return false;
  }

  // Decide a ação de cada NPC pelo sprite, texto ou papel.
  void interactNpc(NpcDef npc, {int? playerX, int? playerY}) {
    if (npc.properties['originalSprite'] == 'SPRITE_CLIPBOARD') {
      showDialog(const ['...']);
      return;
    }
    final npcTextId = npc.properties['textId']?.toString();
    if (npcTextId == 'TEXT_COLOSSEUM_OPPONENT' ||
        npcTextId == 'TEXT_TRADECENTER_OPPONENT') {
      _interactLinkOpponent();
      return;
    }
    if (npc.properties['originalSprite'] == 'SPRITE_LINK_RECEPTIONIST' &&
        npc.lines.isEmpty) {
      _interactLinkReceptionist();
      return;
    }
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
    if (textId == 'TEXT_NAMERATERSHOUSE_NAME_RATER') {
      _interactNameRater();
      return;
    }
    if (_interactGameCornerNpc(textId)) return;
    if (_interactLavenderStoryNpc(textId)) return;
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
    if (textId == 'TEXT_VERMILIONCITY_SAILOR1') {
      _interactVermilionSailor1(playerX ?? state.x, playerY ?? state.y);
      return;
    }
    if (textId == 'TEXT_VERMILIONCITY_GAMBLER1') {
      _interactVermilionGambler1();
      return;
    }
    if (textId == 'TEXT_VIRIDIANCITY_GIRL') {
      _interactViridianGirl();
      return;
    }
    if (textId == 'TEXT_VIRIDIANCITY_YOUNGSTER2') {
      _interactViridianYoungster2(npc);
      return;
    }
    if (textId == 'TEXT_VIRIDIANCITY_OLD_MAN') {
      _interactViridianOldMan(npc);
      return;
    }
    if (textId == 'TEXT_VIRIDIANCITY_GAMBLER1') {
      _interactViridianGambler();
      return;
    }
    if (textId == 'TEXT_PEWTERCITY_SUPER_NERD1') {
      _interactPewterSuperNerd1();
      return;
    }
    if (textId == 'TEXT_PEWTERCITY_SUPER_NERD2') {
      _interactPewterSuperNerd2();
      return;
    }
    if (textId == 'TEXT_PEWTERCITY_YOUNGSTER') {
      _interactPewterYoungster();
      return;
    }
    if (textId == 'TEXT_PEWTERGYM_GYM_GUIDE') {
      _interactPewterGymGuide();
      return;
    }
    if (textId == 'TEXT_MUSEUM1F_SCIENTIST1') {
      museumScientist1Interact(
        playerX ?? state.x,
        playerY ?? state.y,
      );
      return;
    }
    final trade = Data.tradeForTextId(textId);
    if (trade != null) {
      _interactTrade(trade);
      return;
    }
    final script = _npcScript(npc);
    if (script != null && script.isNotEmpty && Scripts.isLoaded) {
      runScript(script, textId: textId);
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
    switch (npc.role) {
      case NpcRole.nurse:
        showDialog(
          [
            Data.string('nurse_welcome', 'Bem-vindo ao Centro de Cura!'),
            Data.string('nurse_heal_q', 'Deseja curar seus POKéMON?'),
          ],
          choices: [
            Data.string('yes', 'SIM'),
            Data.string('no', 'NÃO'),
          ],
          onChoice: (i) {
            if (i == 0) {
              final wasHurt = state.team.any((c) => c.hp < c.maxHp);
              _rememberLastCenter(playerX: playerX, playerY: playerY);
              state.healAll();
              if (wasHurt && isHealCenterMap(state.mapId) && game != null) {
                game!.startHealMachine();
              } else {
                AudioService.instance.sfx('sfx_heal');
              }
              showDialog([
                Data.string(
                    'nurse_healing', 'OK, vamos precisar delas um instante.'),
                Data.string('nurse_done', 'Seus POKéMON estão em ótima forma!'),
                Data.string('nurse_bye', 'Esperamos ver você de novo!'),
              ]);
            } else {
              showDialog([Data.string('nurse_decline', 'Até logo!')]);
            }
          },
        );
      case NpcRole.prof:
        showDialog(npc.lines.isEmpty ? const ['...'] : npc.lines);
      case NpcRole.trainer:
        if (state.flags.contains('beat:${npc.trainerId ?? npc.id}')) {
          final trainer =
              npc.trainerId == null ? null : Data.trainers[npc.trainerId!];
          final after = _trainerDialogLines(npc, trainer, after: true);
          showDialog(after.isEmpty ? const ['...'] : after);
        } else if (npc.trainerId != null) {
          startTrainer(npc);
        }
      case NpcRole.talk:
      case NpcRole.pokeball:
        showDialog(npc.lines.isEmpty ? const ['...'] : npc.lines);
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

  // ------------------------------------------------------------ Name Rater
  // Avaliador pergunta se quer avaliar apelidos da equipe.
  void _interactNameRater() {
    showDialog(
      [
        Data.string(
          'name_rater_want',
          'Olá, olá!\nEu sou o AVALIADOR\nDE APELIDOS!\n\nQuer que eu avalie\nos apelidos dos\nseus POKéMON?',
        ),
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          _nameRaterFarewell();
          return;
        }
        if (state.team.isEmpty) {
          showDialog([
            Data.string(
              'name_rater_which',
              'Qual POKéMON\ndeve ser avaliado?',
            ),
            Data.string(
              'name_rater_bye',
              'Certo! Volte\nquando quiser!',
            ),
          ]);
          return;
        }
        showDialog(
          [
            Data.string(
              'name_rater_which',
              'Qual POKéMON\ndeve ser avaliado?',
            ),
          ],
          onDone: _openNameRaterPicker,
        );
      },
    );
  }

  void _nameRaterFarewell() {
    showDialog([
      Data.string(
        'name_rater_bye',
        'Certo! Volte\nquando quiser!',
      ),
    ]);
  }

  // Abre o seletor de criaturas para avaliação de apelidos.
  void _openNameRaterPicker() {
    if (state.team.isEmpty) {
      _nameRaterFarewell();
      return;
    }
    nameRaterRenameIndex = null;
    screens.push(AppScreen.nameRater);
    game?.overlays.add('name_rater');
    notifyListeners();
  }

  void _dismissNameRater() {
    nameRaterRenameIndex = null;
    game?.overlays.remove('name_rater');
    if (screens.top == AppScreen.nameRater) screens.pop();
  }

  void cancelNameRater() {
    _dismissNameRater();
    notifyListeners();
    _nameRaterFarewell();
  }

  // Avalia o apelido da criatura e oferece troca se possível.
  void selectNameRaterMon(int index) {
    if (index < 0 || index >= state.team.length) {
      cancelNameRater();
      return;
    }
    final mon = state.team[index];
    final monName = mon.name;
    _dismissNameRater();
    notifyListeners();
    if (!mon.isOriginalTrainer(state.playerName, state.trainerId)) {
      showDialog([
        Data.format(
          'name_rater_impeccable',
          {'name': monName},
          '$monName, é esse?\nQue nome\nrealmente\nimpecável!\n\nCuide bem de\n$monName!',
        ),
      ]);
      return;
    }
    showDialog(
      [
        Data.format(
          'name_rater_decent',
          {'name': monName},
          '$monName, é esse?\nQue apelido\ndecente!\n\nQuer que eu dê\num nome melhor?\n\nO que acha?',
        ),
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          _nameRaterFarewell();
          return;
        }
        showDialog(
          [
            Data.string(
              'name_rater_what_name',
              'Certo! Qual deve\nser o novo nome?',
            ),
          ],
          onDone: () {
            nameRaterRenameIndex = index;
            screens.push(AppScreen.nameRater);
            game?.overlays.add('name_rater');
            notifyListeners();
          },
        );
      },
    );
  }

  // Aplica o novo apelido e confirma ao jogador.
  void submitNameRaterName(String rawName) {
    final index = nameRaterRenameIndex;
    if (index == null || index < 0 || index >= state.team.length) {
      _dismissNameRater();
      notifyListeners();
      return;
    }
    final newName = rawName.trim();
    if (newName.isEmpty) return;
    state.team[index].nickname = newName;
    _dismissNameRater();
    notifyListeners();
    showDialog([
      Data.format(
        'name_rater_renamed',
        {'name': newName},
        'OK! Este POKéMON\nfoi renomeado\npara $newName!\n\nQue nome melhor\nque o anterior!',
      ),
    ]);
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
          ..nickname = trade.nickname
          ..otName = '<TRAINER>'
          ..otId = _rng.nextInt(65536);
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
  // Encaminha cada personagem do Cassino para sua ação.
  bool _interactGameCornerNpc(String? textId) {
    switch (textId) {
      case 'TEXT_GAMECORNER_CLERK1':
        _interactGameCornerClerk1();
        return true;
      case 'TEXT_GAMECORNER_FISHING_GURU':
        _interactGameCornerGift(
          flag: 'event_got_10_coins',
          amount: 10,
          promptKey: 'game_corner_guru_play',
          receivedKey: 'game_corner_guru_received',
          alreadyKey: 'game_corner_guru_already',
          fullKey: 'game_corner_guru_no_room',
        );
        return true;
      case 'TEXT_GAMECORNER_CLERK2':
        _interactGameCornerGift(
          flag: 'event_got_20_coins_2',
          amount: 20,
          promptKey: 'game_corner_clerk2_want',
          receivedKey: 'game_corner_clerk2_received',
          alreadyKey: 'game_corner_clerk2_already',
          fullKey: 'game_corner_clerk2_no_room',
        );
        return true;
      case 'TEXT_GAMECORNER_GENTLEMAN':
        _interactGameCornerGift(
          flag: 'event_got_20_coins',
          amount: 20,
          promptKey: 'game_corner_gentleman_offer',
          receivedKey: 'game_corner_gentleman_received',
          alreadyKey: 'game_corner_gentleman_already',
          fullKey: 'game_corner_gentleman_no_room',
        );
        return true;
      case 'TEXT_GAMECORNER_GYM_GUIDE':
        showDialog([
          state.hasBadge(4)
              ? Data.string(
                  'game_corner_gym_guide_after',
                  'Eles oferecem\nPOKéMON raros\nque podem ser\ntrocados pelas\nsuas fichas.\n\nMas eu nunca\npareço ganhar!',
                )
              : Data.string(
                  'game_corner_gym_guide_before',
                  'Ei!\n\nVocê tem coisas\nmelhores para\nfazer, campeão\nem treinamento!\n\nA LÍDER DO GINÁSIO\nda CIDADE CÉLADON\nse chama ERIKA!\nEla usa Pokémon\ndo tipo planta!\n\nEla pode parecer\ninofensiva, mas\nnão se engane!',
                ),
        ]);
        return true;
      default:
        return false;
    }
  }

  // Vende fichas verificando dinheiro e porta-fichas.
  void _interactGameCornerClerk1() {
    showDialog(
      [
        Data.string(
          'game_corner_clerk1_welcome',
          'Bem-vindo ao\nCASINO ROCKET!\n\nEstá precisando de\nalgumas fichas?\n\nCustam ¥1000 cada\n50 fichas. Vai\nquerer algumas?',
        ),
      ],
      choices: [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')],
      onChoice: (i) {
        if (i != 0) {
          showDialog([
            Data.string(
              'game_corner_clerk1_decline',
              'Não? Volte para\njogar quando\nquiser!',
            ),
          ]);
          return;
        }
        if (!state.hasCoinCase) {
          showDialog([
            Data.string(
              'game_corner_no_case',
              'Você não tem\numa PORTA-FICHAS!',
            ),
          ]);
          return;
        }
        if (state.coins >= 9990) {
          showDialog([
            Data.string(
              'game_corner_clerk1_case_full',
              'Opa! Sua PORTA-\nFICHAS está cheia.',
            ),
          ]);
          return;
        }
        if (!state.spendMoney(1000)) {
          showDialog([
            Data.string(
              'game_corner_clerk1_cannot_afford',
              'Você não tem\ndinheiro para\nas fichas!',
            ),
          ]);
          return;
        }
        state.addCoins(50);
        showDialog([
          Data.string(
            'game_corner_clerk1_thanks',
            'Obrigado! Aqui\nestão suas 50\nfichas!',
          ),
        ]);
      },
    );
  }

  // Entrega fichas de prêmio uma vez, verificando limites.
  void _interactGameCornerGift({
    required String flag,
    required int amount,
    required String promptKey,
    required String receivedKey,
    required String alreadyKey,
    required String fullKey,
  }) {
    if (state.flags.contains(flag)) {
      showDialog([Data.string(alreadyKey)]);
      return;
    }
    showDialog(
      [Data.string(promptKey)],
      onDone: () {
        if (!state.hasCoinCase) {
          showDialog([
            Data.string(
              'game_corner_no_case',
              'Você não tem\numa PORTA-FICHAS!',
            ),
          ]);
          return;
        }
        if (state.coins >= 9990) {
          showDialog([Data.string(fullKey)]);
          return;
        }
        state.flags.add(flag);
        state.addCoins(amount);
        AudioService.instance.sfx('sfx_item');
        showDialog([Data.string(receivedKey)]);
      },
    );
  }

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
  // Sorteia criatura selvagem respeitando tabela e repelente.
  void startWild(
    MapDef m, {
    String? tableId,
    EncounterMethod method = EncounterMethod.grass,
  }) {
    if (encounterPending) return;
    if (!PartyRules.canBattle(state)) {
      triggerBlackout();
      return;
    }
    final encounters = Data.encounters;
    final forced = tableId == null ? null : encounters[tableId];
    final methodId = encounterTableIdFor(m, method);
    final table = forced ?? encounters[methodId ?? m.encounterId ?? m.id];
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
    _launchWildBattle(m, species, level);
  }

  // Prepara a batalha selvagem e toca a transição de encontro.
  void _launchWildBattle(MapDef m, String species, int level) {
    if (!PartyRules.canBattle(state)) {
      triggerBlackout();
      return;
    }
    state.registerSeen(species);
    _battleNpc = null;
    _battleTrainerId = null;
    _battleStaticFlag = null;
    _scriptBattle = false;
    final enemy = _newCreature(species, level);
    final battle = Battle(
      playerTeam: state.team,
      enemyTeam: [enemy],
      state: state,
      battleBg: m.battleBg,
      ruleset: gen1Ruleset,
      battleStyle: battleStyle,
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
      kind: encounterKindForWild(m.battleBg),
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
          _launchWildBattle(m, species, level);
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

  // Escolhe falas de antes ou depois da batalha.
  List<String> _trainerDialogLines(
    NpcDef npc,
    TrainerDef? trainer, {
    required bool after,
  }) {
    final primary = after
        ? (trainer?.afterLines ?? const <String>[])
        : (trainer?.lines ?? const <String>[]);
    if (primary.isNotEmpty) return primary;
    return after ? npc.afterLines : npc.lines;
  }

  // Inicia diálogo e batalha de treinador, ou seu script.
  void startTrainer(NpcDef npc) {
    if (!PartyRules.canBattle(state)) {
      triggerBlackout();
      return;
    }
    final script = _npcScript(npc);
    if (script != null && script.isNotEmpty && Scripts.isLoaded) {
      runScript(script, textId: npc.properties['textId']?.toString());
      return;
    }
    final trainerId = npc.trainerId;
    if (trainerId == null) {
      showDialog(npc.lines.isEmpty ? const ['...'] : npc.lines);
      return;
    }
    final trainer = Data.trainers[trainerId];
    if (trainer == null) {
      showDialog(npc.lines.isEmpty ? const ['...'] : npc.lines);
      return;
    }
    _battleNpc = npc;
    _battleTrainerId = trainerId;
    _scriptBattle = false;
    _registerTrainerSeen(trainer);
    final lines = _trainerDialogLines(npc, trainer, after: false);
    if (lines.isEmpty) {
      unawaited(_startTrainerTransition(trainerId, trainer));
      return;
    }
    showDialog(lines, onDone: () {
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
        final battle = Battle(
          playerTeam: state.team,
          enemyTeam: [_newCreature('snorlax', 30)],
          state: state,
          battleBg: m?.battleBg ?? _battleBgKey(),
          ruleset: gen1Ruleset,
          battleStyle: battleStyle,
          rng: _rng,
        );
        _beginBattle(battle);
      },
    );
  }

  // Fantasma exige Silfoscópio; depois parte em paz.
  void _interactGhostMarowak(NpcDef npc) {
    final flag = 'static:${npc.id}';
    if (state.flags.contains(flag)) {
      const textId = 'TEXT_POKEMONTOWER6F_MAROWAK_DEPARTED';
      final script = Scripts.scriptForTextId(textId);
      if (script != null && Scripts.isLoaded) {
        unawaited(runScript(script, textId: textId));
        return;
      }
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

  /// Encontro estático (ex.: lendários e Voltorb disfarçados do Red).
  void startStatic(NpcDef npc) {
    if (!PartyRules.canBattle(state)) {
      triggerBlackout();
      return;
    }
    final species = npc.properties['staticSpecies']?.toString();
    if (species == null || species.isEmpty) return;
    final staticFlag = 'static:${npc.id}';
    final rawEventFlag = npc.properties['eventFlag']?.toString();
    final flag = rawEventFlag != null && rawEventFlag.isNotEmpty
        ? rawEventFlag
        : staticFlag;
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
    final b = Battle(
      playerTeam: state.team,
      enemyTeam: [_newCreature(species, level)],
      state: state,
      battleBg: m?.battleBg ?? _battleBgKey(),
      ruleset: gen1Ruleset,
      battleStyle: battleStyle,
      rng: _rng,
    );
    if (npc.lines.isEmpty) {
      _beginBattle(b);
    } else {
      showDialog(npc.lines, onDone: () => _beginBattle(b));
    }
  }

  // Escolhe o fundo de batalha do mapa atual.
  String _battleBgKey() {
    if (!Maps.isLoaded) return 'grass';
    return Maps.all[state.mapId]?.battleBg ?? 'grass';
  }

  // Registra na Pokédex as espécies do treinador visto.
  void _registerTrainerSeen(TrainerDef trainer) {
    for (final mon in _teamForTrainer(trainer)) {
      state.registerSeen(_resolveTrainerSpecies(mon.species));
    }
  }

  // Abre a tela de batalha, toca música e registra overlay.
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

  // Escolhe música de batalha conforme tipo e líder.
  String _battleBgm(Battle b) {
    if (!b.isTrainer) {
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

  // Marca encontro estático como vencido e esconde o NPC.
  void _markStaticCleared(NpcDef? npc, String flag) {
    state.flags.add(flag);
    if (npc == null) return;
    state.flags.add('static:${npc.id}');
    final eventFlag = npc.properties['eventFlag']?.toString();
    if (eventFlag != null && eventFlag.isNotEmpty) state.flags.add(eventFlag);
    final textId = npc.properties['textId']?.toString();
    if (textId == 'TEXT_ROUTE12_SNORLAX') {
      state.flags.add('event_beat_route12_snorlax');
    } else if (textId == 'TEXT_ROUTE16_SNORLAX') {
      state.flags.add('event_beat_route16_snorlax');
    }
    game?.hideNpc(npc.id);
  }

  // Trata vitória, captura, derrota ou fuga e resultados.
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
      if (r == BattleResult.lose &&
          !BlackoutService.isIntroRivalException(
            mapId: state.mapId,
            trainerId: trainerId,
          )) {
        triggerBlackout();
      }
      if (completer != null && !completer.isCompleted) completer.complete(r);
      return;
    }

    switch (r) {
      case BattleResult.caught:
        final c = b.isOldManTutorial ? null : b.captured;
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
              trainer.strongestLevelFor(_playerStarter) * trainer.moneyBonus +
                  badgePrize;
          state.addMoney(prize);
          AudioService.instance.sfx('sfx_coin');
          final after = npc == null
              ? const <String>[]
              : _trainerDialogLines(npc, trainer, after: true);
          if (trainerId == 'champion' || trainer.trainerClass == 'rival3') {
            finishLeague();
          } else if (!scripted && after.isNotEmpty) {
            showDialog([
              'Você recebeu ¥$prize!',
              if (badgePrize > 0) 'Insígnia conquistada! +¥$badgePrize',
              if (tmMessage != null) tmMessage,
              ...after,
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
        if (BlackoutService.isIntroRivalException(
          mapId: state.mapId,
          trainerId: trainerId,
        )) {
          showDialog([
            '${state.rivalName}: Hunf!\nSou forte ou não sou?',
          ]);
        } else {
          triggerBlackout();
        }
      case BattleResult.run:
        AudioService.instance.playMap(state.mapId);
        if (b.isSafari && state.safariBalls <= 0) _safariGameOver();
    }

    if (b.isOldManTutorial) {
      showDialog([
        Data.string(
          'viridian_old_man_after_demo',
          'Primeiro, você precisa\nenfraquecer o POKéMON\nalvo.',
        ),
      ]);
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
    final target = BlackoutService.safeCenter(state);
    game?.teleport(target.$1, target.$2, target.$3);
    AudioService.instance.sfx('sfx_save');
    AudioService.instance.playMap(target.$1);
    return true;
  }

  /// Doce Raro: sobe um nível fora da batalha e consome só quando aplica.
  String useRareCandyOutside(Creature creature) {
    final result = RareCandyLogic.apply(creature);
    if (result.raised) state.useItem('rare_candy');
    return result.message;
  }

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
      ..add('ending')
      ..add('event_beat_champion_rival');
    state.hallOfFame.add(_hallEntry());
    if (_leagueEndingStarted) return;
    if (_scriptRunning) {
      _leagueEndingPending = true;
      return;
    }
    _startLeagueEnding();
  }

  // Mostra script ou diálogo final após vencer o Campeão.
  void _startLeagueEnding() {
    if (_leagueEndingStarted) return;
    _leagueEndingStarted = true;
    const id = 'gen1_championsroomoakcongratulatesplayertext';
    if (Scripts.isLoaded && Scripts.engine.get(id) != null) {
      unawaited(_playLeagueEndingScript(id));
      return;
    }
    showDialog(
      [
        'Você venceu o Campeão da Liga GPMON!',
        'Uma nova lenda nasce hoje.',
      ],
      onDone: openEnding,
    );
  }

  // Executa o script final da Liga e abre o encerramento.
  Future<void> _playLeagueEndingScript(String id) async {
    final ok = await _runScriptInternal(id);
    if (ok) openEnding();
  }

  // Monta o registro do Hall da Fama com data e equipe.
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

  // Abre o Hall da Fama com a música final.
  void openEnding() {
    endingOpen = true;
    screens.push(AppScreen.hallOfFame);
    game?.overlays.add('ending');
    AudioService.instance.playBgm('bgm_hall_of_fame', force: true);
    notifyListeners();
  }

  // Avança para os créditos a partir do Hall da Fama.
  void showCredits() {
    if (screens.top == AppScreen.hallOfFame) screens.push(AppScreen.credits);
    AudioService.instance.playJingle('jingle_credits');
    notifyListeners();
  }

  // Volta para o Hall da Fama e retoma sua música.
  void showHall() {
    if (screens.top == AppScreen.credits) screens.pop();
    AudioService.instance.playBgm('bgm_hall_of_fame', force: true);
    notifyListeners();
  }

  // Fecha Hall da Fama e créditos, opcionalmente indo ao título.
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
  // Abre o menu de pausa quando não há modal.
  void openPause() {
    if (modal || game == null) return;
    screens.push(AppScreen.menu);
    game!.overlays.add('pause');
    notifyListeners();
  }

  // Fecha o menu de pausa e seu overlay.
  void closePause() {
    game?.overlays.remove('pause');
    if (screens.top == AppScreen.menu) screens.pop();
    notifyListeners();
  }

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

  // Converte o status da criatura para o texto usado.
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
