/// Recorte de sprite sheet/imagem nativa com paleta SGB no modo COR.
library;

import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'palette.dart';
import 'palette_image.dart';

// Mostra um recorte de sprite sheet já recolorido pela paleta.
class NativeSheetImage extends StatefulWidget {
  const NativeSheetImage({
    super.key,
    required this.asset,
    required this.palette,
    required this.srcX,
    required this.srcY,
    required this.srcW,
    required this.srcH,
    required this.width,
    required this.height,
  });

  final String asset;
  final List<Color> palette;
  final double srcX, srcY, srcW, srcH;
  final double width, height;

  @override
  State<NativeSheetImage> createState() => _NativeSheetImageState();
}

class _NativeSheetImageState extends State<NativeSheetImage> {
  ui.Image? _image;

  String? _loadKey;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(covariant NativeSheetImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset) {
      _loadKey = null;
      _load();
    }
  }

  // Escolhe a paleta do modo atual e recarrega se mudar.
  void _load() {
    final palette = PaletteModeScope.maybeOf(context) == PaletteMode.gb
        ? GbTones.list
        : widget.palette;
    final key = '${widget.asset}|${palette.map((c) => c.toARGB32()).join(',')}';
    if (key == _loadKey) return;
    _loadKey = key;
    PaletteImageCache.imageFor(widget.asset, palette).then((image) {
      if (mounted && _loadKey == key) setState(() => _image = image);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Usa um CustomPaint do tamanho informado para o recorte.
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: CustomPaint(
        painter: _SheetPainter(
            _image, widget.srcX, widget.srcY, widget.srcW, widget.srcH),
      ),
    );
  }
}

// Desenha apenas o retângulo pedido da imagem.
class _SheetPainter extends CustomPainter {
  _SheetPainter(this.image, this.x, this.y, this.w, this.h);
  final ui.Image? image;
  final double x, y, w, h;

  @override
  void paint(Canvas canvas, Size size) {
    final img = image;
    if (img == null) return;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(x, y, w, h),
      Offset.zero & size,
      Paint()
        ..isAntiAlias = false
        ..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(covariant _SheetPainter old) =>
      old.image != image ||
      old.x != x ||
      old.y != y ||
      old.w != w ||
      old.h != h;
}
