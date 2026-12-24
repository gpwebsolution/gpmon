part of '../battle_overlay.dart';

/// Entrada do menu MOCHILA da batalha (medicina, esfera ou voltar).
class _BagEntry {
  final String label;
  final String desc;
  final String? iconAsset;
  final String? medicineId;
  final String? ballId;
  final bool back;
  const _BagEntry({
    required this.label,
    required this.desc,
    this.iconAsset,
    this.medicineId,
    this.ballId,
    this.back = false,
  });
}

// Lógica da mochila: monta itens, cursor e seleção.
extension _BattleBag on _BattleOverlayState {
  String get _bagDesc => _bagSelected?.desc ?? '';

  static const int _bagRows = 4;

  // Lista medicamentos, esferas e opção de voltar.
  List<_BagEntry> get _bagEntries {
    if (b.isOldManTutorial) {
      final ball = Data.items['poke_ball'];
      return [
        _BagEntry(
          label:
              '${(ball?.name ?? 'POKé BOLA').toUpperCase()} x${Battle.oldManBallCount}',
          desc: ball?.desc ?? '',
          iconAsset: ball?.iconAsset,
          ballId: 'poke_ball',
        ),
      ];
    }
    final out = <_BagEntry>[];
    for (final item in Data.items.values) {
      final n = b.state.itemCount(item.id);
      if (n <= 0) continue;
      final kind = item.effect['kind'] as String? ?? 'heal';
      if (item.isMedicine &&
          (kind == 'heal' || kind == 'status' || kind == 'revive')) {
        out.add(_BagEntry(
          label: '${item.name.toUpperCase()} x$n',
          desc: item.desc,
          iconAsset: item.iconAsset,
          medicineId: item.id,
        ));
      } else if (item.isBall) {
        out.add(_BagEntry(
          label: '${item.name.toUpperCase()} x$n',
          desc: item.desc,
          iconAsset: item.iconAsset,
          ballId: item.id,
        ));
      }
    }
    out.add(_BagEntry(
      label: Data.string('battle_back', 'VOLTAR'),
      desc: Data.string('battle_back_desc', 'Voltar ao menu.'),
      back: true,
    ));
    return out;
  }

  // Calcula o início da janela visível da lista.
  int get _bagStart {
    final maxStart = max(0, _bagEntries.length - _bagRows);
    return (_cursor - (_bagRows - 1)).clamp(0, maxStart);
  }

  List<_BagEntry> get _bagView {
    final all = _bagEntries;
    final start = _bagStart;
    final end = min(all.length, start + _bagRows);
    return all.sublist(start, end);
  }

  _BagEntry? get _bagSelected {
    final all = _bagEntries;
    if (all.isEmpty) return null;
    return all[_cursor.clamp(0, all.length - 1)];
  }

  // Usa o item escolhido ou volta ao menu principal.
  void _selectBag() {
    final all = _bagEntries;
    if (_cursor < 0 || _cursor >= all.length) return;
    final entry = all[_cursor];
    if (entry.back) {
      _toMain();
      return;
    }
    if (entry.medicineId != null) {
      final id = entry.medicineId!;
      final name =
          Data.items[id]?.name ?? Data.string('battle_default_item', 'Item');
      if (b.state.itemCount(id) <= 0) {
        _setState(() => _text.value = Data.format(
              'battle_no_item',
              {'name': name},
              'Você não tem $name!',
            ));
        return;
      }
      _pendingItem = id;
      _setState(() {
        _phase = _Phase.bagTarget;
        _cursor = b.playerIdx;
        _text.value = Data.format(
          'battle_use_on_who',
          {'name': name},
          'Usar $name em quem?',
        );
      });
      return;
    }
    if (entry.ballId != null) {
      _play(b.useBall(entry.ballId!));
    }
  }
}
