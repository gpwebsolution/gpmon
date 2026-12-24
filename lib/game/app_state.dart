/// Máquina de estados de telas do app.
///
/// Substitui as flags soltas (inGame/modal) por uma pilha explícita:
/// title → overworld ⇄ battle/menu/dialog/shop/pc/dex → hallOfFame → credits.
library;

// Lista das telas que o jogo pode mostrar.
enum AppScreen {
  title,
  newGameIntro,
  overworld,
  battle,
  menu,
  dialog,
  slots,
  testPanel,
  shop,
  pc,
  dex,
  starterDex,
  nameRater,
  hallOfFame,
  credits,
}

// Pilha de telas para saber onde o jogador está.
class ScreenStack {
  final List<AppScreen> _screens;

  ScreenStack([AppScreen initial = AppScreen.title]) : _screens = [initial];

  AppScreen get top => _screens.last;
  bool get isEmpty => _screens.isEmpty;
  List<AppScreen> get screens => List.unmodifiable(_screens);

  bool contains(AppScreen screen) => _screens.contains(screen);

  // Abre uma nova tela colocando-a no topo da pilha.
  void push(AppScreen screen) => _screens.add(screen);

  // Fecha a tela atual e volta para a anterior, se possível.
  AppScreen? pop() {
    if (_screens.length <= 1) return null;
    return _screens.removeLast();
  }

  void resetTo(AppScreen screen) {
    _screens
      ..clear()
      ..add(screen);
  }

  /// Remove todas as telas modais acima do mundo.
  void backToWorld() {
    final idx = _screens.lastIndexOf(AppScreen.overworld);
    if (idx < 0) return;
    _screens.removeRange(idx + 1, _screens.length);
  }

  @override
  String toString() =>
      'ScreenStack(${_screens.map((e) => e.name).join(' > ')})';
}
