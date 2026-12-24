/// D-Pad virtual e botões A/B/MENU para Android (toque).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../game/input.dart';
import 'fx/palette.dart';
import 'fx/red_font.dart';

/// Botão que segura a direção associada a um único ponteiro. Ao ser
/// descartado (overlay troca/rebuild), solta a tecla para não ficar presa.
class _HoldButton extends StatefulWidget {
  const _HoldButton({
    required this.input,
    required this.btn,
    required this.child,
  });

  final InputRouter input;
  final Btn btn;
  final Widget child;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  int? _pointer;
  bool _pressed = false;

  // Marca o dedo pressionado e envia o botão ao jogo.
  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    setState(() => _pressed = true);
    widget.input.down(widget.btn);
  }

  // Solta o botão quando o mesmo dedo levanta.
  void _release(PointerEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    setState(() => _pressed = false);
    widget.input.up(widget.btn);
  }

  @override
  void dispose() {
    if (_pointer != null) widget.input.up(widget.btn);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: AnimatedScale(
        scale: _pressed ? 0.9 : 1,
        duration: const Duration(milliseconds: 60),
        child: AnimatedOpacity(
          opacity: _pressed ? 0.7 : 1,
          duration: const Duration(milliseconds: 60),
          child: widget.child,
        ),
      ),
    );
  }
}

class _PadButton extends StatelessWidget {
  final InputRouter input;
  final Btn btn;
  final Widget child;
  final double size;
  final BoxShape shape;
  final Color color;
  const _PadButton({
    required this.input,
    required this.btn,
    required this.child,
    required this.size,
    this.shape = BoxShape.rectangle,
    this.color = const Color(0xFF383838),
  });

  @override
  Widget build(BuildContext context) {
    return _HoldButton(
      input: input,
      btn: btn,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: PaletteService.colorOf(context, color),
          shape: shape,
          borderRadius:
              shape == BoxShape.rectangle ? BorderRadius.circular(8) : null,
          border: Border.all(
            color: PaletteService.colorOf(context, Colors.black),
            width: 2,
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Direção de um D-Pad deslizante a partir de um vetor normalizado (-1..1).
///
/// Abaixo da zona morta central não há direção. Em diagonais vence o eixo de
/// maior magnitude, então deslizar o dedo troca de direção sem soltar.
Btn? dpadButtonFor(Offset v, {double deadZone = 0.35}) {
  if (v.distance < deadZone) return null;
  if (v.dx.abs() >= v.dy.abs()) return v.dx >= 0 ? Btn.right : Btn.left;
  return v.dy >= 0 ? Btn.down : Btn.up;
}

// Controle de direção que também aceita deslizar o dedo.
class DPad extends StatefulWidget {
  final InputRouter input;
  final double size;
  const DPad({super.key, required this.input, this.size = 150});

  @override
  State<DPad> createState() => _DPadState();
}

class _DPadState extends State<DPad> {
  int? _pointer;
  Btn? _held;

  // Troca a direção pressionada sem deixar teclas presas.
  void _setHeld(Btn? next) {
    if (next == _held) return;
    final old = _held;
    _held = next;
    if (old != null) widget.input.up(old);
    if (next != null) widget.input.down(next);
  }

  void _update(Offset local) {
    final half = widget.size / 2;
    if (half <= 0) return;
    final v = Offset(
      (local.dx - half) / half,
      (local.dy - half) / half,
    );
    _setHeld(dpadButtonFor(v));
  }

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _update(event.localPosition);
  }

  void _move(PointerMoveEvent event) {
    if (_pointer != event.pointer) return;
    _update(event.localPosition);
  }

  void _release(PointerEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    _setHeld(null);
  }

  @override
  void dispose() {
    _setHeld(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.size / 3;
    Widget arrow(IconData icon) => SizedBox(
          width: b,
          height: b,
          child: Icon(
            icon,
            color: PaletteService.colorOf(context, Colors.white70),
            size: b * 0.7,
          ),
        );
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(children: [
          Positioned(top: 0, left: b, child: arrow(Icons.keyboard_arrow_up)),
          Positioned(
              bottom: 0, left: b, child: arrow(Icons.keyboard_arrow_down)),
          Positioned(top: b, left: 0, child: arrow(Icons.keyboard_arrow_left)),
          Positioned(
              top: b, right: 0, child: arrow(Icons.keyboard_arrow_right)),
        ]),
      ),
    );
  }
}

class ActionButtons extends StatelessWidget {
  final InputRouter input;
  final double size;
  const ActionButtons({super.key, required this.input, this.size = 150});

  @override
  Widget build(BuildContext context) {
    final d = size * 0.42;
    // Cria um botão redondo com letra e cor.
    Widget round(Btn btn, String label) => _PadButton(
          input: input,
          btn: btn,
          size: d,
          shape: BoxShape.circle,
          color: const Color(0xFF8B2A3A),
          child: RedText(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20)),
        );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(children: [
        Positioned(bottom: size * 0.12, left: 0, child: round(Btn.b, 'B')),
        Positioned(top: size * 0.12, right: 0, child: round(Btn.a, 'A')),
      ]),
    );
  }
}

/// Botões START e SELECT no estilo Game Boy (pílulas horizontais).
class StartSelect extends StatelessWidget {
  final InputRouter input;
  final double height;
  const StartSelect({super.key, required this.input, this.height = 20});

  @override
  Widget build(BuildContext context) {
    // Cria um botão em formato de pílula com rótulo.
    Widget pill(Btn btn, String label) => _HoldButton(
          input: input,
          btn: btn,
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: height * 0.5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: PaletteService.colorOf(context, const Color(0xFF2A2A2A)),
              borderRadius: BorderRadius.circular(height),
              border: Border.all(
                color: PaletteService.colorOf(context, Colors.black),
                width: 2,
              ),
            ),
            child: RedText(
              label,
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: height * 0.42,
                letterSpacing: 1,
              ),
            ),
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      pill(Btn.select, 'SELECT'),
      SizedBox(width: height * 0.4),
      pill(Btn.start, 'START'),
    ]);
  }
}

/// Painel de controles em retrato: START/SELECT em cima e D-Pad/A/B embaixo,
/// ocupando toda a largura e o espaço restante da tela.
class MobileDeck extends StatelessWidget {
  final InputRouter input;
  const MobileDeck({super.key, required this.input});

  @override
  Widget build(BuildContext context) {
    // Mantém os botões fora da barra de gestos e dos recortes laterais. O
    // SafeArea fica por fora do LayoutBuilder para que o cálculo do tamanho
    // use a área segura já descontada.
    return SafeArea(
      top: false,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final startH = (h * 0.12).clamp(20.0, 34.0);
        const vPad = 8.0;
        const gap = 6.0;
        // Calcula o espaço restante para os controles de baixo.
        final rowH = math.max(0.0, h - startH - gap - vPad * 2);
        final pad = math.min(rowH, (w - 16) * 0.48);
        return Padding(
          key: const Key('mobile-deck-content'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: vPad),
          child: Column(children: [
            StartSelect(input: input, height: startH),
            const SizedBox(height: gap),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Center(child: DPad(input: input, size: pad)),
                  Center(child: ActionButtons(input: input, size: pad)),
                ],
              ),
            ),
          ]),
        );
      }),
    );
  }
}
