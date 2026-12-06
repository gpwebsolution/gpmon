# Teste manual em dispositivo — GPMON

Áudio: SFX/cries 16 kHz 16-bit; BGM WAV 22050 mono 8-bit (6,76 MB no total,
98 entradas / 105 WAVs).
OGG não aplicável: audioplayers/Windows (Media Foundation) não garante OGG.

## 0. Controles, slots e pós-jogo
1. Toque: confirme D-Pad, A, B, **START** e **SELECT** visíveis em retrato e
   paisagem; START abre a pausa e SELECT alterna o som.
2. Teclado: setas/WASD movem, Z/Enter/Espaço = A, X/Esc = B, P = START,
   Shift = SELECT; Enter confirma (não abre o menu).
3. No título, CONTINUAR abre os 3 slots com nome/tempo/insígnias; A carrega,
   B volta e slot vazio mostra erro.
4. O Hall da Fama/créditos abre **só ao vencer o Campeão da Liga** e grava a
   flag `champion`; a migração de saves antigos com a flag (e Hall no formato
   antigo) deve continuar carregando. Vencer os dois líderes apenas libera o
   portão da Liga.
5. Encontro raro: antes da flag `champion` nenhum "CRIATURA RARA!" aparece;
   depois, a mensagem surge na intro e a espécie entra no GPDex.
6. Variante brilhante (~1/512 normal, ~1/64 em raro): flash + `sfx_shiny` +
   "CRIATURA BRILHANTE!"; o sprite usa paleta alternativa no time/PC e o
   `shiny` continua após salvar/carregar.

## 1. Emenda intro→loop
1. Abra o jogo e entre no mundo; a intro de `bgm_world` deve emendar no loop sem clique ou pausa.
2. Repita em batalha selvagem, treinador e líder.
3. Saia e volte ao mundo: a BGM retoma sem estalo.
4. Em batalha, confira o ambiente discreto do contexto (vento/água/caverna/
   ginásio) sem abafar a BGM; a moldura/parallax leve aparece nas bordas.

## 2. Ducking
1. Em batalha, cause um crítico ou desmaio: a BGM abaixa ~0,17 s e volta ao volume anterior.
2. Jogue uma Esfera contra treinador (bloqueada): mesmo ducking.
3. Repita cries seguidos: o volume não cai em cascata.

## 3. Volumes
1. Menu (X/Esc) → SOM: alterne BGM/SFX e mudo.
2. Confirme que o volume do slider é restaurado após jingles/ducking.
3. Mudo silencia tudo, inclusive cries.

## 4. Mundo, golpes e captura
1. Treinador com linha de visão: "!" aparece e ele caminha até ficar adjacente.
2. Suba de nível com 4 golpes: escolha esquecer um e confirme a troca na tela de time.
3. Captura: esfera fecha, balança 3×, clique e mensagem; falha quebra a esfera.
4. Centro de Cura: a enfermeira cura e a máquina acende as 6 esferas com `jingle_heal`.
5. Fundo de batalha: Rota 1/vila = grama, Rota 2 = água, ginásio/Liga = ginásio,
   Elite 4/Campeão = caverna; o fundo cobre a tela sem moldura preta.

## 9. Loja, PC, GPDex e TMs
1. Fale com o Lojista na vila: compre Poção, Super Poção e Esfera; confira o teto de 99.
2. No Centro de Cura, use o PC: deposite, retire, troque de caixa e solte uma criatura (confirmação dupla).
3. Abra o GPDEX no menu e no NPC Ajudante: ● capturado, ○ visto, - desconhecido.
4. Na Cidade Brisa, compre uma TM e use-a pela MOCHILA; com 4 golpes, escolha qual esquecer.

## 10. Rota 2, ginásio e final
1. Atravesse a Rota 1 para a Rota 2 e confirme encontros com Faísca/Pipiu/Pedrita/Floco.
2. Vença o Treinador Bento e os treinadores do Ginásio Brisa.
3. Vença os dois líderes (Rocha e Maré): as insígnias aparecem no save e o
   portão da Liga ao norte da Cidade Brisa abre.
4. Na Liga, vença os 4 **Elites** e o **Campeão**: o **Hall da Fama** (nome,
   data, tempo, insígnias e time com níveis) e os **créditos** abrem ao final;
   A avança e B volta.
5. Pós-jogo: criaturas raras/lendário aparecem na grama e o Campeão oferece
   **revanche**; o Hall não duplica.
