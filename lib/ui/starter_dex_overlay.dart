/// Ficha do inicial exibida no StarterDex do Laboratório do Carvalho.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import 'fx/creature_sprite.dart';
import 'fx/palette.dart';
import 'fx/red_font.dart';
import 'gb.dart';

class StarterDexOverlay extends StatefulWidget {
  final GameController ctrl;
  final String species;
  const StarterDexOverlay({
    super.key,
    required this.ctrl,
    required this.species,
  });

  @override
  State<StarterDexOverlay> createState() => _StarterDexOverlayState();
}

class _StarterDexOverlayState extends State<StarterDexOverlay> {
  GameController get c => widget.ctrl;

  // Escuta os botões enquanto esta ficha estiver aberta.
  @override
  void initState() {
    super.initState();
    c.input.push(_onBtn);
  }

  @override
  void dispose() {
    c.input.remove(_onBtn);
    super.dispose();
  }

  // Fecha a ficha tocando o som de confirmar ou cancelar.
  void _close({required bool confirm}) {
    AudioService.instance.sfx(confirm ? 'sfx_select' : 'sfx_cancel');
    c.closeStarterDex();
  }

  // Botão A confirma; botão B volta sem confirmar.
  void _onBtn(Btn b) {
    if (b == Btn.a) {
      _close(confirm: true);
    } else if (b == Btn.b) {
      _close(confirm: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sp = Data.species[widget.species];
    if (sp == null) return const SizedBox.shrink();
    // Toque na ficha equivale a confirmar a escolha.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _close(confirm: true),
      child: GbScaled(
        child: GbBox(
          padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mostra número e nome da espécie no topo.
              Row(children: [
                RedText('№${sp.dexName}', style: Gb.text(size: 8)),
                const SizedBox(width: 4),
                Expanded(
                  child: AutoFitText(
                    sp.name.toUpperCase(),
                    style: Gb.text(size: 8),
                  ),
                ),
              ]),
              Divider(
                height: 6,
                thickness: 1,
                color: PaletteService.colorOf(context, Gb.mid),
              ),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 62,
                  child: Column(children: [
                    CreatureSprite(
                      asset: sp.frontAsset,
                      size: 56,
                      palette: sp.palette,
                    ),
                    AutoFitText(
                      sp.name.toUpperCase(),
                      align: TextAlign.center,
                      alignment: Alignment.center,
                      style: Gb.text(size: 7),
                    ),
                  ]),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final t in sp.types)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 1),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TypeBadge(t, fontSize: 5),
                          ),
                        ),
                      const SizedBox(height: 2),
                      AutoFitText(
                        Data.format(
                          'dex_category',
                          {'value': sp.category},
                          'Categoria: ${sp.category}',
                        ),
                        style: Gb.text(size: 7),
                      ),
                      AutoFitText(
                        Data.format(
                          'dex_height',
                          {'value': sp.height.toStringAsFixed(1)},
                          'Altura: ${sp.height.toStringAsFixed(1)} m',
                        ),
                        style: Gb.text(size: 7),
                      ),
                      AutoFitText(
                        Data.format(
                          'dex_weight',
                          {'value': sp.weight.toStringAsFixed(1)},
                          'Peso: ${sp.weight.toStringAsFixed(1)} kg',
                        ),
                        style: Gb.text(size: 7),
                      ),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 2),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 144,
                    child: RedText(sp.description, style: Gb.text(size: 7)),
                  ),
                ),
              ),
              RedText(
                Data.string(
                  'starter_dex_hint',
                  'A: confirmar   B: voltar',
                ),
                style: Gb.text(size: 7, color: Gb.mid),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
