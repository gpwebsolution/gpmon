/// Regras puras da loja (sem widgets), testáveis isoladamente.
library;

import 'dart:math';

import 'data.dart';
import 'models.dart';

/// Resultado de uma compra ou venda.
class ShopResult {
  final bool ok;
  final String message;
  const ShopResult(this.ok, this.message);

  const ShopResult.ok(this.message) : ok = true;
  const ShopResult.fail(this.message) : ok = false;
}

/// Sessão de loja: cada instância é ligada a um [ShopDef] e ao [GameState].
class ShopLogic {
  ShopLogic({required this.shop, required this.state});

  final ShopDef shop;
  final GameState state;

  // Limite de unidades do mesmo item na mochila.
  static const int maxPerItem = 99;

  /// Itens liberados pelo progresso (insígnias/flags). A ordem é preservada.
  List<ShopEntry> get availableEntries => [
        for (final e in shop.entries)
          if (state.badgeCount >= e.minBadges &&
              (e.flag == null || state.flags.contains(e.flag)))
            e,
      ];

  // Procura um item à venda pelo id.
  ShopEntry? entryFor(String itemId) {
    for (final e in availableEntries) {
      if (e.item == itemId) return e;
    }
    return null;
  }

  // Devolve o preço da loja ou o preço padrão do item.
  int priceOf(String itemId) =>
      entryFor(itemId)?.price ?? Data.items[itemId]?.price ?? 0;

  /// Preço unitário de venda: metade do preço, arredondado para baixo.
  int sellPrice(String itemId) {
    final base = priceOf(itemId);
    if (base <= 0) return 0;
    return max(1, base ~/ 2);
  }

  // Itens-chave não podem ser vendidos.
  bool isKeyItem(String itemId) {
    final item = Data.items[itemId];
    if (item == null) return true;
    return item.isKey || item.pocket == 'key' || item.price <= 0;
  }

  bool canSell(String itemId) {
    if (isKeyItem(itemId)) return false;
    return state.itemCount(itemId) > 0 && sellPrice(itemId) > 0;
  }

  /// Quantidade que ainda cabe no limite de 99 unidades.
  int spaceFor(String itemId) => maxPerItem - state.itemCount(itemId);

  /// Maior quantidade comprável com o dinheiro e o limite atuais.
  int maxBuy(String itemId) {
    final price = priceOf(itemId);
    if (price <= 0) return 0;
    final byMoney = state.money ~/ price;
    return min(spaceFor(itemId), byMoney);
  }

  int maxSell(String itemId) => isKeyItem(itemId) ? 0 : state.itemCount(itemId);

  // Valida limites e dinheiro antes de concluir a compra.
  ShopResult buy(String itemId, int qty) {
    if (qty <= 0) {
      return ShopResult.fail(_s('shop_cancel', 'Compra cancelada.'));
    }
    if (entryFor(itemId) == null) {
      return ShopResult.fail(
          _s('shop_unknown_item', 'Este item não está à venda.'));
    }
    if (state.itemCount(itemId) + qty > maxPerItem) {
      return ShopResult.fail(
          _s('shop_limit', 'Você não pode carregar mais de 99 unidades.'));
    }
    final total = priceOf(itemId) * qty;
    if (state.money < total) {
      return ShopResult.fail(
          _s('shop_no_money', 'Você não tem dinheiro suficiente.'));
    }
    state.spendMoney(total);
    state.addItem(itemId, qty);
    return ShopResult.ok(_s('shop_buy_thanks', 'Aqui está! Obrigado!'));
  }

  // Devolve metade do preço e atualiza o inventário.
  ShopResult sell(String itemId, int qty) {
    if (qty <= 0) {
      return ShopResult.fail(_s('shop_cancel', 'Venda cancelada.'));
    }
    if (isKeyItem(itemId)) {
      return ShopResult.fail(
          _s('shop_key_item', 'Você não pode vender um item importante.'));
    }
    if (state.itemCount(itemId) < qty) {
      return ShopResult.fail(
          _s('shop_no_item', 'Você não tem tantas unidades.'));
    }
    state.items[itemId] = state.itemCount(itemId) - qty;
    state.addMoney(sellPrice(itemId) * qty);
    return ShopResult.ok(_s('shop_sell_thanks', 'Obrigado pela venda!'));
  }

  String _s(String key, String fallback) => Data.string(key, fallback);
}
