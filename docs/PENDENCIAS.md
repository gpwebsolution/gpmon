# PENDÊNCIAS — o que só o autor pode fornecer / decisões em aberto

Atualizado em 2026-12-11 (Fase 0).

## Bloqueiam fidelidade visual (Fase 3)

| # | Item | Caminho esperado | Observação |
|---|---|---|---|
| P-01 | Sprites **frente** nativos Red/Blue (56×56, 4 tons) | `assets_src/pokemon_front/001.png … 151.png` | A pasta recebida é RG (Red/Green JP), em escala suavizada e não inteira; o pipeline `recover_native_sprite.py` pode servir de fallback, mas o ideal é o conjunto RB nativo. |
| P-02 | Sprites **costas** (32×32, 4 tons) | `assets_src/pokemon_back/001.png … 151.png` | **Não existem** na pasta enviada. Sem eles, a Fase 3 gera placeholders (espelho da frente, escurecido) marcados `placeholder=true`. |
| P-03 | Músicas do Red em OGG/MP3 (se o autor tiver) | `assets_src/audio/<nome>.ogg` | Sem eles, o fallback é o sintetizador de 4 canais a partir do pokered (tarefa grande). |
| P-04 | Retratos de treinador em tamanho nativo (56×56) | `assets_src/trainers/` | A pasta atual tem retratos RG de referência, em escala suavizada. |

## Decisões que dependem do autor

| # | Tema | Padrão adotado (fiel ao Red) |
|---|---|---|
| D-01 | Mew obtível? | Não (fiel ao Red; só por evento externo). |
| D-02 | Nomes do jogador/rival | Sugestões do Red traduzidas; confirmar em `docs/DECISOES.md`. |
| D-03 | Manter bugs originais da Gen 1? | `keepOriginalBugs = true` por padrão. |

## Dívida técnica registrada na Fase 0

- `assets/images/items/` e `assets/images/fx/` têm PNGs com alpha parcial
  (14 arquivos). Serão refeitos no pipeline da Fase 3; `check_assets.py` trata
  como aviso até lá.
- Golden da tela de título diverge só no canal alpha (drift de renderização);
  será regenerado após a nova UI.
