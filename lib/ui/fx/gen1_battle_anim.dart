/// Catálogo de animações de golpe do Pokémon Red.
///
/// `assets/data/gen1/battle_anims.json` é gerado de
/// `data/moves/animations.asm`, `data/battle_anims/*` e
/// `constants/move_animation_constants.asm`. Cada golpe aponta para uma
/// sequência de subanimações/efeitos; o compilador abaixo reproduz o
/// `DrawFrameBlock`/`PlaySubanimation` do Red (transformações, ordem reversa,
/// modos de quadro e atrasos) e devolve quadros prontos para o pintor.
library;

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter/widgets.dart' show CustomPainter, Size;

import '../../game/data/models.dart';
import 'palette_image.dart';

/// Transformações de `DrawFrameBlock` (bits de `SUBANIMTYPE_*`).
enum Gen1AnimTransform { normal, hvflip, hflip, coordflip, reverse, enemy }

/// Alvo de um efeito especial de mon.
///
/// No Red, `Animation*MonPic` age sobre o mon de quem ataca (`hWhoseTurn`);
/// `Animation*EnemyMonPic` usa `CallWithTurnFlipped` e age no adversário.
enum Gen1MonTarget { attacker, defender }

class Gen1Step {
  const Gen1Step({
    required this.isEffect,
    required this.sound,
    this.subanim = -1,
    this.tileset = 0,
    this.delay = 0,
    this.effect = '',
  });

  final bool isEffect;
  final String sound;
  final int subanim;
  final int tileset;
  final int delay;
  final String effect;
}

class Gen1SubFrame {
  const Gen1SubFrame(this.frameBlock, this.baseCoord, this.mode);

  final int frameBlock;
  final int baseCoord;
  final int mode;
}

class Gen1Subanim {
  const Gen1Subanim(this.type, this.frames);

  final Gen1AnimTransform type;
  final List<Gen1SubFrame> frames;
}

/// Sprite de um frame block já no espaço de tela (x/y em pixels do GB).
class Gen1SpriteDef {
  const Gen1SpriteDef(this.x, this.y, this.tile, this.flipX, this.flipY);

  final int x;
  final int y;
  final int tile;
  final bool flipX;
  final bool flipY;
}

/// Sprite calculado para um quadro compilado.
class Gen1Oam {
  const Gen1Oam({
    required this.x,
    required this.y,
    required this.tile,
    required this.tileset,
    required this.flipX,
    required this.flipY,
  });

  final int x;
  final int y;
  final int tile;
  final int tileset;
  final bool flipX;
  final bool flipY;
}

class Gen1Atom {
  const Gen1Atom(
    this.kind, {
    this.amount = 0,
    this.frames = 0,
    this.sfx,
    this.target = Gen1MonTarget.attacker,
  });

  final String kind;
  final double amount;
  final int frames;
  final String? sfx;

  /// Lado afetado quando o efeito manipula o sprite de um mon.
  final Gen1MonTarget target;

  /// Efeitos de mon são resolvidos pelo lado que ataca (não pelo OAM).
  bool get isMonEffect => kind.startsWith('mon');

  /// Efeitos de partícula de tela (gotas, pétalas, folhas, bolas).
  bool get isParticleEffect => kind.startsWith('fx');

  /// Distorção por scanline da tela (`SE_WAVY_SCREEN`).
  bool get isWavyEffect => kind == 'wavy';
}

class Gen1AnimFrame {
  const Gen1AnimFrame({
    required this.sprites,
    required this.hold,
    this.atoms = const [],
  });

  final List<Gen1Oam> sprites;
  final int hold;
  final List<Gen1Atom> atoms;

  /// Quadro com sprites de tileset ou qualquer efeito de tela/mon.
  bool get hasVisuals => sprites.isNotEmpty || atoms.isNotEmpty;
}

// Sequência compilada de animação de um golpe específico.
class Gen1BattleAnim {
  Gen1BattleAnim(this.moveKey, this.steps);

  final String moveKey;
  final List<Gen1Step> steps;

  final Map<bool, List<Gen1AnimFrame>> _cache = {};

  /// Compila a animação em quadros discretos a 60 FPS.
  ///
  /// [playerAttacking] segue `hWhoseTurn`: nas animações do Red, o jogador
  /// desenha em coordenadas normais (alvo à direita) e o inimigo aplica a
  /// transformação declarada na subanimação.
  List<Gen1AnimFrame> compile({required bool playerAttacking}) {
    final cached = _cache[playerAttacking];
    if (cached != null) return cached;

    final out = <Gen1AnimFrame>[];
    var oam = <Gen1Oam>[];
    var dest = 0;
    for (final step in steps) {
      if (step.isEffect) {
        final spec = _effectSpec(step.effect);
        out.add(Gen1AnimFrame(
          sprites: List<Gen1Oam>.of(oam),
          hold: spec.hold,
          atoms: spec.atoms,
        ));
        continue;
      }
      final sub = Gen1BattleAnims.subanims[step.subanim];
      final transform = _transformFor(sub.type, playerAttacking);
      final entries = transform == Gen1AnimTransform.reverse
          ? sub.frames.reversed.toList(growable: false)
          : sub.frames;
      final drawTransform = transform == Gen1AnimTransform.reverse
          ? Gen1AnimTransform.normal
          : transform;
      for (final entry in entries) {
        final sprites = _drawFrameBlock(
          Gen1BattleAnims.frameBlocks[entry.frameBlock],
          Gen1BattleAnims.baseCoords[entry.baseCoord],
          drawTransform,
          step.tileset,
        );
        switch (entry.mode) {
          case 2:
            // Sem atraso e sem limpar: escreve no destino e avança.
            _writeSprites(oam, dest, sprites);
            dest += sprites.length;
          case 3:
            // Atraso, mantém o buffer e avança o destino.
            _writeSprites(oam, dest, sprites);
            dest += sprites.length;
            out.add(Gen1AnimFrame(
              sprites: List<Gen1Oam>.of(oam),
              hold: _holdFor(step.delay, extra: 0),
            ));
          case 4:
            // Atraso, mantém o buffer e reescreve o mesmo destino.
            _writeSprites(oam, dest, sprites);
            out.add(Gen1AnimFrame(
              sprites: List<Gen1Oam>.of(oam),
              hold: _holdFor(step.delay, extra: 0),
            ));
          default:
            // Modo 0/1: desenha no destino atual, espera e limpa o OAM.
            _writeSprites(oam, dest, sprites);
            out.add(Gen1AnimFrame(
              sprites: List<Gen1Oam>.of(oam),
              hold: _holdFor(step.delay, extra: 0),
            ));
            oam = <Gen1Oam>[];
            dest = 0;
        }
      }
    }
    if (oam.isNotEmpty) {
      out.add(Gen1AnimFrame(sprites: List<Gen1Oam>.of(oam), hold: 2));
    }
    if (out.isEmpty) {
      out.add(const Gen1AnimFrame(sprites: [], hold: 1));
    }
    final result = List<Gen1AnimFrame>.unmodifiable(out);
    _cache[playerAttacking] = result;
    return result;
  }

  /// Escreve sprites no OAM a partir de [dest], sobrescrevendo/completando
  /// como o `wFBDestAddr` do Red (entradas antigas além do destino ficam).
  static void _writeSprites(
    List<Gen1Oam> oam,
    int dest,
    List<Gen1Oam> sprites,
  ) {
    for (var i = 0; i < sprites.length; i++) {
      final index = dest + i;
      if (index < oam.length) {
        oam[index] = sprites[i];
      } else {
        oam.add(sprites[i]);
      }
    }
  }

  static int _holdFor(int delay, {required int extra}) {
    final value = delay + extra;
    return value <= 0 ? 1 : value;
  }

  /// Duração total em frames (60 FPS) da sequência compilada.
  int durationFrames({required bool playerAttacking}) =>
      compile(playerAttacking: playerAttacking)
          .fold<int>(0, (sum, frame) => sum + frame.hold);

  static Gen1AnimTransform _transformFor(
    Gen1AnimTransform type,
    bool playerAttacking,
  ) {
    if (type == Gen1AnimTransform.enemy) {
      return playerAttacking
          ? Gen1AnimTransform.hflip
          : Gen1AnimTransform.normal;
    }
    return playerAttacking ? Gen1AnimTransform.normal : type;
  }

  static List<Gen1Oam> _drawFrameBlock(
    List<Gen1SpriteDef> sprites,
    List<int> base,
    Gen1AnimTransform transform,
    int tileset,
  ) {
    final baseY = base[0];
    final baseX = base[1];
    final out = <Gen1Oam>[];
    for (final s in sprites) {
      var x = baseX + s.x;
      var y = baseY + s.y;
      var flipX = s.flipX;
      var flipY = s.flipY;
      switch (transform) {
        case Gen1AnimTransform.hflip:
          x = 168 - x;
          y += 40;
          flipX = !flipX;
        case Gen1AnimTransform.hvflip:
          x = 168 - x;
          y = 136 - y;
          flipX = !flipX;
          flipY = !flipY;
        case Gen1AnimTransform.coordflip:
          x = 168 - baseX + s.x;
          y = 136 - baseY + s.y;
        case Gen1AnimTransform.normal:
        case Gen1AnimTransform.reverse:
        case Gen1AnimTransform.enemy:
          break;
      }
      out.add(Gen1Oam(
        x: x,
        y: y,
        tile: s.tile,
        tileset: tileset,
        flipX: flipX,
        flipY: flipY,
      ));
    }
    return out;
  }
}

class _EffectSpec {
  const _EffectSpec(this.hold, [this.atoms = const []]);

  final int hold;
  final List<Gen1Atom> atoms;
}

// Traduz efeitos nomeados do Red em duração e átomos.
_EffectSpec _effectSpec(String effect) {
  switch (effect) {
    case 'SE_DELAY_ANIMATION_10':
      return const _EffectSpec(10);
    case 'SE_SHAKE_SCREEN':
      return const _EffectSpec(14, [
        Gen1Atom('shake', amount: 3, frames: 14),
      ]);
    case 'SE_DARK_SCREEN_FLASH':
      return const _EffectSpec(8, [
        Gen1Atom('flash', amount: 0.85, frames: 8),
      ]);
    case 'SE_FLASH_SCREEN_LONG':
      return const _EffectSpec(16, [
        Gen1Atom('flash', amount: 0.75, frames: 16),
      ]);
    case 'SE_DARK_SCREEN_PALETTE':
      return const _EffectSpec(6, [
        Gen1Atom('darken', amount: 1, frames: 6),
      ]);
    case 'SE_LIGHT_SCREEN_PALETTE':
      return const _EffectSpec(6, [
        Gen1Atom('flash', amount: 0.35, frames: 6),
      ]);
    case 'SE_DARKEN_MON_PALETTE':
      return const _EffectSpec(8, [
        Gen1Atom('tint', amount: 0.18, frames: 8),
      ]);
    case 'SE_RESET_SCREEN_PALETTE':
      return const _EffectSpec(1);
    // Mostra/esconde o mon de quem ataca (`AnimationShowMonPic`/`HideMonPic`).
    case 'SE_SHOW_MON_PIC':
      return const _EffectSpec(2, [Gen1Atom('monShow')]);
    case 'SE_HIDE_MON_PIC':
      return const _EffectSpec(2, [Gen1Atom('monHide')]);
    // As variantes `*_ENEMY_MON_*` usam `CallWithTurnFlipped`: agem no
    // adversário (defensor), qualquer que seja o lado que ataca.
    case 'SE_SHOW_ENEMY_MON_PIC':
      return const _EffectSpec(2, [
        Gen1Atom('monShow', target: Gen1MonTarget.defender),
      ]);
    case 'SE_HIDE_ENEMY_MON_PIC':
      return const _EffectSpec(2, [
        Gen1Atom('monHide', target: Gen1MonTarget.defender),
      ]);
    case 'SE_BLINK_MON':
      return const _EffectSpec(12, [
        Gen1Atom('monBlink', frames: 12),
      ]);
    case 'SE_BLINK_ENEMY_MON':
      return const _EffectSpec(12, [
        Gen1Atom('monBlink', frames: 12, target: Gen1MonTarget.defender),
      ]);
    case 'SE_FLASH_MON_PIC':
      return const _EffectSpec(8, [
        Gen1Atom('monFlash', frames: 8),
      ]);
    case 'SE_FLASH_ENEMY_MON_PIC':
      return const _EffectSpec(8, [
        Gen1Atom('monFlash', frames: 8, target: Gen1MonTarget.defender),
      ]);
    case 'SE_SHAKE_BACK_AND_FORTH':
      return const _EffectSpec(12, [
        Gen1Atom('shake', amount: 2, frames: 12),
      ]);
    // `AnimationSlideMonOff`: 8 tiles com 3 frames de espera cada.
    case 'SE_SLIDE_MON_OFF':
      return const _EffectSpec(24, [Gen1Atom('monSlideOff', frames: 24)]);
    case 'SE_SLIDE_ENEMY_MON_OFF':
      return const _EffectSpec(24, [
        Gen1Atom('monSlideOff', frames: 24, target: Gen1MonTarget.defender),
      ]);
    case 'SE_SLIDE_MON_UP':
      return const _EffectSpec(16, [Gen1Atom('monSlideUp', frames: 16)]);
    case 'SE_SLIDE_MON_DOWN':
      return const _EffectSpec(16, [Gen1Atom('monSlideDown', frames: 16)]);
    case 'SE_SLIDE_MON_HALF_OFF':
      return const _EffectSpec(12, [Gen1Atom('monSlideHalfOff', frames: 12)]);
    case 'SE_SLIDE_MON_DOWN_AND_HIDE':
      return const _EffectSpec(18, [
        Gen1Atom('monSlideDownAndHide', frames: 18),
      ]);
    // `AnimationMoveMonHorizontally`/`ResetMonPosition`: a investida do Red.
    case 'SE_MOVE_MON_HORIZONTALLY':
      return const _EffectSpec(8, [
        Gen1Atom('monMoveHorizontally', frames: 8),
      ]);
    case 'SE_RESET_MON_POSITION':
      return const _EffectSpec(8, [Gen1Atom('monResetPosition', frames: 8)]);
    case 'SE_SQUISH_MON_PIC':
      return const _EffectSpec(12, [Gen1Atom('monSquish', frames: 12)]);
    case 'SE_MINIMIZE_MON':
      return const _EffectSpec(12, [Gen1Atom('monMinimize', frames: 12)]);
    case 'SE_BOUNCE_UP_AND_DOWN':
      return const _EffectSpec(20, [Gen1Atom('monBounce', frames: 20)]);
    case 'SE_TRANSFORM_MON':
      return const _EffectSpec(16, [Gen1Atom('monTransform', frames: 16)]);
    case 'SE_SUBSTITUTE_MON':
      return const _EffectSpec(12, [Gen1Atom('monSubstitute', frames: 12)]);
    case 'SE_SHAKE_ENEMY_HUD':
      return const _EffectSpec(12, [Gen1Atom('monShakeEnemyHud', frames: 12)]);
    case 'SE_SHOOT_BALLS_UPWARD':
      return const _EffectSpec(40, [
        Gen1Atom('fxShootBalls', frames: 40),
      ]);
    case 'SE_SHOOT_MANY_BALLS_UPWARD':
      return const _EffectSpec(40, [
        Gen1Atom('fxShootManyBalls', frames: 40),
      ]);
    case 'SE_SPIRAL_BALLS_INWARD':
      return const _EffectSpec(30, [
        Gen1Atom('fxSpiralBalls', frames: 30),
      ]);
    case 'SE_WATER_DROPLETS_EVERYWHERE':
      return const _EffectSpec(40, [
        Gen1Atom('fxWaterDroplets', frames: 40),
      ]);
    case 'SE_PETALS_FALLING':
      return const _EffectSpec(72, [Gen1Atom('fxPetals', frames: 72)]);
    case 'SE_LEAVES_FALLING':
      return const _EffectSpec(48, [Gen1Atom('fxLeaves', frames: 48)]);
    // `AnimationWavyScreen`: 255 quadros (`ld c, $ff`) com a tabela de
    // offsets descendo uma scanline por quadro.
    case 'SE_WAVY_SCREEN':
      return const _EffectSpec(255, [Gen1Atom('wavy', frames: 255)]);
  }
  return const _EffectSpec(8);
}

// Repositório estático com todos os dados de animação do Red.
class Gen1BattleAnims {
  Gen1BattleAnims._();

  static const _path = 'assets/data/gen1/battle_anims.json';

  static final Map<String, Gen1BattleAnim> _moves = {};
  static final Map<String, Gen1BattleAnim> _aux = {};
  static final List<Gen1Subanim> _subanims = [];
  static final List<List<Gen1SpriteDef>> _frameBlocks = [];
  static final List<List<int>> _baseCoords = [];
  static final List<String> _tilesetImages = [];
  static final List<int> _tilesetTiles = [];
  static final Map<String, Image> _images = {};
  static final Map<String, Image> _corImages = {};
  static bool _loaded = false;

  /// Tons neutros do HUD para os tilesets DMG no modo COR (sem verde).
  static const List<Color> corPalette = <Color>[
    Color(0xFFFFF8E8),
    Color(0xFFE8DFC8),
    Color(0xFF6E655A),
    Color(0xFF1E1B18),
  ];

  static bool get isLoaded => _loaded;
  static bool get hasAux => _aux.isNotEmpty;
  static List<Gen1Subanim> get subanims => _subanims;
  static List<List<Gen1SpriteDef>> get frameBlocks => _frameBlocks;
  static List<List<int>> get baseCoords => _baseCoords;
  static List<String> get tilesetImages => _tilesetImages;

  /// Aceita a chave do Red (`POUND`) ou o id em minúsculas usado em
  /// `Data.moves` (`pound`).
  static Gen1BattleAnim? forMove(String moveKey) =>
      _moves[moveKey] ?? _moves[moveKey.toUpperCase()];

  /// Compila uma animação auxiliar em quadros prontos para o pintor.
  static List<Gen1AnimFrame>? compileAux(
    String name, {
    bool playerAttacking = true,
  }) =>
      _aux[name]?.compile(playerAttacking: playerAttacking);

  static Image? tilesetImage(int tileset, {bool dmg = false}) {
    if (tileset < 0 || tileset >= _tilesetImages.length) return null;
    final path = _tilesetImages[tileset];
    return (dmg ? _images[path] : _corImages[path]) ?? _images[path];
  }

  static int tilesetTileCount(int tileset) {
    if (tileset < 0 || tileset >= _tilesetTiles.length) return 0;
    return _tilesetTiles[tileset];
  }

  // Carrega JSON, tilesets e sprites das animações de batalha.
  static Future<void> load({AssetBundle? bundle}) async {
    if (_loaded) return;
    final b = bundle ?? rootBundle;
    final raw = await b.loadString(_path);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw DataException('battle_anims.json não contém um objeto JSON');
    }

    final meta = decoded['meta'];
    if (meta is! Map) {
      throw DataException('battle_anims.json sem "meta"');
    }
    final tilesets = meta['tilesets'];
    if (tilesets is! List) {
      throw DataException('battle_anims.json sem "tilesets"');
    }
    for (final rawTileset in tilesets) {
      if (rawTileset is! Map) {
        throw DataException('battle_anims.json: tileset inválido');
      }
      _tilesetImages.add(rawTileset['image'] as String);
      _tilesetTiles.add((rawTileset['tiles'] as num).toInt());
    }

    final rawCoords = decoded['baseCoords'];
    if (rawCoords is! List) {
      throw DataException('battle_anims.json sem "baseCoords"');
    }
    for (final rawCoord in rawCoords) {
      final values = (rawCoord as List).cast<num>();
      if (values.length != 2) {
        throw DataException('baseCoords inválido');
      }
      _baseCoords.add([values[0].toInt(), values[1].toInt()]);
    }

    final rawFrameBlocks = decoded['frameBlocks'];
    if (rawFrameBlocks is! List) {
      throw DataException('battle_anims.json sem "frameBlocks"');
    }
    for (final rawBlock in rawFrameBlocks) {
      final sprites = <Gen1SpriteDef>[];
      for (final rawSprite in rawBlock as List) {
        final values = (rawSprite as List).cast<num>();
        if (values.length != 4) {
          throw DataException('frameBlock inválido');
        }
        final flags = values[3].toInt();
        sprites.add(Gen1SpriteDef(
          values[0].toInt(),
          values[1].toInt(),
          values[2].toInt(),
          flags & 1 != 0,
          flags & 2 != 0,
        ));
      }
      _frameBlocks.add(List<Gen1SpriteDef>.unmodifiable(sprites));
    }

    final rawSubanims = decoded['subanims'];
    if (rawSubanims is! List) {
      throw DataException('battle_anims.json sem "subanims"');
    }
    for (final rawSub in rawSubanims) {
      final json = rawSub as Map;
      final frames = <Gen1SubFrame>[];
      for (final rawFrame in json['frames'] as List) {
        final values = (rawFrame as List).cast<num>();
        if (values.length != 3) {
          throw DataException('subanim frame inválido');
        }
        frames.add(Gen1SubFrame(
          values[0].toInt(),
          values[1].toInt(),
          values[2].toInt(),
        ));
      }
      final type = (json['type'] as num).toInt();
      if (type < 0 || type >= Gen1AnimTransform.values.length) {
        throw DataException('subanim type $type inválido');
      }
      _subanims.add(Gen1Subanim(
        Gen1AnimTransform.values[type],
        List<Gen1SubFrame>.unmodifiable(frames),
      ));
    }

    final rawMoves = decoded['moves'];
    if (rawMoves is! Map) {
      throw DataException('battle_anims.json sem "moves"');
    }
    rawMoves.forEach((key, value) {
      _moves[key.toString()] =
          Gen1BattleAnim(key.toString(), _parseSteps(value, key.toString()));
    });

    final rawAux = decoded['auxAnims'];
    if (rawAux is Map) {
      rawAux.forEach((key, value) {
        _aux[key.toString()] =
            Gen1BattleAnim(key.toString(), _parseSteps(value, key.toString()));
      });
    }

    for (final image in _tilesetImages.toSet()) {
      _images[image] = await _decode(b, image);
      _corImages[image] = await _decodeCor(b, image);
    }
    _loaded = true;
  }

  static List<Gen1Step> _parseSteps(Object? value, String key) {
    if (value is! List) {
      throw DataException('battle_anims.json[$key] deve ser uma lista');
    }
    final steps = <Gen1Step>[];
    for (final rawStep in value) {
      if (rawStep is! Map) {
        throw DataException('battle_anims.json[$key]: passo inválido');
      }
      final kind = rawStep['kind']?.toString();
      if (kind == 'subanim') {
        steps.add(Gen1Step(
          isEffect: false,
          sound: rawStep['sound']?.toString() ?? '',
          subanim: (rawStep['subanim'] as num).toInt(),
          tileset: (rawStep['tileset'] as num).toInt(),
          delay: (rawStep['delay'] as num).toInt(),
        ));
      } else if (kind == 'effect') {
        steps.add(Gen1Step(
          isEffect: true,
          sound: rawStep['sound']?.toString() ?? '',
          effect: rawStep['effect']?.toString() ?? '',
        ));
      } else {
        throw DataException('battle_anims.json[$key]: kind "$kind" inválido');
      }
    }
    return steps;
  }

  static Future<Image> _decode(AssetBundle bundle, String path) async {
    final data = await bundle.load(path);
    final codec = await instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  // Recria a imagem nos tons neutros do modo COR.
  static Future<Image> _decodeCor(AssetBundle bundle, String path) async {
    final data = await bundle.load(path);
    final codec = await instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final width = image.width;
    final height = image.height;
    final bytes = await image.toByteData(format: ImageByteFormat.rawRgba);
    image.dispose();
    codec.dispose();
    if (bytes == null) {
      throw DataException('tileset sem pixels: $path');
    }
    final rgba = Uint8List.fromList(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    final pixels = recolorDmgRgba(rgba, corPalette);
    final buffer = await ImmutableBuffer.fromUint8List(pixels);
    final descriptor = ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: PixelFormat.rgba8888,
    );
    final corCodec = await descriptor.instantiateCodec();
    final corFrame = await corCodec.getNextFrame();
    corCodec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return corFrame.image;
  }

  static void reset() {
    _moves.clear();
    _aux.clear();
    _subanims.clear();
    _frameBlocks.clear();
    _baseCoords.clear();
    _tilesetImages.clear();
    _tilesetTiles.clear();
    _images.clear();
    _corImages.clear();
    _loaded = false;
  }
}

/// Pinta um quadro compilado no espaço lógico da arena.
class Gen1AnimPainter extends CustomPainter {
  Gen1AnimPainter({
    required this.frame,
    required this.width,
    required this.arenaHeight,
    this.dmg = false,
  });

  final Gen1AnimFrame frame;

  /// Largura lógica da arena (a do Red é 160).
  final double width;

  /// Altura lógica da área de jogo (no Red, ~98 acima do menu).
  final double arenaHeight;

  /// Usa os tilesets DMG originais (modo VERDE); no COR aplica [Gen1BattleAnims.corPalette].
  final bool dmg;

  static const double _gbWidth = 160;
  static const double _gbArena = 98;
  static const double _tile = 8;
  static const double _tilesPerRow = 16;

  // OAM do GB é endereçado com deslocamento de hardware (+16 em Y, +8 em X).
  static const double _oamOffsetX = 8;
  static const double _oamOffsetY = 16;

  // Converte coordenadas do OAM para tiles e desenha cada sprite.
  @override
  void paint(Canvas canvas, Size size) {
    if (frame.sprites.isEmpty) return;
    final sx = (width.isFinite && width > 0 ? width : _gbWidth) / _gbWidth;
    final sy =
        (arenaHeight.isFinite && arenaHeight > 0 ? arenaHeight : _gbArena) /
            _gbArena;
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;
    for (final oam in frame.sprites) {
      final image = Gen1BattleAnims.tilesetImage(oam.tileset, dmg: dmg);
      if (image == null) continue;
      final col = oam.tile % _tilesPerRow;
      final row = (oam.tile / _tilesPerRow).floor();
      final src = Rect.fromLTWH(
        col * _tile,
        row * _tile,
        _tile,
        _tile,
      );
      final left = (oam.x - _oamOffsetX) * sx;
      final top = (oam.y - _oamOffsetY) * sy;
      final dst = Rect.fromLTWH(left, top, _tile, _tile);
      if (oam.flipX || oam.flipY) {
        canvas.save();
        canvas.translate(dst.center.dx, dst.center.dy);
        canvas.scale(oam.flipX ? -1 : 1, oam.flipY ? -1 : 1);
        canvas.translate(-dst.center.dx, -dst.center.dy);
        canvas.drawImageRect(image, src, dst, paint);
        canvas.restore();
      } else {
        canvas.drawImageRect(image, src, dst, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant Gen1AnimPainter old) =>
      old.frame != frame ||
      old.width != width ||
      old.arenaHeight != arenaHeight ||
      old.dmg != dmg;
}
