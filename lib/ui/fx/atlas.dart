/// Atlas de FX gerado por `tools/generate_battle_fx.py`.
///
/// O JSON em `assets/data/fx_atlas.json` descreve cada sprite: imagem, retângulo
/// base (`x,y,w,h`), quantidade de frames, colunas e FPS. Nada de coordenadas
/// hardcoded: batalha/mundo consultam [FxAtlas.sprite].
library;

import 'dart:convert';
import 'dart:ui'
    show
        Canvas,
        FilterQuality,
        Image,
        ImageByteFormat,
        ImageDescriptor,
        ImmutableBuffer,
        Offset,
        Paint,
        PixelFormat,
        Rect,
        instantiateImageCodec;

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter/widgets.dart'
    show
        BuildContext,
        CustomPaint,
        CustomPainter,
        Size,
        StatelessWidget,
        Widget;

import 'palette.dart';
import 'palette_image.dart';

// Descreve um sprite: imagem, posição e frames no atlas.
class FxSprite {
  FxSprite({
    required this.name,
    required this.image,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.frames,
    required this.columns,
    required this.rows,
    required this.fps,
  });

  final String name;
  final String image;
  final int x;
  final int y;
  final int w;
  final int h;
  final int frames;
  final int columns;
  final int rows;
  final int fps;

  /// Rect de cada frame, montado na primeira consulta e reutilizado a 60 FPS.
  late final List<Rect> _frameRects = List<Rect>.generate(
    frames <= 0 ? 1 : frames,
    (f) {
      final cols = columns > 0 ? columns : 1;
      final col = f % cols;
      final row = f ~/ cols;
      return Rect.fromLTWH(
        (x + col * w).toDouble(),
        (y + row * h).toDouble(),
        w.toDouble(),
        h.toDouble(),
      );
    },
    growable: false,
  );

  /// Retângulo do [frame] dentro do sheet (frame é ciclado).
  Rect frameRect(int frame) =>
      frames <= 0 ? _frameRects.first : _frameRects[frame % frames];

  @override
  String toString() => 'FxSprite($name ${w}x$h frames=$frames)';
}

// Carrega o atlas inteiro e guarda imagens e sprites em cache.
class FxAtlas {
  FxAtlas._();

  static const _path = 'assets/data/fx_atlas.json';

  static final Map<String, String> _images = {};
  static final Map<String, FxSprite> _sprites = {};
  static final Map<String, Image> _decoded = {};
  static final Map<String, Image> _decodedGb = {};
  static bool _loaded = false;

  static bool get isLoaded => _loaded;
  static Map<String, String> get images => Map.unmodifiable(_images);
  static Map<String, FxSprite> get sprites => Map.unmodifiable(_sprites);

  // Lê o JSON, valida sprites e decodifica todas as imagens.
  static Future<void> load({AssetBundle? bundle}) async {
    if (_loaded) return;
    final b = bundle ?? rootBundle;
    final raw = await b.loadString(_path);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('fx_atlas.json não contém um objeto JSON');
    }
    final images = decoded['images'];
    if (images is! Map) {
      throw StateError('fx_atlas.json sem "images"');
    }
    images.forEach((key, value) {
      if (value is String) _images[key.toString()] = value;
    });

    final sprites = decoded['sprites'];
    if (sprites is! Map) {
      throw StateError('fx_atlas.json sem "sprites"');
    }
    sprites.forEach((name, value) {
      if (value is! Map) return;
      final image = value['image'] as String?;
      if (image == null || !_images.containsKey(image)) {
        throw StateError('Sprite "$name" aponta para imagem inexistente');
      }
      final frames = _int(value['frames'], 1);
      final columns = _int(value['columns'], frames);
      _sprites[name.toString()] = FxSprite(
        name: name.toString(),
        image: image,
        x: _int(value['x'], 0),
        y: _int(value['y'], 0),
        w: _int(value['w'], 1),
        h: _int(value['h'], 1),
        frames: frames,
        columns: columns > 0 ? columns : 1,
        rows: _int(value['rows'], 1),
        fps: _int(value['fps'], 12),
      );
    });
    for (final key in _images.keys) {
      await decode(key, bundle: b);
      await _decodeGb(key, b);
    }
    _loaded = true;
  }

  static int _int(dynamic value, int fallback) =>
      value is int ? value : int.tryParse('$value') ?? fallback;

  static FxSprite sprite(String name) {
    final s = _sprites[name];
    if (s == null) {
      throw StateError('Sprite de FX "$name" não existe no atlas');
    }
    return s;
  }

  static FxSprite? maybe(String name) => _sprites[name];

  static String imagePath(String key) {
    final path = _images[key];
    if (path == null) {
      throw StateError('Imagem de FX "$key" não existe no atlas');
    }
    return path;
  }

  /// Decodifica (uma vez) a imagem de um sprite para desenho em Canvas.
  static Future<Image> decode(String imageKey, {AssetBundle? bundle}) async {
    final cached = _decoded[imageKey];
    if (cached != null) return cached;
    final b = bundle ?? rootBundle;
    final data = await b.load(imagePath(imageKey));
    final codec = await instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final frame = await codec.getNextFrame();
    _decoded[imageKey] = frame.image;
    return frame.image;
  }

  // Converte a imagem para os quatro tons exatos do Game Boy.
  static Future<Image> _decodeGb(String imageKey, AssetBundle bundle) async {
    final cached = _decodedGb[imageKey];
    if (cached != null) return cached;
    final raw = await decode(imageKey, bundle: bundle);
    final width = raw.width;
    final height = raw.height;
    final bytes = await raw.toByteData(format: ImageByteFormat.rawRgba);
    if (bytes == null) throw StateError('Imagem sem pixels: $imageKey');
    final source =
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    final pixels = recolorDmgRgba(source, GbTones.list);
    final buffer = await ImmutableBuffer.fromUint8List(pixels);
    final descriptor = ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    final frame = await codec.getNextFrame();
    final image = frame.image;
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    _decodedGb[imageKey] = image;
    return image;
  }

  /// Imagem já decodificada (disponível após [load]).
  ///
  /// Com [gb], devolve a versão convertida para os quatro tons exatos de
  /// [GbTones].
  static Image? decodedImage(String imageKey, {bool gb = false}) =>
      gb ? _decodedGb[imageKey] : _decoded[imageKey];

  /// Limpa cache (testes/quente-reload).
  static void reset() {
    _images.clear();
    _sprites.clear();
    _decoded.clear();
    _decodedGb.clear();
    _loaded = false;
  }
}

/// Desenha um frame do atlas sem suavização, escalando para o tamanho pedido.
class FxSpriteView extends StatelessWidget {
  const FxSpriteView({
    super.key,
    required this.name,
    this.frame = 0,
    this.width,
    this.height,
  });

  final String name;
  final int frame;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final sprite = FxAtlas.maybe(name);
    return CustomPaint(
      size: Size(
        width ?? (sprite?.w.toDouble() ?? 0),
        height ?? (sprite?.h.toDouble() ?? 0),
      ),
      painter: _FxSpritePainter(
        sprite,
        frame,
        PaletteModeScope.of(context) == PaletteMode.gb,
      ),
    );
  }
}

// Pinta o frame escolhido sem suavizar para manter pixels nítidos.
class _FxSpritePainter extends CustomPainter {
  _FxSpritePainter(this.sprite, this.frame, this.gb);

  final FxSprite? sprite;
  final int frame;
  final bool gb;

  @override
  void paint(Canvas canvas, Size size) {
    final s = sprite;
    if (s == null || size.isEmpty) return;
    final image = FxAtlas.decodedImage(s.image, gb: gb);
    if (image == null) return;
    canvas.drawImageRect(
      image,
      s.frameRect(frame),
      Offset.zero & size,
      Paint()
        ..isAntiAlias = false
        ..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(covariant _FxSpritePainter old) =>
      old.sprite != sprite || old.frame != frame || old.gb != gb;
}
