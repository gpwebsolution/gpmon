/// Teclado em grade estilo FireRed para nome do jogador/rival.
///
/// A lógica é separada da UI para poder ser testada sem widgets. Cada página
/// tem 6 colunas × 5 linhas (30 caracteres) e uma linha de ações fixa:
/// `PÁGINA`, `ESPAÇO`, `APAGAR` e `OK`.
library;

// Limite de letras para nomes de jogador e rival.
const int nameMaxLength = 7;
const int nameColumns = 6;

// Caracteres disponíveis em cada página do teclado.
const List<List<String>> nameCharPages = [
  [
    'A', 'B', 'C', 'D', 'E', 'F', //
    'G', 'H', 'I', 'J', 'K', 'L', //
    'M', 'N', 'O', 'P', 'Q', 'R', //
    'S', 'T', 'U', 'V', 'W', 'X', //
    'Y', 'Z', '-', '.', ',', '?', //
  ],
  [
    'a', 'b', 'c', 'd', 'e', 'f', //
    'g', 'h', 'i', 'j', 'k', 'l', //
    'm', 'n', 'o', 'p', 'q', 'r', //
    's', 't', 'u', 'v', 'w', 'x', //
    'y', 'z', '-', '.', ',', '?', //
  ],
  [
    '0', '1', '2', '3', '4', '5', //
    '6', '7', '8', '9', '!', '?', //
    '#', r'$', '%', '&', '*', '/', //
    '+', '=', ':', ';', '(', ')', //
    "'", '"', '@', '_', '-', '.', //
  ],
];

const List<String> nameActionKeys = ['page', 'space', 'delete', 'ok'];

enum NameEntryCommand { char, page, space, delete, ok, none }

/// Cursor e texto do teclado em grade.
// Guarda texto, página e posição do cursor no teclado.
class NameEntry {
  String text;
  int page = 0;
  int row = 0;
  int column = 0;
  bool actionRow = false;
  int action = 3;

  NameEntry({this.text = ''});

  int get rows => nameCharPages[page].length ~/ nameColumns;
  String get cursorChar => nameCharPages[page][row * nameColumns + column];
  bool get atMax => text.length >= nameMaxLength;
  bool get canConfirm => text.trim().isNotEmpty;

  /// Move o cursor. `dr` = linhas, `dc` = colunas.
  void move(int dr, int dc) {
    if (!actionRow) {
      if (dc != 0) {
        column = (column + dc) % nameColumns;
      }
      if (dr < 0) {
        if (row > 0) {
          row--;
        } else {
          actionRow = true;
          action = action.clamp(0, nameActionKeys.length - 1);
        }
      } else if (dr > 0) {
        if (row < rows - 1) {
          row++;
        } else {
          actionRow = true;
          action = 3;
        }
      }
      return;
    }
    if (dc != 0) {
      action = (action + dc) % nameActionKeys.length;
    }
    if (dr < 0) {
      actionRow = false;
      row = rows - 1;
      column = column.clamp(0, nameColumns - 1);
    }
  }

  /// `SELECT` no Red alterna o conjunto de caracteres sem tirar o cursor
  /// da grade (ou da linha de ações).
  void cyclePage() {
    page = (page + 1) % nameCharPages.length;
    row = row.clamp(0, rows - 1);
  }

  /// `START` no Red leva o cursor direto para `OK`/fim do nome.
  void focusOk() {
    actionRow = true;
    action = 3;
  }

  /// Aplica a tecla atual e devolve o comando executado.
  NameEntryCommand press() {
    if (!actionRow) {
      if (atMax) return NameEntryCommand.none;
      text += cursorChar;
      return NameEntryCommand.char;
    }
    // Na linha de ações, cada posição executa um comando.
    switch (action) {
      case 0:
        page = (page + 1) % nameCharPages.length;
        row = row.clamp(0, rows - 1);
        return NameEntryCommand.page;
      case 1:
        if (atMax) return NameEntryCommand.none;
        text += ' ';
        return NameEntryCommand.space;
      case 2:
        return backspace();
      case 3:
        return canConfirm ? NameEntryCommand.ok : NameEntryCommand.none;
    }
    return NameEntryCommand.none;
  }

  NameEntryCommand backspace() {
    if (text.isEmpty) return NameEntryCommand.none;
    text = text.substring(0, text.length - 1);
    return NameEntryCommand.delete;
  }

  /// Atalho para B: apaga o último caractere (ou devolve `none`).
  NameEntryCommand deleteLast() => backspace();
}
