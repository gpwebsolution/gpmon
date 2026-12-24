import 'package:flutter/material.dart';

import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/name_entry.dart';
import 'fx/palette.dart';
import 'gb.dart';
import 'fx/red_font.dart';

// Tela para escolher um Pokémon e trocar o apelido.
class NameRaterOverlay extends StatefulWidget {
  final GameController ctrl;
  const NameRaterOverlay({super.key, required this.ctrl});

  @override
  State<NameRaterOverlay> createState() => _NameRaterOverlayState();
}

class _NameRaterOverlayState extends State<NameRaterOverlay> {
  int _cursor = 0;
  final NameEntry _entry = NameEntry();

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

  // Decide entre escolher o time ou editar o nome.
  void _onBtn(Btn b) {
    if (c.nameRaterRenameIndex != null) {
      _nameBtn(b);
    } else {
      _partyBtn(b);
    }
  }

  // Move o cursor pela equipe e confirma o Pokémon.
  void _partyBtn(Btn b) {
    final count = c.state.team.length;
    if (count == 0) {
      if (b == Btn.a || b == Btn.b) {
        AudioService.instance.sfx('sfx_cancel');
        c.cancelNameRater();
      }
      return;
    }
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _cursor = (_cursor + (b == Btn.up ? -1 : 1) + count) % count;
      });
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      c.cancelNameRater();
      return;
    }
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select');
      c.selectNameRaterMon(_cursor.clamp(0, count - 1));
    }
  }

  // Controla o teclado virtual para digitar o apelido.
  void _nameBtn(Btn b) {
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
    if (b == Btn.select) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _entry.cyclePage());
      return;
    }
    if (b == Btn.start) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _entry.focusOk());
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      if (_entry.text.isEmpty) {
        c.cancelNameRater();
      } else {
        setState(() => _entry.deleteLast());
      }
      return;
    }
    if (b != Btn.a) return;
    final cmd = _entry.press();
    if (cmd == NameEntryCommand.none) {
      AudioService.instance.sfx('sfx_cancel');
      return;
    }
    AudioService.instance.sfx('sfx_select');
    if (cmd == NameEntryCommand.ok) {
      c.submitNameRaterName(_entry.text.trim());
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return GbScaled(
      child: ColoredBox(
        color: PaletteService.colorOf(context, Gb.bg),
        child: c.nameRaterRenameIndex != null ? _nameScreen() : _partyScreen(),
      ),
    );
  }

  // Lista os Pokémon da equipe para escolher.
  Widget _partyScreen() {
    final team = c.state.team;
    final selected = team.isEmpty ? 0 : _cursor.clamp(0, team.length - 1);
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Column(children: [
        Row(children: [
          Expanded(
            child: RedText(Data.string('team', 'POKéMON'),
                style: Gb.text(size: 8)),
          ),
          if (team.isNotEmpty)
            RedText('${selected + 1}/${team.length}',
                style: Gb.text(size: 6, color: Gb.mid)),
        ]),
        const SizedBox(height: 2),
        Expanded(
          child: GbBox(
            padding: const EdgeInsets.all(2),
            child: team.isEmpty
                ? Center(
                    child: RedText(
                      Data.string('team_empty', 'Você ainda não tem POKéMON.'),
                      style: Gb.text(size: 7),
                    ),
                  )
                : Column(children: [
                    for (var i = 0; i < team.length; i++)
                      MenuRow(
                        label: team[i].name,
                        selected: i == selected,
                        height: 14,
                        onTap: () {
                          AudioService.instance.sfx('sfx_select');
                          setState(() => _cursor = i);
                          c.selectNameRaterMon(i);
                        },
                      ),
                  ]),
          ),
        ),
        const SizedBox(height: 2),
        RedText(
          Data.string('name_rater_party_hint', 'A AVALIAR   B VOLTAR'),
          style: Gb.text(size: 6, color: Gb.mid),
        ),
      ]),
    );
  }

  // Mostra o campo de texto e o teclado de letras.
  Widget _nameScreen() {
    final title = Data.string('name_rater_title', 'NOVO APELIDO');
    final text = _entry.text.isEmpty ? '_' : _entry.text;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Column(children: [
        Row(children: [
          Expanded(child: RedText(title, style: Gb.text(size: 8))),
          RedText('${_entry.text.length}/$nameMaxLength',
              style: Gb.text(size: 6, color: Gb.mid)),
        ]),
        const SizedBox(height: 2),
        GbBox(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          child: Row(children: [
            Expanded(
              child: AutoFitText(text, style: Gb.text(size: 10)),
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
        const SizedBox(height: 2),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: RedText(
              Data.string('name_rater_name_hint', 'A CONFIRMA   B APAGA'),
              style: Gb.text(size: 6, color: Gb.mid),
            ),
          ),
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
        color: PaletteService.colorOf(context, selected ? Gb.ink : Gb.bg),
        border: Border.all(
          color: PaletteService.colorOf(context, selected ? Gb.ink : Gb.mid),
          width: 0.5,
        ),
      ),
      child: RedText(
        label,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: Gb.text(
            size: label.length > 1 ? 5 : 7, color: selected ? Gb.bg : Gb.ink),
      ),
    );
  }
}
