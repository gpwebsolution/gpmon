# STATUS — GPMON

**Versão:** 1.0.0+1
**Testes reais:** 558 verdes (`flutter test --concurrency=1`),
`flutter analyze` limpo.
**Fase atual:** F34 — Conteúdo e progressão (P1/P2). F33 fechada (T8 opcional
adiado por D4); F34-T1, F34-T2 e F34-T3 concluídas.
**Tarefa atual:** F34-T4 — expansão em fatias (espécies, golpes, treinadores,
mapas, itens escondidos, NPCs, missões, Loja da Liga, Centro de Troca).

**PARADO EM:** F34-T3 concluída (golpes de campo e itens de mundo).
Próximo passo exato: iniciar F34-T4 pela expansão de espécies/golpes e mapas em
fatias, mantendo os testes de conteúdo existentes (`Data.load` valida
aprendizados, evoluções, TMs e animações de golpes).

## Últimas 5 entregas (mais recentes primeiro)

1. F34-T3: golpes de campo Corte/Surf/Força/Flash (`FieldMoves`, flags de
   história com fallback), Bicicleta (passo duplo), Vara (pesca com A na água),
   Corda de Fuga e Doce Raro (nível/golpe/evolução) na mochila, HMs
   reutilizáveis (não consumidas), 4 golpes + animações e ícones
   (`test/field_moves_test.dart`).
2. F34-T2: encontros FireRed-like — 11 tabelas de 12 slots com pesos
   20/20/10/10/10/10/5/5/4/4/1/1, faixas de nível, métodos
   grama/caverna/surf/pesca (`EncounterMethod`, `cave/surf/fishingEncounterId`)
   e Repelente/Super/Máximo com 100/200/250 passos que bloqueiam selvagens
   abaixo do líder e persistem no save (`test/encounters_firered_test.dart`).
3. F34-T1: intro do professor após NOVO JOGO, gênero MENINO/MENINA, teclado em
   grade 6×5 (ABC/abc/símbolos) com limite de 7 para jogador/rival, gênero no
   save e sprite `player_f` no mundo/Surf (`test/name_entry_test.dart`,
   `test/new_game_intro_test.dart`).
4. F33 UX FireRed: mochila por bolsos (ITENS/ESFERAS/MÁQUINAS/CHAVE, troca com
   esquerda/direita), ficha do treinador (nome/ID/tempo/GPDex/insígnias/Hall) e
   evolução por pedra fora da batalha (Braseiro/Folhaço/Marulho via
   `EvolutionLogic`), com cries por linhagem ajustados para ramificação
   (`test/pause_bag_card_test.dart`, `test/stone_evolution_test.dart`).
5. F33-T6: fuga por velocidade/tentativas e EXP (participantes dividem;
   treinador ×1,5), com cobertura Gen 3 (`test/escape_exp_gen3_test.dart`).

## Regras rápidas

- Uma fase/tarefa por vez; bug = teste que falha primeiro.
- Fechar tarefa: `dart format .` → `flutter analyze` → `flutter test` →
  marcar `[x] V` no ROADMAP → atualizar este STATUS.
- Se o contexto acabar: deixe a base verde e escreva a linha PARADO EM aqui.
- Não ler arquivos > 400 linhas inteiros; usar `grep -n`/`sed -n`.
- Decisões D1=B e D3=Gen 3 registradas; implementação só na F33.
- Goldens de batalha gerados em `test/goldens/battle/` (3 tamanhos).
