/// D-Pad virtual e botões A/B/MENU para Android (toque).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../game/input.dart';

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
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => input.down(btn),
      onPointerUp: (_) => input.up(btn),
      onPointerCancel: (_) => input.up(btn),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: shape,
          borderRadius:
              shape == BoxShape.rectangle ? BorderRadius.circular(8) : null,
          border: Border.all(color: Colors.black, width: 2),
        ),
        child: child,
      ),
    );
  }
}

class DPad extends StatelessWidget {
  final InputRouter input;
  final double size;
  const DPad({super.key, required this.input, this.size = 150});

  @override
  Widget build(BuildContext context) {
    final b = size / 3;
    Widget arrow(Btn btn, IconData icon) => _PadButton(
          input: input,
          btn: btn,
          size: b,
          child: Icon(icon, color: Colors.white70, size: b * 0.7),
        );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(children: [
        Positioned(
            top: 0, left: b, child: arrow(Btn.up, Icons.keyboard_arrow_up)),
        Positioned(
            bottom: 0,
            left: b,
            child: arrow(Btn.down, Icons.keyboard_arrow_down)),
        Positioned(
            top: b, left: 0, child: arrow(Btn.left, Icons.keyboard_arrow_left)),
        Positioned(
            top: b,
            right: 0,
            child: arrow(Btn.right, Icons.keyboard_arrow_right)),
      ]),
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
    Widget round(Btn btn, String label) => _PadButton(
          input: input,
          btn: btn,
          size: d,
          shape: BoxShape.circle,
          color: const Color(0xFF8B2A3A),
          child: Text(label,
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
    Widget pill(Btn btn, String label) => Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => input.down(btn),
          onPointerUp: (_) => input.up(btn),
          onPointerCancel: (_) => input.up(btn),
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: height * 0.5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(height),
              border: Border.all(color: Colors.black, width: 2),
            ),
            child: Text(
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
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final h = box.maxHeight;
      final startH = (h * 0.12).clamp(20.0, 34.0);
      const vPad = 8.0;
      const gap = 6.0;
      final rowH = math.max(0.0, h - startH - gap - vPad * 2);
      final pad = math.min(rowH, (w - 16) * 0.48);
      return Padding(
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
    });
  }
}
