# GPMON — material de loja

Pasta com os arquivos usados na ficha da Play Store (e em outras lojas).
Gerado/atualizado pelos scripts do projeto; revise antes de publicar.

## Arquivos

| Arquivo | Uso |
|---|---|
| `icon_512.png` | Ícone 512×512 da loja |
| `feature_1024x500.png` | Gráfico de destaque 1024×500 |
| `screenshots/01_titulo.png` | Captura: tela de título |
| `screenshots/02_mapa.png` | Captura: exploração |
| `screenshots/03_batalha.png` | Captura: batalha |
| `screenshots/04_ginasio.png` | Captura: ginásio |
| `descricao_pt-BR.txt` | Nome, descrição curta/completa e novidades (PT) |
| `descricao_en-US.txt` | Nome, descrição curta/completa e novidades (EN) |
| `privacidade_pt-BR.md` | Política de privacidade (PT) |
| `privacidade_en-US.md` | Política de privacidade (EN) |
| `classificacao.md` | Respostas para o questionário de classificação |

## Regenerar

```bash
python3 tools/generate_brand.py   # logo/ícones/splash/loja
python3 tools/generate_store.py    # capturas a partir dos goldens
```

As capturas usam os goldens reais de `test/goldens/`; rode
`flutter test --update-goldens` antes se a interface mudou.

## Revisão antes de publicar

- [ ] Trocar o e-mail de suporte nas políticas de privacidade.
- [ ] Conferir se a marca não remete a franquias registradas.
- [ ] Conferir textos PT/EN e classificação indicativa.
- [ ] Adicionar capturas de tablet se a loja exigir (16:9 e 20:9).
