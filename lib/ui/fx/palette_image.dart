/// Recolorização exata dos sprites DMG de 4 tons no modo COR.
///
/// Os PNGs nativos do Red usam exatamente os quatro tons de [GbTones]. Em vez
/// de aproximar com filtros de cor, decodificamos o PNG uma vez, trocamos cada
/// tom pela cor correspondente da paleta da espécie/treinador e cacheamos a
/// imagem resultante por `asset + paleta`. No modo VERDE (GB) cada tom também
/// é convertido para o tom exato correspondente de [GbTones].
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';

import 'palette.dart';

// Encontra o tom DMG mais próximo de uma cor RGB.
int _toneOf(int r, int g, int b) {
  final tones = GbTones.list;
  for (var i = 0; i < tones.length; i++) {
    final c = tones[i];
    if (_r(c) == r && _g(c) == g && _b(c) == b) return i;
  }
  final lum = 0.299 * r + 0.587 * g + 0.114 * b;
  var best = 0;
  var bestDistance = double.infinity;
  for (var i = 0; i < tones.length; i++) {
    final c = tones[i];
    final d = (0.299 * _r(c) + 0.587 * _g(c) + 0.114 * _b(c) - lum).abs();
    if (d < bestDistance) {
      bestDistance = d;
      best = i;
    }
  }
  return best;
}

int _r(Color c) => (c.r * 255.0).round();
int _g(Color c) => (c.g * 255.0).round();
int _b(Color c) => (c.b * 255.0).round();

/// Troca os 4 tons DMG de [rgba] pelas cores de [palette], preservando alpha.
///
/// Função pura para testes: pixels transparentes continuam transparentes;
/// pixels opacos viram uma das quatro cores da paleta (alpha 255).
Uint8List recolorDmgRgba(Uint8List rgba, List<Color> palette) {
  if (palette.length != 4) {
    throw ArgumentError.value(palette.length, 'palette', 'esperava 4 cores');
  }
  final pr = [for (final c in palette) _r(c)];
  final pg = [for (final c in palette) _g(c)];
  final pb = [for (final c in palette) _b(c)];
  final out = Uint8List(rgba.length);
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] == 0) continue;
    final tone = _toneOf(rgba[i], rgba[i + 1], rgba[i + 2]);
    out[i] = pr[tone];
    out[i + 1] = pg[tone];
    out[i + 2] = pb[tone];
    out[i + 3] = 255;
  }
  return out;
}

// Guarda pixels já decodificados para reaproveitar.
class _Decoded {
  final int width;
  final int height;
  final Uint8List rgba;
  const _Decoded(this.width, this.height, this.rgba);
}

/// Cache de sprites recoloridos (asset + paleta). As imagens são pequenas
/// (16×16 a 56×56) e ficam vivas durante a sessão, como o cache de assets.
class PaletteImageCache {
  PaletteImageCache._();

  static final Map<String, Future<_Decoded>> _decoded = {};
  static final Map<String, Future<ui.Image>> _images = {};

  static String _key(String asset, List<Color> palette) => '$asset|'
      '${palette.map((c) => c.toARGB32().toRadixString(16)).join(',')}';

  static Future<_Decoded> _decode(String asset) {
    return _decoded.putIfAbsent(asset, () async {
      final data = await rootBundle.load(asset);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final bytes = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final decoded = _Decoded(
        image.width,
        image.height,
        Uint8List.fromList(
          bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        ),
      );
      image.dispose();
      codec.dispose();
      return decoded;
    });
  }

  static Future<ui.Image> _rawImage(
      Uint8List rgba, int width, int height) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    final frame = await codec.getNextFrame();
    final image = frame.image;
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return image;
  }

  // Decodifica, recoloriza e armazena a imagem em cache.
  static Future<ui.Image> imageFor(String asset, List<Color> palette) {
    return _images.putIfAbsent(_key(asset, palette), () async {
      final source = await _decode(asset);
      final pixels = recolorDmgRgba(source.rgba, palette);
      return _rawImage(pixels, source.width, source.height);
    });
  }

  @visibleForTesting
  static void clear() {
    for (final future in _images.values) {
      future.then((image) => image.dispose(), onError: (_) {});
    }
    _images.clear();
    _decoded.clear();
  }
}

/// Imagem de sprite recolorida pela paleta indicada no modo COR.
///
/// No modo GB a imagem é convertida para os quatro tons exatos de [GbTones].
class PaletteImage extends StatefulWidget {
  const PaletteImage({
    super.key,
    required this.asset,
    this.size,
    this.width,
    this.height,
    required this.palette,
    this.fit = BoxFit.contain,
  }) : assert(size != null || (width != null && height != null));

  final String asset;

  /// Tamanho quadrado (compatível com sprites antigos).
  final double? size;

  /// Tamanho retangular para gráficos nativos de tela (Town Map etc.).
  final double? width;
  final double? height;
  final List<Color> palette;
  final BoxFit fit;

  double get renderWidth => width ?? size ?? 0;
  double get renderHeight => height ?? size ?? 0;

  @override
  State<PaletteImage> createState() => _PaletteImageState();
}

// Recarrega a imagem quando asset, paleta ou modo mudam.
class _PaletteImageState extends State<PaletteImage> {
  ui.Image? _image;
  String? _loadKey;
  PaletteMode _mode = PaletteMode.sgb;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mode = PaletteModeScope.of(context);
    if (mode != _mode || _loadKey == null) {
      _mode = mode;
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant PaletteImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset ||
        oldWidget.palette != widget.palette) {
      _load();
    }
  }

  void _load() {
    final palette = _mode == PaletteMode.gb ? GbTones.list : widget.palette;
    final key = '${widget.asset}|${palette.map((c) => c.toARGB32()).join(',')}';
    if (key == _loadKey) return;
    _loadKey = key;
    _image = null;
    PaletteImageCache.imageFor(widget.asset, palette).then((image) {
      if (!mounted || _loadKey != key) return;
      setState(() => _image = image);
    });
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) {
      return SizedBox(
        width: widget.renderWidth,
        height: widget.renderHeight,
      );
    }
    return RawImage(
      image: image,
      width: widget.renderWidth,
      height: widget.renderHeight,
      fit: widget.fit,
      filterQuality: FilterQuality.none,
      isAntiAlias: false,
    );
  }
}

/// Imagem comum que permanece colorida no modo COR e usa [GbTones] no GB.
///
/// Usada para fundos e artes que não pertencem a uma paleta de espécie.
class ModeImage extends StatefulWidget {
  const ModeImage(
    this.asset, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.filterQuality = FilterQuality.none,
    this.isAntiAlias = false,
    this.errorBuilder,
  });

  final String asset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final FilterQuality filterQuality;
  final bool isAntiAlias;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  State<ModeImage> createState() => _ModeImageState();
}

// No modo GB converte a imagem; no COR usa o asset direto.
class _ModeImageState extends State<ModeImage> {
  ui.Image? _image;
  String? _loadKey;
  PaletteMode _mode = PaletteMode.sgb;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mode = PaletteModeScope.of(context);
    if (mode != _mode || _loadKey == null) {
      _mode = mode;
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant ModeImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset) _load();
  }

  void _load() {
    if (_mode != PaletteMode.gb) return;
    final key = '${widget.asset}|gb';
    if (key == _loadKey) return;
    _loadKey = key;
    _image = null;
    PaletteImageCache.imageFor(widget.asset, GbTones.list).then((image) {
      if (!mounted || _loadKey != key) return;
      setState(() => _image = image);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_mode != PaletteMode.gb) {
      return Image.asset(
        widget.asset,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        alignment: widget.alignment,
        filterQuality: widget.filterQuality,
        isAntiAlias: widget.isAntiAlias,
        errorBuilder: widget.errorBuilder,
      );
    }
    final image = _image;
    if (image == null) {
      return SizedBox(width: widget.width, height: widget.height);
    }
    return RawImage(
      image: image,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      filterQuality: FilterQuality.none,
      isAntiAlias: false,
    );
  }
}
