/// Hall da Fama e créditos após vencer o Campeão da Liga.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';
import 'gb.dart';
import 'fx/red_font.dart';

class EndingOverlay extends StatefulWidget {
  final GameController ctrl;
  const EndingOverlay({super.key, required this.ctrl});

  @override
  State<EndingOverlay> createState() => _EndingOverlayState();
}

class _EndingOverlayState extends State<EndingOverlay> {
  bool _credits = false;

  GameController get c => widget.ctrl;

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

  // Navega entre Hall da Fama e créditos com os botões.
  void _onBtn(Btn b) {
    if (!_credits && (b == Btn.a || b == Btn.right)) {
      AudioService.instance.sfx('sfx_select');
      setState(() => _credits = true);
      c.showCredits();
    } else if (_credits && (b == Btn.b || b == Btn.left)) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() => _credits = false);
      c.showHall();
    } else if (b == Btn.b && !_credits) {
      AudioService.instance.sfx('sfx_cancel');
      c.closeEnding();
    } else if (b == Btn.a && _credits) {
      AudioService.instance.sfx('sfx_select');
      c.closeEnding(toTitle: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GbScaled(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_credits) {
            c.closeEnding(toTitle: true);
          } else {
            setState(() => _credits = true);
            c.showCredits();
          }
        },
        child: GbBox(
          padding: const EdgeInsets.all(6),
          child: _credits ? _creditsPage() : _hallPage(),
        ),
      ),
    );
  }

  // Lê o time vencedor salvo no Hall da Fama.
  List<({String species, int level})> _teamOf(Map<String, dynamic>? hall) {
    final raw = (hall?['team'] as List?) ?? const [];
    final out = <({String species, int level})>[];
    for (final e in raw) {
      if (e is String) {
        out.add((species: e, level: 0));
      } else if (e is Map) {
        final species = e['species']?.toString() ?? '';
        if (species.isEmpty) continue;
        out.add((species: species, level: (e['level'] as num?)?.toInt() ?? 0));
      }
    }
    return out;
  }

  // Monta a página com dados do campeão e time.
  Widget _hallPage() {
    final hall = c.state.hallOfFame.isEmpty ? null : c.state.hallOfFame.last;
    final name = hall?['name']?.toString() ?? c.state.playerName;
    final team = _teamOf(hall);
    final time = hall?['time']?.toString() ?? '00:00';
    final date = hall?['date']?.toString() ?? '';
    final badges = (hall?['badges'] as num?)?.toInt() ?? c.state.badgeCount;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 144,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: RedText(Data.string('ending_hall', 'HALL DA FAMA'),
                    style: Gb.text(size: 16))),
            const SizedBox(height: 3),
            RedText(
                Data.format(
                    'ending_champion', {'name': name}, 'CAMPEÃO: $name'),
                style: Gb.text(size: 8)),
            if (date.isNotEmpty)
              RedText(
                Data.format('ending_date', {'date': date}, 'DATA: $date'),
                style: Gb.text(size: 7),
              ),
            RedText(
              Data.format(
                'ending_time',
                {'time': time, 'badges': '$badges'},
                'TEMPO: $time   INSÍGNIAS: $badges',
              ),
              style: Gb.text(size: 7.5),
            ),
            const SizedBox(height: 4),
            RedText(Data.string('ending_team', 'TIME VENCEDOR'),
                style: Gb.text(size: 8, color: Gb.mid)),
            const SizedBox(height: 2),
            for (var i = 0; i < team.length && i < 6; i++)
              if (Data.species[team[i].species] != null)
                Row(children: [
                  PixelImage(
                    Data.species[team[i].species]!.iconAsset,
                    size: 16,
                    palette: Data.species[team[i].species]!.palette,
                  ),
                  const SizedBox(width: 4),
                  RedText(
                    team[i].level > 0
                        ? '${Data.species[team[i].species]!.name.toUpperCase()} Nv${team[i].level}'
                        : Data.species[team[i].species]!.name.toUpperCase(),
                    style: Gb.text(size: 7.5),
                  ),
                ]),
            const SizedBox(height: 4),
            Center(
                child: RedText(
                    Data.string('ending_credits_hint', 'A: CRÉDITOS   B: SAIR'),
                    style: Gb.text(size: 7))),
          ],
        ),
      ),
    );
  }

  // Anima os sprites dos Pokémon nos créditos.
  Widget _parade() {
    const ids = [
      'bulbasaur',
      'charmander',
      'squirtle',
      'pikachu',
      'gengar',
      'nidorino',
      'jigglypuff',
      'mew',
    ];
    return ClipRect(
      child: SizedBox(
        height: 22,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1300),
          builder: (context, t, _) => Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (var i = 0; i < ids.length; i++)
                Positioned(
                  left: -20 + i * 22 + t * 36,
                  top: 1,
                  child: _paradeSprite(ids[i]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paradeSprite(String id) {
    final sp = Data.species[id];
    if (sp == null) return const SizedBox.shrink();
    return PaletteImage(
      asset: sp.frontAsset,
      width: 22,
      height: 22,
      palette: id == 'mew'
          ? Phase5Palettes.mew
          : (sp.palette ?? Phase5Palettes.titleLogo2),
    );
  }

  // Mostra título, texto de créditos e agradecimento.
  Widget _creditsPage() {
    final hall = c.state.hallOfFame.isEmpty ? null : c.state.hallOfFame.last;
    final champion = hall?['name']?.toString() ?? c.state.playerName;
    final date = hall?['date']?.toString() ?? '';
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 144,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PaletteImage(
              asset: 'assets/images/ui/credits_the_end.png',
              width: 56,
              height: 22,
              palette: Phase5Palettes.titleLogo2,
            ),
            RedText(Data.string('game_title', 'GPMON'),
                style: Gb.text(size: 14)),
            RedText(Data.string('ending_subtitle', 'UM RPG DE BOLSO'),
                style: Gb.text(size: 7, color: Gb.mid)),
            _parade(),
            RedText(
              Data.format(
                'ending_champion_league',
                {'champion': champion},
                'CAMPEÃO DA LIGA: $champion',
              ),
              style: Gb.text(size: 7.5),
            ),
            if (date.isNotEmpty)
              RedText('DATA: $date', style: Gb.text(size: 7, color: Gb.mid)),
            RedText(Data.string('ending_made', 'CRIADO COM FLUTTER + FLAME'),
                style: Gb.text(size: 7.5)),
            RedText(
                Data.string('ending_assets', 'SPRITES, MAPAS E ÁUDIO GERADOS'),
                style: Gb.text(size: 7.5)),
            RedText(Data.string('ending_tools', 'POR FERRAMENTAS DO PROJETO'),
                style: Gb.text(size: 7.5)),
            RedText(Data.string('ending_thanks', 'OBRIGADO POR JOGAR!'),
                style: Gb.text(size: 8)),
            const SizedBox(height: 2),
            Center(
                child: RedText(
                    Data.string('ending_title_hint', 'A: TÍTULO   B: VOLTAR'),
                    style: Gb.text(size: 7))),
          ],
        ),
      ),
    );
  }
}
