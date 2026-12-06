/// Hall da Fama e créditos após vencer os dois ginásios.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import 'gb.dart';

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

  void _onBtn(Btn b) {
    if (!_credits && (b == Btn.a || b == Btn.right)) {
      AudioService.instance.sfx('sfx_select');
      setState(() => _credits = true);
      c.showCredits();
    } else if (_credits && (b == Btn.b || b == Btn.left)) {
      AudioService.instance.sfx('sfx_move');
      setState(() => _credits = false);
      c.showHall();
    } else if (b == Btn.b && !_credits) {
      AudioService.instance.sfx('sfx_move');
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

  Widget _hallPage() {
    final hall = c.state.hallOfFame.isEmpty ? null : c.state.hallOfFame.last;
    final name = hall?['name']?.toString() ?? c.state.playerName;
    final team = (hall?['team'] as List?)?.cast<String>() ?? const <String>[];
    final time = hall?['time']?.toString() ?? '00:00';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: Text('HALL DA FAMA', style: Gb.text(size: 11))),
        const SizedBox(height: 4),
        Text('CAMPEÃO: $name', style: Gb.text(size: 8)),
        Text('TEMPO: $time   INSÍGNIAS: 2', style: Gb.text(size: 7.5)),
        const SizedBox(height: 5),
        Text('TIME VENCEDOR', style: Gb.text(size: 8, color: Gb.mid)),
        const SizedBox(height: 2),
        for (var i = 0; i < team.length && i < 6; i++)
          Row(children: [
            PixelImage(Data.species[team[i]]!.frontAsset, size: 20),
            const SizedBox(width: 4),
            Text(Data.species[team[i]]!.name.toUpperCase(),
                style: Gb.text(size: 8)),
          ]),
        const Spacer(),
        Center(child: Text('A: CRÉDITOS   B: SAIR', style: Gb.text(size: 7))),
      ],
    );
  }

  Widget _creditsPage() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('GPMON', style: Gb.text(size: 16)),
        const SizedBox(height: 3),
        Text('UM RPG DE BOLSO', style: Gb.text(size: 8, color: Gb.mid)),
        const SizedBox(height: 8),
        Text('CRIADO COM FLUTTER + FLAME', style: Gb.text(size: 7.5)),
        Text('SPRITES, MAPAS E ÁUDIO GERADOS', style: Gb.text(size: 7.5)),
        Text('POR FERRAMENTAS DO PROJETO', style: Gb.text(size: 7.5)),
        const SizedBox(height: 8),
        Text('OBRIGADO POR JOGAR!', style: Gb.text(size: 9)),
        const Spacer(),
        Center(child: Text('A: TÍTULO   B: VOLTAR', style: Gb.text(size: 7))),
      ],
    );
  }
}
