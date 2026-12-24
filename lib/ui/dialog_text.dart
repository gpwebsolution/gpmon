/// Paginação da caixa de diálogo do Pokémon Red.
///
/// O Red desenha 18 colunas de 8 px em 2 linhas por página (tiles (1,14) e
/// (1,16)); cada linha longa é quebrada por palavra dentro de 18 colunas e
/// cada página tem no máximo 2 linhas. Linhas em branco e fronteiras entre
/// páginas da origem forçam uma nova página.
library;

// Representa uma página com até duas linhas de texto.
class DialogPage {
  final List<String> lines;
  const DialogPage(this.lines);

  String get text => lines.join('\n');
}

class DialogText {
  DialogText._();

  static const int columns = 18;
  static const int linesPerPage = 2;

  // Divide o texto em páginas de duas linhas.
  static List<DialogPage> paginate(List<String> rawPages) {
    final pages = <DialogPage>[];
    void flush(List<String> pending) {
      for (var i = 0; i < pending.length; i += linesPerPage) {
        final end = (i + linesPerPage).clamp(0, pending.length);
        pages.add(DialogPage(pending.sublist(i, end)));
      }
      pending.clear();
    }

    for (final raw in rawPages) {
      final pending = <String>[];
      for (final rawLine in raw.replaceAll('\r\n', '\n').split('\n')) {
        if (rawLine.trim().isEmpty) {
          flush(pending);
          continue;
        }
        pending.addAll(wrapLine(rawLine));
      }
      flush(pending);
    }
    return pages;
  }

  // Quebra uma linha longa respeitando palavras e colunas.
  static List<String> wrapLine(String line, {int width = columns}) {
    final chars = width < 1 ? 1 : width;
    if (line.length <= chars) return [line];
    final words = line.trim().split(RegExp(r'\s+'));
    final out = <String>[];
    var current = '';
    void pushWord(String word) {
      if (current.isEmpty) {
        var rest = word;
        // Fatia palavras maiores que a largura máxima permitida.
        while (rest.length > chars) {
          out.add(rest.substring(0, chars));
          rest = rest.substring(chars);
        }
        current = rest;
        return;
      }
      if (current.length + 1 + word.length <= chars) {
        current = '$current $word';
        return;
      }
      out.add(current);
      current = '';
      pushWord(word);
    }

    for (final word in words) {
      if (word.isEmpty) continue;
      pushWord(word);
    }
    if (current.isNotEmpty) out.add(current);
    if (out.isEmpty) out.add('');
    return out;
  }
}
