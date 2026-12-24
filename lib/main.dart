import 'dart:async';
import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/audio.dart';
import 'game/audio/audio_manifest.dart';
import 'game/app_state.dart';
import 'game/controller.dart';
import 'game/crash_log.dart';
import 'game/data.dart';
import 'game/haptics.dart';
import 'game/input.dart';
import 'game/maps.dart';
import 'game/models.dart';
import 'game/options.dart';
import 'game/preload.dart';
import 'game/save_storage.dart';
import 'game/script/scripts.dart';
import 'game/world_game.dart';
import 'ui/back_handler.dart';
import 'ui/battle_overlay.dart';
import 'ui/boot_splash.dart';
import 'ui/crash_screen.dart';
import 'ui/dex_overlay.dart';
import 'ui/dialog_overlay.dart';
import 'ui/ending_overlay.dart';
import 'ui/pause_overlay.dart';
import 'ui/pc_overlay.dart';
import 'ui/shop_overlay.dart';
import 'ui/slots_overlay.dart';
import 'ui/fx/atlas.dart';
import 'ui/fx/fx_layer.dart';
import 'ui/fx/gen1_battle_anim.dart';
import 'ui/fx/move_anims.dart';
import 'ui/fx/palette.dart';
import 'ui/fx/red_font.dart';
import 'ui/map_banner_overlay.dart';
import 'ui/name_rater_overlay.dart';
import 'ui/new_game_intro.dart';
import 'ui/safe_overlay.dart';
import 'ui/starter_dex_overlay.dart';
import 'ui/test_panel_overlay.dart';
import 'ui/title_screen.dart';
import 'ui/safari_hud.dart';
import 'ui/touch_controls.dart';

// Ponto de entrada: captura erros e inicia o aplicativo.
Future<void> main() async {
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      installCrashHandlers();
      SafeOverlay.installErrorBuilder();
      await _boot();
    },
    (error, stack) {
      unawaited(CrashLog.record(error, stack));
      CrashLog.onRecoverError?.call();
    },
  );
}

// Registra erros globais do Flutter no log de falhas.
void installCrashHandlers() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    unawaited(CrashLog.record(details.exception, details.stack));
    CrashLog.onRecoverError?.call();
    previous?.call(details);
  };
}

// Carrega dados, mapas, scripts e recursos antes da tela.
Future<void> _boot() async {
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
  ));
  try {
    await Data.load();
    await Maps.load();
    await Scripts.load();
    await FxAtlas.load();
    await RedFont.load();
    final audioManifest = await AudioManifest.load();
    await MoveAnims.load(knownSfx: audioManifest.entries.keys.toSet());
    await Gen1BattleAnims.load();
    try {
      SaveService.storage = await FileSaveStorage.create();
    } catch (_) {
      SaveService.storage = SharedPreferencesSaveStorage();
    }
  } catch (e, stack) {
    unawaited(CrashLog.record(e, stack));
    runApp(CrashApp(message: 'Falha ao carregar os dados do jogo:\n\n$e'));
    return;
  }
  runApp(const GpmonApp());
}

// Aplicativo raiz com tema escuro e fonte pixelada.
class GpmonApp extends StatelessWidget {
  const GpmonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GPMON',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'PixelifySans',
      ),
      home: const Shell(),
    );
  }
}

// Tela principal que controla jogo, menus e overlays.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  final GameController ctrl = GameController();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_startup()));
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    CrashLog.onRecoverError = _recoverFromError;
  }

  void _recoverFromError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ctrl.recoverFromError();
    });
  }

  Future<void> _startup() async {
    try {
      await ctrl.init();
      if (!mounted) return;
      await GamePreloader.preload(context);
    } catch (e, stack) {
      unawaited(CrashLog.record(e, stack));
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    AudioService.instance.onLifecycleChanged(state);
    if (state != AppLifecycleState.resumed) {
      // Minimizar/trocar de app não pode deixar direção presa no menu/mundo.
      ctrl.input.clearHeld();
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(ctrl.autosave());
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    WidgetsBinding.instance.removeObserver(this);
    if (CrashLog.onRecoverError == _recoverFromError) {
      CrashLog.onRecoverError = null;
    }
    ctrl.dispose();
    super.dispose();
  }

  Btn? _map(LogicalKeyboardKey k) => ctrl.keyBindings.buttonFor(k);

  bool _onKey(KeyEvent e) {
    if (ctrl.textEntryActive) return false;
    if (ctrl.capturingKey) return true;
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.keyM &&
        ctrl.keyBindings.buttonFor(e.logicalKey) == null) {
      ctrl.toggleMute();
      return true;
    }
    final b = _map(e.logicalKey);
    if (b == null) return false;
    if (e is KeyDownEvent) {
      ctrl.input.down(b);
    } else if (e is KeyRepeatEvent) {
      // O InputRouter gera a repetição do D-Pad nos menus.
      return true;
    } else if (e is KeyUpEvent) {
      ctrl.input.up(b);
    }
    return true;
  }

  // Mundo do jogo com telas sobrepostas por overlay.
  Widget _screen() {
    // Menus e telas de interface respeitam notch e barra de gestos; o mundo
    // continua desenhando em tela cheia (immersive).
    Widget safe(Widget child) => SafeArea(child: child);
    Widget overlay(Widget child, {bool safeArea = true}) =>
        RepaintBoundary(child: safeArea ? safe(child) : child);
    if (!ctrl.inGame || ctrl.game == null) {
      if (ctrl.screens.top == AppScreen.newGameIntro) {
        return safe(NewGameIntro(key: const ValueKey('new_game'), ctrl: ctrl));
      }
      return safe(TitleScreen(key: const ValueKey('title'), ctrl: ctrl));
    }
    final game = ctrl.game!;
    final world = RepaintBoundary(
      child: GameWidget<RpgGame>(
        key: ObjectKey(game),
        game: game,
        overlayBuilderMap: {
          'dialog': (context, g) {
            final d = ctrl.dialog;
            if (d == null) return const SizedBox.shrink();
            return overlay(SafeOverlay(
                label: 'dialog',
                child: DialogOverlay(key: ObjectKey(d), ctrl: ctrl, req: d)));
          },
          'battle': (context, g) {
            final bt = ctrl.battle;
            if (bt == null) return const SizedBox.shrink();
            return overlay(
                SafeOverlay(
                    label: 'battle',
                    child: BattleOverlay(
                        key: ObjectKey(bt), ctrl: ctrl, battle: bt)),
                safeArea: false);
          },
          'pause': (context, g) => overlay(
              SafeOverlay(label: 'pause', child: PauseOverlay(ctrl: ctrl))),
          'slots': (context, g) => overlay(
              SafeOverlay(label: 'slots', child: SlotsOverlay(ctrl: ctrl))),
          'shop': (context, g) {
            final shop = ctrl.activeShop;
            if (shop == null) return const SizedBox.shrink();
            return overlay(SafeOverlay(
                label: 'shop',
                child:
                    ShopOverlay(key: ObjectKey(shop), ctrl: ctrl, shop: shop)));
          },
          'dex': (context, g) => overlay(SafeOverlay(
              label: 'dex',
              child: DexOverlay(
                key: ObjectKey(ctrl.dexInitialSpecies ?? 'dex'),
                ctrl: ctrl,
                initialSpecies: ctrl.dexInitialSpecies,
              ))),
          'starter_dex': (context, g) {
            final species = ctrl.starterDexSpecies;
            if (species == null) return const SizedBox.shrink();
            return overlay(SafeOverlay(
              label: 'starter_dex',
              child: StarterDexOverlay(
                key: ObjectKey(species),
                ctrl: ctrl,
                species: species,
              ),
            ));
          },
          'test_panel': (context, g) => overlay(SafeOverlay(
              label: 'test_panel', child: TestPanelOverlay(ctrl: ctrl))),
          'pc': (context, g) =>
              overlay(SafeOverlay(label: 'pc', child: PcOverlay(ctrl: ctrl))),
          'ending': (context, g) => overlay(
              SafeOverlay(label: 'ending', child: EndingOverlay(ctrl: ctrl))),
          'name_rater': (context, g) => overlay(SafeOverlay(
              label: 'name_rater', child: NameRaterOverlay(ctrl: ctrl))),
          'safari_hud': (context, g) => overlay(SafeOverlay(
              label: 'safari_hud', child: SafariHudOverlay(ctrl: ctrl))),
        },
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        world,
        MapBannerOverlay(key: const ValueKey('map_banner'), ctrl: ctrl),
      ],
    );
  }

  void _handleBack() {
    // Voltar = B: no mundo abre a pausa; em menus volta um nível; no título o
    // próprio TitleScreen pede confirmação para sair.
    ctrl.input.down(Btn.b);
    ctrl.input.up(Btn.b);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const BootSplash();
    return BackHandler(
      onBack: _handleBack,
      child: Scaffold(
        backgroundColor: const Color(0xFF071120),
        body: ListenableBuilder(
          listenable: ctrl,
          builder: (context, _) {
            final gameScreen = ClipRect(
              child: Builder(
                builder: (context) => ColoredBox(
                  color: PaletteService.colorOf(context, Colors.black),
                  child: _screen(),
                ),
              ),
            );
            final screen = ctrl.inGame
                ? SizedBox.expand(child: gameScreen)
                : AspectRatio(aspectRatio: 160 / 144, child: gameScreen);
            final fixedViewport =
                ctrl.inGame && ctrl.screenMode != screenModeWide;
            Widget playArea(Widget child) => fixedViewport
                ? _IntegerScaledGame(child: child)
                : Center(child: child);
            final content = LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth, h = box.maxHeight;
              if (!ctrl.touchControls) return playArea(screen);
              if (w > h) {
                final side = (w - h * 10 / 9) / 2;
                final pad = side.clamp(110.0, 220.0);
                return Row(children: [
                  SizedBox(
                      width: pad,
                      child: SafeArea(
                        right: false,
                        child: Center(
                            child: DPad(input: ctrl.input, size: pad * 0.85)),
                      )),
                  Expanded(child: playArea(screen)),
                  SizedBox(
                      width: pad,
                      child: SafeArea(
                        left: false,
                        child: Center(
                            child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ActionButtons(input: ctrl.input, size: pad * 0.85),
                            const SizedBox(height: 10),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: StartSelect(
                                  input: ctrl.input,
                                  height: (pad * 0.13).clamp(16.0, 26.0)),
                            ),
                          ],
                        )),
                      )),
                ]);
              }
              final deckH = min((h * 0.40).clamp(240.0, 420.0), h * 0.55);
              return Column(children: [
                Expanded(child: playArea(screen)),
                SizedBox(
                  height: deckH,
                  child: _MobileDeckBackground(
                    child: MobileDeck(input: ctrl.input),
                  ),
                ),
              ]);
            });
            final mode =
                ctrl.colorMode == 'gb' ? PaletteMode.gb : PaletteMode.sgb;
            FxLayerController.reduceFlashes = ctrl.reduceFlashes;
            Haptics.enabled = ctrl.vibration;
            final baseScaler = MediaQuery.textScalerOf(context);
            final scaled = MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(baseScaler.scale(ctrl.textScale)),
              ),
              child: content,
            );
            return PaletteService.apply(
              mode,
              scaled,
              highContrast: ctrl.highContrast,
            );
          },
        ),
      ),
    );
  }
}

// Escala o jogo em pixels inteiros para manter nitidez.
class _IntegerScaledGame extends StatelessWidget {
  final Widget child;

  const _IntegerScaledGame({required this.child});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(builder: (context, box) {
      final maxW = box.maxWidth * dpr;
      final maxH = box.maxHeight * dpr;
      final scalePx = min(maxW / screenLogicalWidth, maxH / screenLogicalHeight)
          .floor()
          .clamp(1, 1000);
      final w = screenLogicalWidth * scalePx / dpr;
      final h = screenLogicalHeight * scalePx / dpr;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              PaletteService.colorOf(context, const Color(0xFF0E2038)),
              PaletteService.colorOf(context, const Color(0xFF071120)),
            ],
          ),
        ),
        child: Center(
          child: Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              border: Border.all(
                color: PaletteService.colorOf(context, const Color(0xFF274A6D)),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: PaletteService.colorOf(
                    context,
                    const Color(0x66000000),
                  ),
                  blurRadius: 6,
                ),
              ],
            ),
            child: child,
          ),
        ),
      );
    });
  }
}

// Fundo do painel de controles touch na tela vertical.
class _MobileDeckBackground extends StatelessWidget {
  final Widget child;
  const _MobileDeckBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            PaletteService.colorOf(context, const Color(0xFF0C1C33)),
            PaletteService.colorOf(context, const Color(0xFF071120)),
          ],
        ),
        border: Border(
          top: BorderSide(
            color: PaletteService.colorOf(context, const Color(0xFF24425F)),
            width: 1,
          ),
        ),
      ),
      child: child,
    );
  }
}
