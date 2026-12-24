# PLANO — dúvidas que dependem do autor

Atualizado em 2026-12-23 · Responsável: DeepSeek (opencode)

Enquanto não houver resposta, vale o **padrão fiel ao Red** (coluna direita) e
a decisão é registrada em [`DECISOES.md`](DECISOES.md). Nada aqui bloqueia o
trabalho; as linhas marcadas como **resolvidas** já foram implementadas pelo
pipeline/dados do Red.

| # | Dúvida | Padrão adotado (fiel ao Red) |
|---|---|---|
| 1 | Você vai fornecer os sprites **RB nativos** (frente 56×56) e as **costas** (32×32)? | **Resolvido:** importados de `pret/pokered` (`--pokered`) em 4 tons. |
| 2 | Você vai fornecer as **músicas** em OGG/MP3? | **Resolvido:** 42 BGM + 7 jingles, 93 SFX e 151 gritos sintetizados do `pokered`. |
| 3 | **Mew** deve ser obtível? | Não (só por evento externo, como no Red). |
| 4 | **Nomes** do jogador/rival sugeridos? | **Resolvido:** sugestões do Red traduzidas (ex.: VERMELHO / AZUL), editáveis. |
| 5 | Manter os **bugs originais** da Gen 1 (1/256, Focus Energy, etc.)? | Sim, `keepOriginalBugs = true`. |
| 6 | Escala de exibição padrão? | Inteira com letterbox preto; "preencher" é opção. |
| 7 | Paleta padrão? | **Resolvido (D4):** SGB (COR) por padrão, com opção GAME BOY (VERDE/DMG). |
| 8 | Estilo de batalha padrão (troca ao derrubar)? | `MUDAR` (fiel ao padrão do Red). |
| 9 | Nomes de Pokémon em inglês? | Sim (Bulbasaur, Charmander…), como no original. |
| 10 | Repositório público ou privado? | **Privado**, por causa dos direitos autorais. |
