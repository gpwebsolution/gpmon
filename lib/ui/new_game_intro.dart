/// Intro do professor: gênero, nome do jogador e do rival.
///
/// Segue o fluxo FireRed: três falas do professor, escolha de gênero e um
/// teclado em grade para cada nome. Ao confirmar, o controlador cria o estado
/// definitivo e entra no mundo.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/models.dart';
import '../game/name_entry.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';
import 'gb.dart';

enum _Step { intro, gender, version, playerName, rivalName, ready }

class NewGameIntro extends StatefulWidget {
  final GameController ctrl;
  const NewGameIntro({super.key, required this.ctrl});

  @override
  State<NewGameIntro> createState() => _NewGameIntroState();
}

class _NewGameIntroState extends State<NewGameIntro> {
  _Step _step = _Step.intro;
  int _introPage = 0;
  int _gender = 0;
  int _version = 0; // 0 = Vermelho, 1 = Azul
  NameEntry _entry = NameEntry();
  String _playerName = '';
  String _rivalName = '';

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

  String get _playerAsset =>
      'assets/images/chars/gen1/${playerSpriteFor(_gender == 1 ? 'girl' : 'boy')}.png';

  void _onBtn(Btn b) {
    switch (_step) {
      case _Step.intro:
        _introBtn(b);
      case _Step.gender:
        _genderBtn(b);
      case _Step.version:
        _versionBtn(b);
      case _Step.playerName:
        _nameBtn(b, rival: false);
      case _Step.rivalName:
        _nameBtn(b, rival: true);
      case _Step.ready:
        _readyBtn(b);
    }
  }

  void _introBtn(Btn b) {
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select');
      if (_introPage < 2) {
        setState(() => _introPage++);
      } else {
        setState(() => _step = _Step.gender);
      }
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      if (_introPage > 0) {
        setState(() => _introPage--);
      } else {
        c.exitToTitle();
      }
    }
  }

  void _genderBtn(Btn b) {
    if (b == Btn.up || b == Btn.down || b == Btn.left || b == Btn.right) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _gender = 1 - _gender);
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _introPage = 2;
        _step = _Step.intro;
      });
      return;
    }
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select');
      setState(() => _step = _Step.version);
    }
  }

  void _versionBtn(Btn b) {
    if (b == Btn.up || b == Btn.down || b == Btn.left || b == Btn.right) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _version = 1 - _version);
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() => _step = _Step.gender);
      return;
    }
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select');
      setState(() {
        _entry = NameEntry();
        _step = _Step.playerName;
      });
    }
  }

  void _nameBtn(Btn b, {required bool rival}) {
    if (b == Btn.up) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _entry.move(-1, 0));
      return;
    }
    if (b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _entry.move(1, 0));
      return;
    }
    if (b == Btn.left) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _entry.move(0, -1));
      return;
    }
    if (b == Btn.right) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _entry.move(0, 1));
      return;
    }
    if (b == Btn.b) {
      if (_entry.text.isEmpty) {
        AudioService.instance.sfx('sfx_cancel');
        setState(() {
          if (rival) {
            _entry = NameEntry(text: _playerName);
            _step = _Step.playerName;
          } else {
            _step = _Step.version;
          }
        });
        return;
      }
      AudioService.instance.sfx('sfx_cancel');
      setState(() => _entry.deleteLast());
      return;
    }
    if (b != Btn.a) return;
    final cmd = _entry.press();
    if (cmd == NameEntryCommand.none) {
      AudioService.instance.sfx('sfx_cancel');
      return;
    }
    AudioService.instance.sfx('sfx_select');
    if (cmd != NameEntryCommand.ok) {
      setState(() {});
      return;
    }
    setState(() {
      if (rival) {
        _rivalName = _entry.text.trim();
        _step = _Step.ready;
      } else {
        _playerName = _entry.text.trim();
        _entry = NameEntry();
        _step = _Step.rivalName;
      }
    });
  }

  void _readyBtn(Btn b) {
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _entry = NameEntry(text: _rivalName);
        _step = _Step.rivalName;
      });
      return;
    }
    if (b != Btn.a) return;
    AudioService.instance.sfx('sfx_select');
    c.completeNewGame(
      playerName: _playerName,
      rivalName: _rivalName,
      gender: _gender == 1 ? 'girl' : 'boy',
      gameVersion: _version == 1 ? 'blue' : 'red',
    );
  }

  @override
  Widget build(BuildContext context) {
    return GbScaled(
      child: ColoredBox(
        color: Gb.bg,
        child: switch (_step) {
          _Step.intro => _introScreen(),
          _Step.gender => _genderScreen(),
          _Step.version => _versionScreen(),
          _Step.playerName => _nameScreen(rival: false),
          _Step.rivalName => _nameScreen(rival: true),
          _Step.ready => _readyScreen(),
        },
      ),
    );
  }

  Widget _introScreen() {
    final key = 'newgame_intro_${_introPage + 1}';
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(children: [
        SizedBox(
          height: 62,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PaletteImage(
                asset: 'assets/images/ui/intro_gengar.png',
                width: 140,
                height: 47,
                palette:
                    Data.species['gengar']?.palette ?? Phase5Palettes.purpleMon,
              ),
              Positioned(
                right: 8,
                bottom: 4,
                child: PaletteImage(
                  asset:
                      'assets/images/ui/intro_red_nidorino_${_introPage + 1}.png',
                  width: 34,
                  height: 34,
                  palette: Data.species['nidorino']?.palette ??
                      Phase5Palettes.purpleMon,
                ),
              ),
            ],
          ),
        ),
        GbBox(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: SizedBox(
            height: 42,
            width: double.infinity,
            child: Text(
              Data.string(key, ''),
              style: Gb.text(size: 8),
            ),
          ),
        ),
        const Spacer(),
        Text(
          'A AVANÇA   B VOLTA',
          style: Gb.text(size: 6, color: Gb.mid),
        ),
      ]),
    );
  }

  Widget _genderScreen() {
    Widget option(int index, String label, String asset) {
      final selected = _gender == index;
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
            color: selected ? Gb.shade : Colors.transparent,
            border: Border.all(color: selected ? Gb.ink : Gb.mid, width: 1),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _CharPortrait(asset, size: 28),
            const SizedBox(height: 2),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              selected ? const PixelCursor(size: 7) : const SizedBox(width: 7),
              Text(label, style: Gb.text(size: 7)),
            ]),
          ]),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(children: [
        GbBox(
          padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              Data.string('newgame_intro_3', ''),
              style: Gb.text(size: 7),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 3),
              decoration: BoxDecoration(
                color: _gender == 0 ? Gb.shade : Colors.transparent,
                border: Border.all(
                  color: _gender == 0 ? Gb.ink : Gb.mid,
                  width: 1,
                ),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const PaletteImage(
                  asset: 'assets/images/overworld/player_red.png',
                  width: 28,
                  height: 28,
                  palette: Phase5Palettes.redMon,
                ),
                const SizedBox(height: 2),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _gender == 0
                      ? const PixelCursor(size: 7)
                      : const SizedBox(width: 7),
                  Text(Data.string('newgame_boy', 'MENINO'),
                      style: Gb.text(size: 7)),
                ]),
              ]),
            ),
          ),
          option(1, Data.string('newgame_girl', 'MENINA'),
              'assets/images/chars/gen1/girl.png'),
        ]),
        const Spacer(),
        Text(
          'A CONFIRMA   B VOLTA',
          style: Gb.text(size: 6, color: Gb.mid),
        ),
      ]),
    );
  }

  Widget _versionScreen() {
    Widget option(int index, String label) {
      final selected = _version == index;
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Gb.shade : Colors.transparent,
            border: Border.all(color: selected ? Gb.ink : Gb.mid, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              selected ? const PixelCursor(size: 7) : const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: Gb.text(size: 7),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(children: [
        GbBox(
          padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              Data.string('newgame_version', ''),
              style: Gb.text(size: 7),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          option(0, Data.string('newgame_red', 'VERMELHO')),
          option(1, Data.string('newgame_blue', 'AZUL')),
        ]),
        const SizedBox(height: 4),
        SizedBox(
          height: 30,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 3; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: PaletteImage(
                    asset: 'assets/images/ui/intro_'
                        '${_version == 1 ? 'blue_jigglypuff' : 'red_nidorino'}_$i.png',
                    width: 26,
                    height: 26,
                    palette: _version == 1
                        ? (Data.species['jigglypuff']?.palette ??
                            Phase5Palettes.purpleMon)
                        : (Data.species['nidorino']?.palette ??
                            Phase5Palettes.purpleMon),
                  ),
                ),
            ],
          ),
        ),
        const Spacer(),
        Text(
          'A CONFIRMA   B VOLTA',
          style: Gb.text(size: 6, color: Gb.mid),
        ),
      ]),
    );
  }

  Widget _nameScreen({required bool rival}) {
    final title = Data.string(
      rival ? 'newgame_rival_name' : 'newgame_your_name',
      rival ? 'NOME DO RIVAL' : 'SEU NOME',
    );
    final text = _entry.text.isEmpty ? '_' : _entry.text;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(title, style: Gb.text(size: 8))),
          Text('${_entry.text.length}/$nameMaxLength',
              style: Gb.text(size: 6, color: Gb.mid)),
        ]),
        const SizedBox(height: 2),
        GbBox(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          child: Row(children: [
            rival
                ? _CharPortrait('assets/images/chars/gen1/blue.png', size: 16)
                : (_gender == 0
                    ? const PaletteImage(
                        asset: 'assets/images/overworld/player_redb.png',
                        width: 16,
                        height: 16,
                        palette: Phase5Palettes.redMon,
                      )
                    : _CharPortrait(_playerAsset, size: 16)),
            const SizedBox(width: 4),
            Expanded(
              child: AutoFitText(
                text,
                style: Gb.text(size: 10),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 3),
        for (var row = 0; row < _entry.rows; row++)
          Row(
            children: [
              for (var col = 0; col < nameColumns; col++)
                Expanded(
                  child: _GridKey(
                    label: nameCharPages[_entry.page][row * nameColumns + col],
                    selected: !_entry.actionRow &&
                        _entry.row == row &&
                        _entry.column == col,
                  ),
                ),
            ],
          ),
        const SizedBox(height: 2),
        Row(
          children: [
            for (var i = 0; i < nameActionKeys.length; i++)
              Expanded(
                child: _GridKey(
                  label: _actionLabel(nameActionKeys[i]),
                  selected: _entry.actionRow && _entry.action == i,
                ),
              ),
          ],
        ),
        const Spacer(),
        Text(
          Data.string(
            'newgame_name_hint',
            'Escolha as letras e confirme em OK.',
          ),
          style: Gb.text(size: 5, color: Gb.mid),
        ),
      ]),
    );
  }

  String _actionLabel(String key) => switch (key) {
        'page' => Data.string('newgame_page', 'PÁGINA'),
        'space' => Data.string('newgame_space', 'ESPAÇO'),
        'delete' => Data.string('newgame_delete', 'APAGAR'),
        _ => Data.string('newgame_ok', 'OK'),
      };

  Widget _readyScreen() {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(children: [
        const SizedBox(
          height: 62,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PaletteImage(
                asset: 'assets/images/overworld/pokedex.png',
                width: 24,
                height: 48,
                palette: Phase5Palettes.townMap,
              ),
              SizedBox(width: 6),
              PaletteImage(
                asset: 'assets/images/overworld/player_shrink1.png',
                width: 34,
                height: 34,
                palette: Phase5Palettes.redMon,
              ),
              SizedBox(width: 2),
              PaletteImage(
                asset: 'assets/images/overworld/player_shrink2.png',
                width: 30,
                height: 30,
                palette: Phase5Palettes.redMon,
              ),
            ],
          ),
        ),
        GbBox(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              Data.format(
                'newgame_ready',
                {'name': _playerName},
                'Tudo pronto, $_playerName! Sua aventura começa agora.',
              ),
              style: Gb.text(size: 8),
            ),
          ),
        ),
        const Spacer(),
        Text(
          'A COMEÇAR   B VOLTA',
          style: Gb.text(size: 6, color: Gb.mid),
        ),
      ]),
    );
  }
}

class _GridKey extends StatelessWidget {
  final String label;
  final bool selected;
  const _GridKey({required this.label, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 12,
      margin: const EdgeInsets.all(0.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? Gb.ink : Gb.bg,
        border: Border.all(color: selected ? Gb.ink : Gb.mid, width: 0.5),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: Gb.text(
            size: label.length > 1 ? 5 : 7, color: selected ? Gb.bg : Gb.ink),
      ),
    );
  }
}

/// Mostra o primeiro quadro (parado, olhando para baixo) de uma folha 16×16.
class _CharPortrait extends StatelessWidget {
  final String asset;
  final double size;
  const _CharPortrait(this.asset, {required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: 0,
              top: 0,
              width: size * 8,
              height: size,
              child: Image.asset(
                asset,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
                isAntiAlias: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
