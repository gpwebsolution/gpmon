/// Tela da loja: comprar, vender e sair, no estilo Game Boy.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/models.dart';
import '../game/shop_logic.dart';
import 'gb.dart';
import 'fx/palette.dart';
import 'fx/red_font.dart';

enum _ShopPhase { menu, list, quantity, confirm, done }

class ShopOverlay extends StatefulWidget {
  final GameController ctrl;
  final ShopDef shop;
  const ShopOverlay({super.key, required this.ctrl, required this.shop});

  @override
  State<ShopOverlay> createState() => _ShopOverlayState();
}

class _ShopOverlayState extends State<ShopOverlay> {
  late final ShopLogic _logic = ShopLogic(
    shop: widget.shop,
    state: widget.ctrl.state,
  );

  _ShopPhase _phase = _ShopPhase.menu;
  bool _buying = true;
  int _cursor = 0;
  int _qty = 1;
  int _flash = 0;
  String _message = '';
  String? _lastItemId;

  GameController get c => widget.ctrl;
  GameState get s => c.state;

  List<String> get _ids {
    if (_buying) {
      return [for (final e in _logic.availableEntries) e.item];
    }
    final out = <String>[];
    for (final entry in s.items.entries) {
      if (entry.value > 0 && _logic.canSell(entry.key)) out.add(entry.key);
    }
    out.sort();
    return out;
  }

  List<String> get _menu => [
        Data.string('shop_buy', 'COMPRAR'),
        Data.string('shop_sell', 'VENDER'),
        Data.string('shop_exit', 'SAIR'),
      ];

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

  int get _maxQty {
    final id = _selected;
    if (id == null) return 0;
    return _buying ? _logic.maxBuy(id) : _logic.maxSell(id);
  }

  String? get _selected {
    final ids = _ids;
    if (ids.isEmpty) return null;
    final i = _cursor.clamp(0, ids.length - 1);
    return ids[i];
  }

  // Encaminha os botões conforme a fase da loja.
  void _onBtn(Btn b) {
    switch (_phase) {
      case _ShopPhase.menu:
        _menuInput(b);
      case _ShopPhase.list:
        _listInput(b);
      case _ShopPhase.quantity:
        _qtyInput(b);
      case _ShopPhase.confirm:
        _confirmInput(b);
      case _ShopPhase.done:
        if (b == Btn.a || b == Btn.b) {
          AudioService.instance.sfx('sfx_select');
          setState(() {
            _phase = _ShopPhase.list;
            _message = '';
          });
        }
    }
  }

  // Move o menu principal e escolhe comprar, vender ou sair.
  void _menuInput(Btn b) {
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _cursor =
            (_cursor + (b == Btn.up ? -1 : 1) + _menu.length) % _menu.length;
      });
      return;
    }
    if (b == Btn.a) _selectMenu(_cursor);
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      c.closeShop();
    }
  }

  // Abre a lista de compra ou venda.
  void _selectMenu(int i) {
    AudioService.instance.sfx('sfx_select');
    if (i == 2) {
      c.closeShop();
      return;
    }
    setState(() {
      _buying = i == 0;
      _phase = _ShopPhase.list;
      _cursor = 0;
      _message = _ids.isEmpty
          ? (_buying
              ? Data.string('shop_empty_buy', 'A loja está vazia.')
              : Data.string('shop_empty_sell', 'Nada para vender.'))
          : '';
    });
  }

  // Navega pela lista de itens e inicia a quantidade.
  void _listInput(Btn b) {
    final ids = _ids;
    if (ids.isEmpty) {
      if (b == Btn.b) {
        AudioService.instance.sfx('sfx_cancel');
        setState(() {
          _phase = _ShopPhase.menu;
          _cursor = 0;
          _message = '';
        });
      }
      return;
    }
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _cursor = (_cursor + (b == Btn.up ? -1 : 1) + ids.length) % ids.length;
      });
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _phase = _ShopPhase.menu;
        _cursor = 0;
        _message = '';
      });
      return;
    }
    if (b == Btn.a) _startQuantity();
  }

  // Verifica limites e abre a escolha de quantidade.
  void _startQuantity() {
    final id = _selected;
    if (id == null) return;
    final maxQty = _buying ? _logic.maxBuy(id) : _logic.maxSell(id);
    if (maxQty <= 0) {
      AudioService.instance.sfx('sfx_menu_error');
      setState(() {
        _message = _buying
            ? (_logic.spaceFor(id) <= 0
                ? Data.string('shop_limit', 'Você já tem 99 unidades.')
                : Data.string(
                    'shop_no_money', 'Você não tem dinheiro suficiente.'))
            : Data.string('shop_no_item', 'Você não tem esse item.');
      });
      return;
    }
    AudioService.instance.sfx('sfx_select');
    setState(() {
      _phase = _ShopPhase.quantity;
      _qty = 1;
      _message = '';
    });
  }

  // Ajusta a quantidade de itens e confirma ou volta.
  void _qtyInput(Btn b) {
    final maxQty = _maxQty;
    if (maxQty <= 0) {
      _startQuantity();
      return;
    }
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _qty = (_qty + (b == Btn.up ? 1 : -1)).clamp(1, maxQty);
      });
      return;
    }
    if (b == Btn.right || b == Btn.left) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _qty = (_qty + (b == Btn.right ? 10 : -10)).clamp(1, maxQty);
      });
      return;
    }
    if (b == Btn.select) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _qty = maxQty);
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _phase = _ShopPhase.list;
        _qty = 1;
      });
      return;
    }
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select');
      setState(() => _phase = _ShopPhase.confirm);
    }
  }

  // Confirma ou cancela a compra ou venda.
  void _confirmInput(Btn b) {
    if (b == Btn.up || b == Btn.down || b == Btn.left || b == Btn.right) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _cursor = _cursor == 0 ? 1 : 0);
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() => _phase = _ShopPhase.quantity);
      return;
    }
    if (b != Btn.a) return;
    if (_cursor != 0) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() => _phase = _ShopPhase.quantity);
      return;
    }
    final id = _selected;
    if (id == null) return;
    final result = _buying ? _logic.buy(id, _qty) : _logic.sell(id, _qty);
    AudioService.instance.sfx(result.ok ? 'sfx_coin' : 'sfx_menu_error');
    setState(() {
      _phase = _ShopPhase.done;
      _message = result.message;
      _lastItemId = id;
      _qty = 1;
      _cursor = 0;
      if (result.ok) _flash++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GbScaled(
      child: Stack(children: [
        Positioned.fill(
          bottom: _message.isNotEmpty ? 26 : 0,
          child: GbBox(
            padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                Divider(
                  height: 7,
                  thickness: 1,
                  color: PaletteService.colorOf(context, Gb.mid),
                ),
                Expanded(child: _body()),
              ],
            ),
          ),
        ),
        if (_message.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 24,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _onBtn(Btn.a),
              child: GbBox(
                padding: const EdgeInsets.fromLTRB(5, 4, 5, 2),
                child: RedText(_message, style: Gb.text(size: 8)),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _header() {
    return Row(children: [
      Expanded(
        child: AutoFitText(widget.shop.name.toUpperCase(),
            style: Gb.text(size: 8)),
      ),
      TweenAnimationBuilder<double>(
        key: ValueKey(_flash),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 350),
        builder: (context, t, child) => RedText('¥${s.money}',
            style: Gb.text(
                size: 8, color: Color.lerp(Gb.mid, Gb.ink, t) ?? Gb.ink)),
      ),
    ]);
  }

  Widget _body() {
    switch (_phase) {
      case _ShopPhase.menu:
        return _menuBody();
      case _ShopPhase.list:
        return _listBody();
      case _ShopPhase.quantity:
        return _quantityBody();
      case _ShopPhase.confirm:
        return _confirmBody();
      case _ShopPhase.done:
        final item = _lastItemId == null ? null : Data.items[_lastItemId];
        return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (item != null) PixelImage(item.iconAsset, size: 24),
            if (item != null) const SizedBox(height: 4),
            RedText(_message,
                textAlign: TextAlign.center, style: Gb.text(size: 9)),
          ]),
        );
    }
  }

  Widget _menuBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        for (var i = 0; i < _menu.length; i++)
          MenuRow(
            label: _menu[i],
            selected: i == _cursor,
            height: 15,
            onTap: () {
              setState(() => _cursor = i);
              _selectMenu(i);
            },
          ),
        const Spacer(),
        RedText(Data.string('shop_welcome', 'Bem-vindo! O que deseja?'),
            style: Gb.text(size: 7.5)),
      ],
    );
  }

  Widget _listBody() {
    final ids = _ids;
    if (ids.isEmpty) {
      return Center(
        child: RedText(
          _buying
              ? Data.string('shop_empty_buy', 'A loja está vazia.')
              : Data.string('shop_empty_sell', 'Nada para vender.'),
          style: Gb.text(size: 8),
        ),
      );
    }
    final start = (_cursor - 3).clamp(0, (ids.length - 6).clamp(0, ids.length));
    final visible = ids.skip(start).take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < visible.length; i++)
          _itemRow(visible[i], start + i),
        const Spacer(),
        RedText(
          _buying
              ? Data.string('shop_buy_hint', 'COMPRAR  A: escolher')
              : Data.string('shop_sell_hint', 'VENDER  A: escolher'),
          style: Gb.text(size: 7, color: Gb.mid),
        ),
      ],
    );
  }

  Widget _itemRow(String id, int index) {
    final item = Data.items[id];
    final sel = index == _cursor;
    final count = s.itemCount(id);
    final price = _buying ? _logic.priceOf(id) : _logic.sellPrice(id);
    final icon = item?.iconAsset ?? 'assets/images/items/potion.png';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _cursor = index);
        _startQuantity();
      },
      child: Container(
        height: 15,
        color: sel ? PaletteService.colorOf(context, Gb.shade) : null,
        child: Row(children: [
          SizedBox(width: 8, child: sel ? const PixelCursor(size: 7) : null),
          PixelImage(icon, size: 13),
          const SizedBox(width: 3),
          Expanded(
            child: AutoFitText(
              '${item?.name ?? id}  x$count',
              style: Gb.text(size: 7.5),
            ),
          ),
          RedText('¥$price', style: Gb.text(size: 7.5)),
        ]),
      ),
    );
  }

  Widget _quantityBody() {
    final id = _selected;
    if (id == null) return const SizedBox.shrink();
    final item = Data.items[id];
    final unit = _buying ? _logic.priceOf(id) : _logic.sellPrice(id);
    final total = unit * _qty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          PixelImage(item?.iconAsset ?? 'assets/images/items/potion.png',
              size: 15),
          const SizedBox(width: 4),
          Expanded(
            child: AutoFitText(item?.name.toUpperCase() ?? id.toUpperCase(),
                style: Gb.text(size: 9)),
          ),
        ]),
        RedText(
            _buying
                ? Data.format(
                    'shop_unit_buy',
                    {'price': '$unit'},
                    'Preço unitário: ¥$unit',
                  )
                : Data.format(
                    'shop_unit_sell',
                    {'price': '$unit'},
                    'Venda unitária: ¥$unit',
                  ),
            style: Gb.text(size: 7.5)),
        const Spacer(),
        Center(
          child: RedText(
              Data.format(
                'shop_quantity',
                {'qty': '$_qty'},
                'QUANTIDADE  $_qty',
              ),
              style: Gb.text(size: 11, color: Gb.mid)),
        ),
        const Spacer(),
        Row(children: [
          RedText(Data.string('shop_total', 'TOTAL'), style: Gb.text(size: 8)),
          const Spacer(),
          RedText('¥$total', style: Gb.text(size: 9)),
        ]),
        RedText(
            Data.string(
              'shop_qty_hint',
              '↑↓ ±1   ←→ ±10   SELECT tudo',
            ),
            style: Gb.text(size: 7, color: Gb.mid)),
      ],
    );
  }

  Widget _confirmBody() {
    final id = _selected;
    if (id == null) return const SizedBox.shrink();
    final item = Data.items[id];
    final unit = _buying ? _logic.priceOf(id) : _logic.sellPrice(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          PixelImage(item?.iconAsset ?? 'assets/images/items/potion.png',
              size: 15),
          const SizedBox(width: 4),
          Expanded(
            child: RedText(
              _buying
                  ? Data.format(
                      'shop_confirm_buy',
                      {'item': item?.name ?? id, 'qty': '$_qty'},
                      'Comprar ${item?.name ?? id} x$_qty?',
                    )
                  : Data.format(
                      'shop_confirm_sell',
                      {'item': item?.name ?? id, 'qty': '$_qty'},
                      'Vender ${item?.name ?? id} x$_qty?',
                    ),
              maxLines: 2,
              style: Gb.text(size: 8.5),
            ),
          ),
        ]),
        RedText(
          Data.format(
            'shop_confirm_total',
            {'total': '${unit * _qty}'},
            'Total: ¥${unit * _qty}',
          ),
          style: Gb.text(size: 8),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < 2; i++)
          MenuRow(
            label:
                i == 0 ? Data.string('yes', 'SIM') : Data.string('no', 'NÃO'),
            selected: i == _cursor,
            height: 15,
            onTap: () {
              setState(() => _cursor = i);
              _confirmInput(Btn.a);
            },
          ),
      ],
    );
  }
}
