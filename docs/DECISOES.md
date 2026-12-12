# DECISÕES de design

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

Formato: cada decisão tem uma alternativa **fiel ao Red** como padrão. Quando
houver divergência, ela é registrada aqui antes de implementar.

| # | Decisão | Padrão (fiel ao Red) | Alternativa |
|---|---|---|---|
| D1 | Conjunto de regras | **Gen 1 estrito**, um único ruleset. Remover Gen 3/habilidades/naturezas/shiny/item segurado. | Manter Gen 3 (rejeitado). |
| D2 | Viewport | **160×144 fixo**, escala inteira + letterbox; nada de esticar o quadro lógico. | Preencher com escala fracionária (opção). |
| D3 | Arte | **Sprites reais** do Red, 4 tons, alpha binário, `FilterQuality.none`. | Arte gerada por script (rejeitado). |
| D4 | Paleta | **VERDE (DMG)** por padrão; CINZA e COR selecionáveis. | COR por padrão. |
| D5 | Save | **Save v5** versionado, 3 slots, atômico (.tmp→rename), `.bak`, checksum. Saves v≤4 (GPMON antigo) são descartados com aviso. | Migrar saves antigos (inviável). |
| D6 | Bugs da Gen 1 | **Manter** (`keepOriginalBugs = true`), listados em `BUGS_ORIGINAIS.md`. | Corrigir (não fiel). |
| D7 | Mew | **Não obtível** no fluxo normal. | Evento opcional (aguardando autor). |
| D8 | Nomes | Pokémon em inglês; UI/diálogos em **pt-BR**. Jogador/rival com sugestões traduzidas. | Nomes personalizados. |
| D9 | Distribuição | **Sideload (APK)**, sem Play Store/AAB; repo recomendado **privado**. | Play Store (rejeitado por direitos). |
| D10 | Determinismo | Todo RNG atrás de `GameRng` com seed; batalhas reproduzíveis. | `Random()` global. |
| D11 | Ghost→Psychic (Gen 1) | Seguir **o código/data do pokered**; a crença popular de 0× precisa ser confirmada na rotina de dano antes de codificar. Ver `PENDENCIAS.md`. | Aplicar 0× por memória (não fazer). |
| D12 | Baseline | Tag `gpmon-v1.1.0-baseline` preservada; histórico não reescrito. | — |
