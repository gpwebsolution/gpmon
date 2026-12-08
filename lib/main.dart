import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/audio.dart';
import 'game/audio/audio_manifest.dart';
import 'game/controller.dart';
import 'game/data.dart';
import 'game/input.dart';
import 'game/maps.dart';
import 'game/models.dart';
import 'game/options.dart';
import 'game/save_storage.dart';
import 'game/script/scripts.dart';
import 'game/world_game.dart';
import 'ui/battle_overlay.dart';
import 'ui/dex_overlay.dart';
import 'ui/dialog_overlay.dart';
import 'ui/ending_overlay.dart';
import 'ui/pause_overlay.dart';
import 'ui/pc_overlay.dart';
import 'ui/shop_overlay.dart';
import 'ui/fx/atlas.dart';
import 'ui/fx/fx_layer.dart';
import 'ui/fx/hud.dart';
import 'ui/fx/move_anims.dart';
import 'ui/fx/palette.dart';
import 'ui/title_screen.dart';
import 'ui/tutorial_hint.dart';
import 'ui/touch_controls.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
    await PixelFont.load();
    final audioManifest = await AudioManifest.load();
    await MoveAnims.load(knownSfx: audioManifest.entries.keys.toSet());
    try {
      SaveService.storage = await FileSaveStorage.create();
    } catch (_) {
      SaveService.storage = SharedPreferencesSaveStorage();
    }
  } catch (e) {
    runApp(DataErrorApp(message: e.toString()));
    return;
  }
  runApp(const GpmonApp());
}

class DataErrorApp extends StatelessWidget {
  final String message;
  const DataErrorApp({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF071120),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Falha ao carregar os dados do jogo:\n\n$message',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ),
      ),
    );
  }
}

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

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  final GameController ctrl = GameController();

  @override
  void initState() {
    super.initState();
    ctrl.init();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    AudioService.instance.onLifecycleChanged(state);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    WidgetsBinding.instance.removeObserver(this);
    ctrl.dispose();
    super.dispose();
  }

  Btn? _map(LogicalKeyboardKey k) => ctrl.keyBindings.buttonFor(k);

  bool _onKey(KeyEvent e) {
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

  Widget _screen() {
    if (!ctrl.inGame || ctrl.game == null) {
      return TitleScreen(key: const ValueKey('title'), ctrl: ctrl);
    }
    final game = ctrl.game!;
    return GameWidget<RpgGame>(
      key: ObjectKey(game),
      game: game,
      overlayBuilderMap: {
        'dialog': (context, g) {
          final d = ctrl.dialog;
          if (d == null) return const SizedBox.shrink();
          return DialogOverlay(key: ObjectKey(d), ctrl: ctrl, req: d);
        },
        'battle': (context, g) {
          final bt = ctrl.battle;
          if (bt == null) return const SizedBox.shrink();
          return BattleOverlay(key: ObjectKey(bt), ctrl: ctrl, battle: bt);
        },
        'pause': (context, g) => PauseOverlay(ctrl: ctrl),
        'shop': (context, g) {
          final shop = ctrl.activeShop;
          if (shop == null) return const SizedBox.shrink();
          return ShopOverlay(key: ObjectKey(shop), ctrl: ctrl, shop: shop);
        },
        'dex': (context, g) => DexOverlay(ctrl: ctrl),
        'pc': (context, g) => PcOverlay(ctrl: ctrl),
        'ending': (context, g) => EndingOverlay(ctrl: ctrl),
        'hint': (context, g) => TutorialHintOverlay(ctrl: ctrl),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071120),
      body: ListenableBuilder(
        listenable: ctrl,
        builder: (context, _) {
          final gameScreen = ClipRect(
              child: ColoredBox(color: Colors.black, child: _screen()));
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
                    child: Center(
                        child: DPad(input: ctrl.input, size: pad * 0.85))),
                Expanded(child: playArea(screen)),
                SizedBox(
                    width: pad,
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
                    ))),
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
              ctrl.colorMode == 'gb' ? PaletteMode.gb : PaletteMode.gbc;
          FxLayerController.reduceFlashes = ctrl.reduceFlashes;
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
    );
  }
}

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
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0E2038), Color(0xFF071120)],
          ),
        ),
        child: Center(
          child: Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF274A6D), width: 1),
              boxShadow: const [
                BoxShadow(color: Color(0x66000000), blurRadius: 6),
              ],
            ),
            child: child,
          ),
        ),
      );
    });
  }
}

class _MobileDeckBackground extends StatelessWidget {
  final Widget child;
  const _MobileDeckBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C1C33), Color(0xFF071120)],
        ),
        border: Border(top: BorderSide(color: Color(0xFF24425F), width: 1)),
      ),
      child: child,
    );
  }
}
