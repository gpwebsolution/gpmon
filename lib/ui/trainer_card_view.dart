/// Ficha do Treinador com sprites nativos do Pokémon Red.
library;

import 'package:flutter/material.dart';
import '../game/data.dart';
import '../game/models.dart';
import 'fx/native_sheet.dart';
import 'fx/palette.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';
import 'gb.dart';
import 'fx/red_font.dart';

class TrainerCardView extends StatelessWidget {
  final GameState state;
  const TrainerCardView({super.key, required this.state});

  // Calcula o tempo de jogo em horas e minutos.
  String _time() {
    final hours = state.playTimeSeconds ~/ 3600;
    final minutes = (state.playTimeSeconds % 3600) ~/ 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final time = _time();
    // Monta a ficha com dados, insígnias e equipe.
    return SizedBox(
      width: 160,
      height: 144,
      child: Container(
        decoration: BoxDecoration(
          color: PaletteService.colorOf(context, Gb.bg),
          border: Border.all(
              color: PaletteService.colorOf(context, Gb.ink), width: 2),
        ),
        child: Stack(children: [
          Positioned(
            left: 94,
            top: 10,
            child: PaletteImage(
              asset: 'assets/images/overworld/player_red.png',
              width: 56,
              height: 56,
              palette: Phase5Palettes.redMon,
            ),
          ),
          // Moldura nativa (tiles de trainer_info.png) como ornamento.
          Positioned(
            right: 4,
            top: 5,
            child: NativeSheetImage(
              asset: 'assets/images/ui/trainer_info.png',
              palette: Phase5Palettes.mew,
              srcX: 0,
              srcY: 0,
              srcW: 24,
              srcH: 24,
              width: 16,
              height: 16,
            ),
          ),
          Positioned(
            left: 6,
            top: 4,
            right: 28,
            child: RedText(Data.string('card_title', 'FICHA DO TREINADOR'),
                style: Gb.text(size: 7.5)),
          ),
          Positioned(
            left: 7,
            top: 15,
            width: 86,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AutoFitText(state.playerName, style: Gb.text(size: 9)),
              AutoFitText(
                Data.format(
                  'card_id',
                  {'id': state.trainerId.toString().padLeft(5, '0')},
                  'ID No.${state.trainerId.toString().padLeft(5, '0')}',
                ),
                style: Gb.text(size: 6.5, color: Gb.mid),
              ),
              const SizedBox(height: 1),
              RedText('¥${state.money}', style: Gb.text(size: 7.5)),
              AutoFitText(
                Data.format('card_time', {'time': time}, 'TEMPO: $time'),
                style: Gb.text(size: 6.5),
              ),
              AutoFitText(
                Data.format(
                  'card_dex',
                  {
                    'seen': '${state.dexSeen.length}',
                    'caught': '${state.dexOwned.length}',
                  },
                  'GPDEX: ${state.dexSeen.length} vistos / '
                      '${state.dexOwned.length} capt.',
                ),
                style: Gb.text(size: 6),
              ),
            ]),
          ),
          // Fundo branco nativo dos nomes de líderes.
          Positioned(
            left: 6,
            top: 75,
            child: NativeSheetImage(
              asset: 'assets/images/ui/blank_leader_names.png',
              palette: Phase5Palettes.mew,
              srcX: 0,
              srcY: 0,
              srcW: 16,
              srcH: 8,
              width: 148,
              height: 2,
            ),
          ),
          Positioned(
            left: 7,
            top: 77,
            child: Row(children: [
              NativeSheetImage(
                asset: 'assets/images/ui/circle_tile.png',
                palette: Phase5Palettes.mew,
                srcX: 0,
                srcY: 0,
                srcW: 8,
                srcH: 8,
                width: 8,
                height: 8,
              ),
              const SizedBox(width: 2),
              RedText(
                Data.format(
                  'card_badges',
                  {'count': '${state.badgeCount}'},
                  'INSÍGNIAS: ${state.badgeCount}/8',
                ),
                style: Gb.text(size: 7),
              ),
              const SizedBox(width: 2),
              NativeSheetImage(
                asset: 'assets/images/ui/circle_tile.png',
                palette: Phase5Palettes.mew,
                srcX: 0,
                srcY: 0,
                srcW: 8,
                srcH: 8,
                width: 8,
                height: 8,
              ),
            ]),
          ),
          Positioned(
            left: 10,
            right: 6,
            top: 88,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Mostra as quatro primeiras insígnias em uma linha.
                for (var i = 0; i < 4; i++) _badgeCell(i),
              ],
            ),
          ),
          Positioned(
            left: 10,
            right: 6,
            top: 107,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 4; i < 8; i++) _badgeCell(i),
              ],
            ),
          ),
          Positioned(
            left: 6,
            right: 6,
            bottom: 5,
            child: Row(children: [
              Expanded(
                child: AutoFitText(
                  Data.format(
                    'card_team',
                    {'count': '${state.team.length}'},
                    'EQUIPE: ${state.team.length}/6',
                  ),
                  style: Gb.text(size: 5.5),
                ),
              ),
              Expanded(
                child: AutoFitText(
                  Data.format(
                    'card_hall',
                    {'count': '${state.hallOfFame.length}'},
                    'HALL DA FAMA: ${state.hallOfFame.length}',
                  ),
                  style: Gb.text(size: 5.5),
                  align: TextAlign.right,
                ),
              ),
            ]),
          ),
          Positioned(
            right: 6,
            bottom: 13,
            child: RedText(Data.string('card_hint', 'B: voltar'),
                style: Gb.text(size: 5.5, color: Gb.mid)),
          ),
        ]),
      ),
    );
  }

  // Desenha o número e o sprite de uma insígnia.
  Widget _badgeCell(int i) {
    final owned = state.hasBadge(i);
    final spriteRow = i * 2 + (owned ? 1 : 0);
    return SizedBox(
      width: 34,
      height: 19,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        NativeSheetImage(
          asset: 'assets/images/ui/badge_numbers.png',
          palette: Phase5Palettes.mew,
          srcX: (i % 2) * 8.0,
          srcY: (i ~/ 2) * 8.0,
          srcW: 8,
          srcH: 8,
          width: 7,
          height: 7,
        ),
        const SizedBox(width: 1),
        NativeSheetImage(
          asset: 'assets/images/ui/badges.png',
          palette: _badgePalette(i),
          srcX: 0,
          srcY: spriteRow * 16.0,
          srcW: 16,
          srcH: 16,
          width: 16,
          height: 16,
        ),
      ]),
    );
  }

  // Escolhe a paleta de cores de cada insígnia.
  List<Color> _badgePalette(int badge) => switch (badge) {
        0 => Phase5Palettes.mew,
        1 => Phase5Palettes.badge,
        2 => Phase5Palettes.yellowMon,
        3 => Phase5Palettes.badge,
        4 => Phase5Palettes.redMon,
        5 => Phase5Palettes.yellowMon,
        6 => Phase5Palettes.redMon,
        _ => Phase5Palettes.badge,
      };
}
