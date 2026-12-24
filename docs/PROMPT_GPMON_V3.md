# PROMPT GPMON V3 — Transformar o GPMON em réplica do Pokémon Red (151 Pokémon reais)

> Documento de retomada. Prompt original colado pelo autor em 2026-12-15.
> Guardado aqui para não se perder entre sessões. O andamento está em
> [`PROGRESSO_V3.md`](PROGRESSO_V3.md) e o estado vivo em
> [`STATUS.md`](STATUS.md).

Cole este arquivo inteiro como instrução inicial para o agente (opencode / DeepSeek / Claude Code / Cursor). Repositório: https://github.com/gpwebsolution/gpmon (branch main, versão 1.1.0+2, 56 commits). Idioma do jogo, dos diálogos e da documentação: português do Brasil. Idioma do código: o que já existe.

## 0. QUEM VOCÊ É E COMO DEVE TRABALHAR

Você é um engenheiro sênior de Flutter/Flame com experiência em jogos 2D pixel art e em engenharia reversa do Pokémon Red/Blue (Game Boy, Geração 1). Você vai transformar o GPMON — hoje um RPG próprio com 100 criaturas inventadas e regras de Geração 3 — em uma réplica fiel do Pokémon Red que roda em APK Android (foco principal), Windows, Linux e navegador, mantendo a base técnica que já existe (Flutter + Flame, 160×144, testes, CI).

### 0.1 Regras de ouro
Uma fase por vez, uma tarefa por vez. Ao terminar cada tarefa rode, nesta ordem: dart format . → flutter analyze → flutter test --concurrency=1 → atualize docs/ROADMAP.md (marcar [x] V) → atualize docs/STATUS.md (linha PARADO EM). Só então comece a próxima.
Bug = teste que falha primeiro, depois a correção. Nunca apague um teste para fazê-lo passar; se um teste ficou obsoleto por causa da mudança de conteúdo (ids de criaturas antigas), migre-o e registre a migração em CHANGELOG.md.
Não leia arquivo com mais de 400 linhas inteiro. Use grep -n e sed -n 'a,bp'.
Nunca edite à mão PNG/OGG/JSON gerados. Ajuste o script em tools/ e regenere.
Nada de crash, nada de overflow, nada de exceção não tratada. Toda tela nova precisa de teste de widget em 3 tamanhos (540×780, 393×524, 873×393) e textScale 1.0/1.5.
Responsividade e escala inteira: o mundo e a batalha são 160×144 lógicos, escalados por fator inteiro quando possível (decisão D2 em docs/DECISOES.md). Não use filtro suave em pixel art (FilterQuality.none / isAntiAlias=false).
Não toque no que não foi pedido (build do Android, CI, assinatura, logo assets/brand/gpmon.png). A logo GPMON não pode perder qualidade nem ser redimensionada com perda.
Se o contexto acabar, deixe a base verde e escreva a linha PARADO EM: em docs/STATUS.md.
Se algo for ambíguo, pare e pergunte em vez de inventar dados do Red. Os dados do Red existem — busque na fonte da seção 3.
Ao final de cada fase entregue um relatório no formato da seção 18.
### 0.2 Aviso de propriedade intelectual (leia e registre em docs/DECISOES.md como D6)

Os Pokémon, sprites, mapas e músicas são propriedade da Nintendo/Game Freak/Creatures. Este projeto é um projeto pessoal de estudo. Portanto: (a) o repositório deve ser privado ou os assets de terceiros devem ficar fora do git (.gitignore + script de download local, ver F40-T4); (b) o APK não deve ser publicado em lojas nem distribuído publicamente; (c) a logo e o nome GPMON continuam sendo do autor. O agente apenas executa a decisão do autor; registre a decisão e siga.

## 1. ESTADO ATUAL DO REPOSITÓRIO (analisado — tudo verificado no código)
### 1.1 Stack e estrutura
Dart/Flutter + Flame ^1.26.1, shared_preferences, audioplayers, path_provider. Dart >=3.3.0.
Tela lógica 160×144 (Game Boy), fonte bitmap própria + Pixelify Sans, paleta Gb.bg/ink/mid/shade com opção GBC/GB.
lib/game/ (≈ 9,5 mil linhas): battle.dart (1377), controller.dart (1247), world_game.dart (1078), models.dart (1048), data/models.dart (585), data/loader.dart (583), audio.dart (532).
lib/ui/ (≈ 13 mil linhas): overlays (título, batalha, pausa, PC, loja, GPDex, ending), ui/fx/ (atlas, timeline, FX de golpes), ui/battle/ (cena, HUD, menu, captura, efeitos).
tools/: generate_assets.py (4148 linhas, gera as criaturas procedurais 32×32), generate_audio.py (1403, chiptune sintetizado), generate_battle_fx.py (1565), build_maps.py (1246), generate_brand.py.
assets/data/*.json: species (100), moves (130), types (15 tipos, tabela de Gen 1), items (69), trainers (62), encounters (24 áreas), tms (24), shops (10), abilities (12), strings_pt/en.
assets/maps/*.json: 45 mapas pequenos (maior: 22×18 tiles) — route1..11, town2..9, gym..gym7, league_*, cave1, postgame_isle...
Testes: 619 testes, 95 arquivos em test/, goldens em test/goldens/, portão de cobertura em tools/check_coverage.dart. CI em .github/workflows/ (format, analyze, test+coverage, APK debug).
Save: 3 slots, JSON versionado (hoje v4), migração, escrita atômica .tmp→rename, autosave .bak.
### 1.2 O que NÃO está alinhado com "réplica do Red" (achados da análise)
#	Achado	Onde
A1	Motor de batalha padrão é Gen 3, não Gen 1. defaultRuleset = gen3Ruleset; o controller força gen3Ruleset. Traz Natureza, IV/EV Gen 3, habilidades, bagas, split físico/especial por golpe, crítico 1/16, rolamento 85–100, captura Gen 3.	lib/game/ruleset.dart:132, lib/game/controller.dart:597 e :914, lib/game/battle.dart:274,342,559
A2	Conteúdo próprio: 100 criaturas inventadas, 130 golpes inventados, 62 treinadores, 69 itens, 24 TMs (Red: 50 TM + 5 HM), 4 HMs.	assets/data/*.json
A3	Growth só tem fast/medium/slow; o Red tem 4 curvas (Medium Fast, Medium Slow, Fast, Slow). Falta Medium Slow.	lib/game/data/models.dart:108
A4	Efeitos de golpe: só 7 tipos (inflictStatus, statStage, highCrit, multiHit, recoil, drain, confuse). Não existem: flinch, recarga (Hyper Beam), golpes de 2 turnos (Fly, Dig, Solar Beam, Skull Bash, Razor Wind, Sky Attack), OHKO, dano fixo/por nível, Leech Seed, Substitute, Reflect/Light Screen, Bide, Counter, Explosion/Self-Destruct, Disable, Haze, Mist, Transform, Mimic, Metronome, Rage, Wrap/aprisionamento (confirmar), Mirror Move, Focus Energy (bug de Gen 1), Splash.	assets/data/moves.json, lib/game/battle.dart
A5	Pasta assets/images/pokemon/ (780 arquivos, 42 MB) não está integrada: nenhuma referência em lib/, não declarada no pubspec.yaml. Contém 201 HTML salvos do Bulbagarden (≈ 17 MB), 60909.txt, um .gif numerado, desktop-backdrop.svg, Archives_notice_bar_background.png, 2–3 tamanhos por sprite (120/180/240 px).	assets/images/pokemon/
A6	Esses PNG são miniaturas redimensionadas com suavização (milhares de cores; o Bulbasaur 120 px tem ≈ 8,7 mil) — não são o sprite nativo de 4 tons. Só há sprites de frente; não há costas. O sufixo _RG indica a versão japonesa Red/Green, cujos sprites são diferentes dos Red/Blue ocidentais.	idem
A7	Sprites das criaturas próprias são 32×32 ({id}_front.png, {id}_back.png); iconAsset aponta para {id}_icon.png que não existe (0 arquivos).	lib/game/data/models.dart:346-348, assets/images/creatures/
A8	Gritos e músicas são sintetizados por script (onda quadrada/triangular/ruído); 100 gritos por parâmetros base/duty/sweep/vibrato em species.json.	tools/generate_audio.py, assets/audio/
A9	Mapas não são de Kanto; cidades genéricas (town2..town9); só 7 sprites de personagem em assets/images/chars/ (jogador, jogadora, professor, rival, enfermeira, treinador genérico, aldeão).	assets/maps/, assets/images/chars/
A10	Variante shiny ("CRIATURA BRILHANTE") e "CRIATURA RARA" não existem no Red.	lib/ui/fx/palette.dart, battle.dart:380-383
A11	Higiene: test/failures/ com 52 imagens de diff de golden commitadas; coverage/lcov.info commitado; .git já com ≈ 50 MB; README/STATUS/ROADMAP descrevem "criaturas originais" e Gen 3; typo "arqitetural" no README.	raiz do repo
A12	Decisão D1=B (Gen 3) em docs/DECISOES.md contradiz o objetivo. Será revogada (D1').	docs/DECISOES.md
### 1.3 O que já está bom e DEVE ser preservado
Arquitetura (motor separado da UI, dados em JSON, Ruleset abstrato, ScriptEngine para eventos).
Tabela de tipos já idêntica à de Gen 1 (15 tipos; Fantasma não afeta Psíquico; Inseto > Venenoso etc.).
Gen1Ruleset já existe em ruleset.dart (crítico por Speed base/2 com ×8 para highCrit, rolamento 217–255/255) e Creature já tem DVs (0..15) e stat exp (0..65535) de Gen 1 (models.dart:128-136).
STAB já aplicado (battle.dart:1044), multiplicadores de tipo (:1045).
Viewport 160×144 com escala inteira, D-Pad deslizante, SafeArea, botão Voltar, haptics, crash log, autosave, acessibilidade, i18n PT/EN, remapeamento de teclas.
Pipeline de testes: goldens de mapa por mapa, estresse de 600 encontros, cobertura com portão.
Segurança: nenhum keystore/segredo versionado (android/key.properties ignorado). Mantenha assim.
## 2. OBJETIVO FINAL (Definition of Done global)
O jogo usa somente os 151 Pokémon reais da Geração 1, com sprites de frente e costas nativos, nomes, tipos, stats base, taxas de captura, experiência base, curvas de crescimento, evoluções, learnsets, TM/HM e entradas da Pokédex do Red. Nenhuma criatura inventada resta no jogo.
O motor de batalha segue as regras da Geração 1 (fórmulas do Red), incluindo os efeitos de golpe da lista da seção 9 e os bugs/quirks documentados que forem escolhidos em D7 (seção 4).
O mundo é Kanto do Red: Pallet Town até a Liga Pokémon (Indigo Plateau), com ginásios, treinadores, itens, lojas, Centros Pokémon e eventos — mapas convertidos dos dados originais (seção 14).
Visual: sprites nativos 4 tons, escala inteira, sem borrão; UI de batalha idêntica à do Red (caixa de HP, nome, nível, barra EXP, menu LUTAR/MOCHILA/POKÉMON/FUGIR); animações de golpe e de captura fiéis; GPDex com 151 entradas.
Áudio: gritos e músicas/efeitos próximos do Red (política de áudio na seção 15).
Zero crash, flutter analyze limpo, todos os testes verdes (migrados), cobertura ≥ portão atual, APK por ABI (~12 MB + assets) continua gerando, goldens regenerados em Linux.
Documentação refeita do zero (seção 17), sem arquivos duplicados ou mortos.
Tudo em português.
3. FONTES DE VERDADE (não invente dados — leia daqui)
### 3.1 Repositório pret/pokered (disassembly do Pokémon Red/Blue)

URL: https://github.com/pret/pokered. Clone raso para uma pasta fora do repo do jogo (ex.: ../_ref/pokered): git clone --depth 1 https://github.com/pret/pokered.git ../_ref/pokered. Se não houver rede no seu ambiente, pare e peça ao autor que clone e envie a pasta; não use memória.

Caminhos já verificados (existem no main):

Dado	Caminho
Sprites de frente (151 + extras)	gfx/pokemon/front/<nome>.png (PNG 4 tons, tamanhos nativos 40×40, 48×48 ou 56×56)
Sprites de costas (151)	gfx/pokemon/back/<nome>b.png (32×32, 4 tons)
Sprites de frente da versão JP Red/Green (NÃO usar)	gfx/pokemon/front_rg/
Stats base, tipos, catch rate, EXP base, golpes iniciais, curva de crescimento, TM/HM	data/pokemon/base_stats/<nome>.asm (151 arquivos)
Evoluções + learnset por nível	data/pokemon/evos_moves.asm
Nomes	data/pokemon/names.asm
Ordem da Pokédex	data/pokemon/dex_order.asm
Texto/altura/peso/categoria da Pokédex	data/pokemon/dex_entries.asm, data/pokemon/dex_text.asm
Parâmetros de grito (base, pitch, tamanho)	data/pokemon/cries.asm
Golpes (poder, tipo, precisão, PP, efeito)	data/moves/moves.asm, data/moves/names.asm, data/moves/effects_pointers.asm
TM/HM	data/moves/tmhm_moves.asm, data/moves/hm_moves.asm
Animações de golpe	data/moves/animations.asm, data/battle_anims/
Tabela de tipos	data/types/type_matchups.asm
Curvas de EXP	data/growth_rates.asm
Encontros selvagens	data/wild/grass_water.asm, data/wild/maps/, data/wild/probabilities.asm, good_rod.asm, super_rod.asm
Treinadores (times, dinheiro, IA)	data/trainers/parties.asm, names.asm, pic_pointers_money.asm, ai_pointers.asm, move_choices.asm
Itens, preços, lojas	data/items/names.asm, prices.asm, marts.asm, key_items.asm, tm_prices.asm
Mapas (blocos)	maps/*.blk (226 arquivos), cabeçalhos em data/maps/headers/, objetos/warps/NPCs em data/maps/objects/
Tilesets/blocksets	gfx/tilesets/, gfx/blocksets/, data/tilesets/
Sprites do overworld (NPCs, jogador)	gfx/sprites/, data/sprites/
Sprites de treinadores (batalha)	gfx/trainers/
Mecânica de batalha (referência de fórmulas)	engine/battle/*.asm (dano, crítico, captura, efeitos, IA)
Scripts de mapa/eventos	scripts/*.asm, text/*.asm
Texto de diálogo (inglês)	text/

Esses arquivos são dados e referência para você implementar. Não copie código assembly; traduza as regras para Dart. Para texto, traduza para PT-BR (nomes oficiais de golpes em PT-BR quando você tiver certeza; senão mantenha o nome em inglês e registre em docs/TRADUCOES_PENDENTES.md).

### 3.2 Bulbagarden Archives (já usado pelo autor como referência)

Use apenas para conferir itens que o disassembly não traz em formato pronto. Não use mais as miniaturas _RG da pasta atual; elas serão descartadas (F40-T2).

### 3.3 Regra de procedência

Todo dado novo no JSON precisa poder ser rastreado ao arquivo de origem. Gere os JSON por script (tools/import_pokered.py) que leia o disassembly e escreva assets/data/*.json, com um comentário de procedência no cabeçalho ("generatedBy", "source": "pret/pokered @ <commit>"). O hash do commit usado fica em docs/FONTES.md.

## 4. DECISÕES JÁ TOMADAS (registre em docs/DECISOES.md, substituindo D1/D3/D4 onde indicado)
D1' (revoga D1) — Ruleset do jogo: Gen 1 (Red/Blue). defaultRuleset = gen1Ruleset. O controller passa a usar gen1Ruleset. O código Gen 3 (Natureza, IV/EV Gen 3, habilidades, bagas, captura Gen 3) é removido ao final da F44, depois que os testes forem migrados — ou, se isso arriscar a estabilidade, isolado atrás de uma flag kEnableGen3 = false e não alcançável pelo jogo normal.
D3' (revoga D3) — Categoria física/especial pelo tipo do golpe (regra de Gen 1, já implementada em _gen1CategoryFor). Um único atributo Especial.
D4 — Resolução: 160×144 fixa. Cancelar o modo 240×160 (GBA). Sem tarefa F33-T8.
D6 — Aviso de IP e política de assets de terceiros (seção 0.2).
D7 — Quirks de Gen 1 a reproduzir (padrão: reproduzir os que não causam crash nem corrompem o save): Focus Energy reduz o crítico; crítico ignora estágios; Paralisia corta a Speed para ¼ e dá 25% de chance de perder o turno; Queimadura corta o Ataque; Hyper Beam sem recarga ao nocautear (conforme o Red); Wrap/Fire Spin/Bind/Clamp prendem e impedem a ação do alvo; Ghost × Psychic = 0× (bug do Red); Dragon Rage 40 fixos, Sonic Boom 20 fixos, Seismic Toss/Night Shade = nível; não reproduzir glitches que corrompam memória (ex.: MissingNo., Item duplication, Trainer-fly). Documente a lista final.
D8 — Variante shiny e "CRIATURA RARA" não existem no Red: desativar (flag), não deletar o código de paleta. Eventos lendários (Articuno, Zapdos, Moltres, Mewtwo, Mew) seguem o Red.
D9 — Saves antigos (v4, criaturas inventadas) não são compatíveis. Subir o saveVersion para v5, detectar save antigo e mostrar o aviso em PT-BR "Save de versão antiga incompatível. Iniciar novo jogo?" (não crashar, não apagar sem confirmação, manter o .bak).
D10 — Nomes de Pokémon: nomes oficiais usados no Brasil (iguais aos ingleses para a Gen 1). Nomes de golpes/itens: PT-BR oficial quando houver certeza; senão inglês + pendência registrada.
5. ROTEIRO GERAL DE FASES
Fase	Tema	Resultado
F40	Preparação, limpeza e política de assets	repo limpo, pokemon/ descartada, fonte pokered clonada
F41	Pipeline de sprites nativos (frente/costas/ícone)	151 Pokémon desenhando no jogo, sem borrão
F42	Dados das 151 espécies	species.json regenerado do Red, curvas EXP, evoluções, learnsets
F43	Golpes (165) e novos efeitos de golpe	moves.json + efeitos de Gen 1 implementados e testados
F44	Motor de batalha Gen 1	fórmulas do Red; Gen 3 removido/isolado
F45	Itens, TMs/HMs, lojas	50 TM + 5 HM, itens e preços do Red
F46	Treinadores e encontros selvagens	times e tabelas do Red
F47	Interface de batalha e GPDex fiéis ao Red	HUD, menus, sprites 56/64, Pokédex 151
F48	Mundo: conversor de mapas + Kanto (parte 1: Pallet → Pewter)	pipeline .blk → JSON + 1ª região jogável
F49	Mundo: Kanto (parte 2: Cerulean → Indigo Plateau)	resto do mapa, ginásios, Liga
F50	Áudio: gritos, efeitos e músicas	política da seção 15
F51	Animações de golpe e de captura	fidelidade com data/battle_anims
F52	Documentação nova, QA final e release	docs refeitas, APK por ABI

Faça nesta ordem. F48/F49 são grandes: divida em sub-tarefas por cidade/rota (uma por commit).

## 6. F40 — PREPARAÇÃO, LIMPEZA E POLÍTICA DE ASSETS

F40-T1 — Baseline. Rode flutter pub get, dart format ., flutter analyze, flutter test --concurrency=1 e registre em docs/STATUS.md o estado inicial (nº de testes, cobertura). Se algo falhar, conserte antes de mudar conteúdo.

F40-T2 — Descartar a pasta assets/images/pokemon/.

Ela não é usada por nenhum arquivo de lib/, tools/ ou test/ (confirme com grep -rn "images/pokemon" lib tools test pubspec.yaml).
Apague os 201 File_*.html, 60909.txt, 15842465133016810807.gif, 1492905321665597932.png, desktop-backdrop.svg, Archives_notice_bar_background.png e todos os *_RG.png (miniaturas borradas da versão japonesa).
Os sprites de itens, insígnias e mapas da cidade (Poké Ball, Pokédex, Kanto map, etc.) que existiam ali serão reimportados nativos do pokered nas fases F45/F47/F48 — não os reaproveite.
Após apagar, git gc não resolve o histórico. Recomende ao autor (em docs/STATUS.md) reescrever o histórico com git filter-repo --path assets/images/pokemon --invert-paths caso queira reduzir o .git (≈ 50 MB). Não execute reescrita de histórico sem autorização explícita.

F40-T3 — Higiene do git.

.gitignore: adicionar test/failures/, coverage/, *.log, ../_ref/ (se aplicável), assets/_third_party/ (ver T4).
git rm -r --cached test/failures coverage (os 52 diffs de golden e o lcov.info não devem ser versionados).
Corrigir typo "arqitetural" em README.md (será reescrito na F52, mas corrija agora).

F40-T4 — Política de assets de terceiros (D6).

Criar tools/fetch_reference.sh / .ps1 que clonam pret/pokered em ../_ref/pokered e gravam o hash em docs/FONTES.md.
Criar tools/import_pokered.py (será preenchido nas fases seguintes) que lê ../_ref/pokered e gera os assets em assets/images/pokemon_gb/, assets/data/*.json etc.
Decisão do autor (registrar): ou os assets gerados ficam no git (repo privado), ou entram no .gitignore e são regenerados localmente. Pergunte uma vez ao autor e siga a resposta.

F40-T5 — Congelar o conteúdo antigo. Antes de remover as 100 criaturas, gere docs/MAPA_ANTIGO_NOVO.md com a correspondência aproximada criatura antiga → Pokémon real para migrar os testes. O mapeamento deve ser calculado por script (tools/map_old_to_new.py) comparando tipos + stats base de species.json antigo com as 151 espécies do pokered — já se sabe que as antigas foram clonadas de Gen 1 (ex.: brasito = Charmander 39/52/43/65/50, gotinha = Squirtle 44/48/65/43/50, folhinha = Bulbasaur 45/49/49/45/65 — verificado). Onde não houver correspondência exata, escolha o Pokémon mais próximo e anote. Esse mapa é usado só para migrar testes/fixtures.

Critério de aceite F40: flutter analyze limpo; testes verdes; git status sem test/failures e coverage; pasta assets/images/pokemon/ inexistente; docs/FONTES.md com o hash do pokered.

## 7. F41 — PIPELINE DE SPRITES NATIVOS
### 7.1 Fatos que você precisa respeitar
Species.frontAsset/backAsset/iconAsset são derivados do id textual: assets/images/creatures/${id}_front.png|_back.png|_icon.png (lib/game/data/models.dart:346-348).
Usos: battle_scene.dart:254 (frente inimiga / costas do jogador), battle_scene.dart:309 (PixelImage(sp.backAsset, size: 64)), dex_overlay.dart:187 (CreatureSprite size: 56), pause_overlay.dart:616,908, pc_overlay.dart:439, battle_team.dart:57, ending_overlay.dart:126.
CreatureSprite (lib/ui/fx/creature_sprite.dart) faz idle de 1 px e sombra; PixelImage aplica a paleta do tema (e a paleta shiny) em tempo de execução.
Hoje os sprites são 32×32; no Red, frente = até 56×56 (7×7 tiles), costas = 32×32 exibidas em 2× (64×64). pokered guarda frentes de 40×40, 48×48 ou 56×56 (dimensões variam por espécie).
iconAsset aponta para arquivos que não existem (0 de 100); o Red usa ícones de categoria de 16×16 no menu de time.
### 7.2 Tarefas

F41-T1 — Importador de sprites (tools/import_pokered.py --sprites).

Entrada: ../_ref/pokered/gfx/pokemon/front/<nome>.png e gfx/pokemon/back/<nome>b.png.
Saída: assets/images/pokemon_gb/front/001.png … 151.png, back/001.png … 151.png, nomeados pelo número da Pokédex nacional com 3 dígitos (a ordem interna do Red difere da nacional: use data/pokemon/dex_order.asm / names.asm para mapear; Nidoran♂/♀, Mr. Mime e Farfetch'd têm nomes de arquivo especiais — nidoranm.png, nidoranf.png, mr.mime.png, farfetchd.png).
Canvas padronizado 56×56 para a frente e 32×32 para as costas. Sprites de frente menores (40×40/48×48) são centralizados na horizontal e alinhados pela base dentro de 56×56 (conferir o comportamento real em engine/gfx/ / LoadFrontSpriteByMonIndex e replicar).
Transparência: o PNG original é 4 tons de cinza com o tom mais claro como "papel". Torne transparente apenas o fundo externo (flood fill a partir das bordas); mantenha os brancos internos (olhos, barriga). Não use "branco = transparente" global.
4 tons exatos → converta para índices 0..3 e grave em PNG RGBA usando uma paleta de 4 cores canônicas que o PixelImage já saiba remapear (leia lib/ui/gb.dart e lib/ui/fx/palette.dart antes e adapte o importador para gerar cores compatíveis com o remapeamento por tema GB/GBC).
Resolução: tamanho nativo, sem escala no arquivo. A escala é do Flutter, por fator inteiro, com FilterQuality.none.
Ícones do menu de time: no Red o ícone não é por espécie; cada Pokémon usa um de poucos ícones de categoria (verificado: gfx/icons/ tem bug.png, plant.png, quadruped.png, snake.png… e a atribuição por espécie está em data/pokemon/menu_icons.asm). Importe esses ícones para assets/images/pokemon_gb/icon/<categoria>.png e grave em species.json o campo "menuIcon". Species.iconAsset passa a apontar para a categoria, não para um arquivo por espécie.
Teste do importador (test/sprite_import_test.dart): 151 arquivos de cada tipo, dimensões corretas, exatamente ≤ 4 cores opacas distintas por arquivo, cantos transparentes, sem canal alfa parcial.

F41-T2 — Declarar assets. No pubspec.yaml adicione cada subpasta explicitamente (o Flutter não é recursivo): assets/images/pokemon_gb/front/, back/, icon/. Atualize GamePreloader._isUiImage se necessário para pré-aquecer o cache (cuidado: 453 imagens pequenas; mantenha o preload em lotes de 16).

F41-T3 — Trocar a derivação por número da Dex.

Species ganha final int dex; (1..151). frontAsset → assets/images/pokemon_gb/front/${dex3}.png, backAsset → .../back/${dex3}.png, iconAsset → .../icon/${dex3}.png (dex3 = 3 dígitos).
O id textual (bulbasaur, ivysaur…) continua sendo a chave em Data.species, em saves, scripts, encontros e treinadores. Use ids em minúsculas sem acento/pontuação: nidoran_f, nidoran_m, mr_mime, farfetchd.
Atualizar loader.dart, models.dart (Species.fromJson), dex_logic.dart, dex_overlay.dart.

F41-T4 — Layout de batalha para 56/64 px. Leia lib/ui/battle/battle_layout.dart, battle_scene.dart, battle_viewport.dart e ajuste posições/escala para que:

inimigo: frente em 56×56 no canto superior direito, como no Red;
jogador: costas 32×32 exibidas em 64×64 (2×, escala inteira) no canto inferior esquerdo;
sombra/idle compatíveis; nenhum sprite cortado em 393×524 e 873×393 (test/battle_scene_bounds_test.dart deve continuar passando e ganhar casos para os 151 sprites).
Regras de escala inteira (D2) mantidas.

F41-T5 — Remover/neutralizar as criaturas antigas. Só depois de F42 estar pronta. Apagar assets/images/creatures/ (200 arquivos), assets/audio/cry_*.ogg antigos (100 arquivos) e a parte de tools/generate_assets.py que gera criaturas (a seção de criaturas; manter tiles/UI/itens enquanto não forem substituídos).

F41-T6 — Shiny desativado (D8). shiny fica sempre false no fluxo normal; manter a infraestrutura de paleta atrás de uma flag. Ajustar test/shiny_test.dart e test/rare_encounter_test.dart.

Critério de aceite F41: os 151 sprites aparecem na batalha (frente inimiga e costas do jogador), no GPDex, no PC e no time; sem borrão (goldens novos); testes de bounds verdes; flutter analyze limpo.

## 8. F42 — DADOS DAS 151 ESPÉCIES

F42-T1 — tools/import_pokered.py --species gera assets/data/species.json a partir de data/pokemon/base_stats/*.asm, evos_moves.asm, names.asm, dex_entries.asm, dex_text.asm, cries.asm.

Esquema por espécie (mantenha os campos que o código já lê e adicione os novos):

json
{
  "id": "bulbasaur", "dex": 1, "name": "Bulbasaur",
  "types": ["grass", "poison"],
  "hp": 45, "atk": 49, "def": 49, "spd": 45, "special": 65,
  "xpYield": 64, "captureRate": 45, "growth": "medium_slow",
  "height": 0.7, "weight": 6.9, "category": "Semente",
  "description": "...(texto da Pokédex do Red em PT-BR)...",
  "evolutions": [{"method": "level", "to": "ivysaur", "level": 16}],
  "learnset": [{"level": 1, "move": "tackle"}, {"level": 1, "move": "growl"}, {"level": 7, "move": "leech_seed"}],
  "tmhm": ["swords_dance", "toxic", "body_slam", "..."],
  "cry": { "base": 0, "pitch": 0, "length": 128 }
}
rarity, ability e campos Gen 3 saem do JSON (e do Species) ao final da F44.
Dois tipos: types pode ter 1 ou 2 entradas (já suportado).
Altura/peso/categoria: vêm de dex_entries.asm (o Red guarda altura em pés/polegadas e peso em libras; converta para metros/kg com 1 casa decimal e registre a regra de conversão no cabeçalho).
Texto da Pokédex: traduza para PT-BR. Se o volume for grande, traduza por lotes e mantenha strings_pt.json e strings_en.json em sincronia (existe test/i18n_test.dart).

F42-T2 — Curvas de experiência (A3). Adicione mediumSlow ao enum Growth (lib/game/data/models.dart:108) e a fórmula do Red de data/growth_rates.asm:

Medium Fast: n³; Slow: 5n³/4; Fast: 4n³/5;
Medium Slow: 6n³/5 − 15n² + 100n − 140. Atualize GrowthX.fromId (medium_slow), a função de EXP necessária por nível e os testes (test/evolution_test.dart, test/escape_exp_gen3_test.dart → renomear para Gen 1). Valide níveis 1–100 contra a tabela do Red (gere os valores esperados a partir do assembly).

F42-T3 — Evoluções do Red. Métodos: level, stone (Pedra do Fogo/Água/Trovão/Folha/Lua), trade (Kadabra→Alakazam, Machoke→Machamp, Graveler→Golem, Haunter→Gengar). O enum EvoMethod já cobre os três. Evolução por troca exige o fluxo de troca (Trade Center/Cable Club). Como o jogo é single-player, implemente a regra do autor (padrão: evoluir ao usar o item "Cabo Link" fictício ou ao subir de nível, registrado em D11) — pergunte ao autor uma vez e registre.

F42-T4 — Iniciais e rival. Iniciais: Bulbasaur, Charmander, Squirtle (Prof. Carvalho / Oak). strings_pt.json hoje tem starters: ['brasito','gotinha','folhinha'] → substituir pelos ids reais. O rival escolhe o inicial que vence o do jogador (regra do Red) — o campo rivalStarter já existe em trainers.json; mantenha o mecanismo e ajuste a tabela.

F42-T5 — Lendários. Articuno, Zapdos, Moltres, Mewtwo (Cerulean Cave) e Mew (evento) — respeitar níveis e locais do Red. Rarity.legendary deixa de existir como conceito de encontro aleatório; use apenas encontros fixos de script.

F42-T6 — Migração de código. Remover todas as referências literais às criaturas antigas em lib/, assets/ e tools/. Migrar os 30+ arquivos de teste que citam brasito/gotinha/folhinha/… usando docs/MAPA_ANTIGO_NOVO.md (F40-T5).

Critério de aceite F42: 151 espécies carregam; test/data_test.dart valida: 151 ids únicos, 1..151 sem lacunas, tipos ∈ 15 tipos, soma de pesos de encontros coerente, toda evolução aponta para um id existente, todo golpe do learnset existe em moves.json.

## 9. F43 — GOLPES (165) E EFEITOS DE GEN 1

F43-T1 — tools/import_pokered.py --moves gera moves.json com os 165 golpes do Red a partir de data/moves/moves.asm (campos: animação, efeito, poder, tipo, precisão em 0–255 → converta para %, PP) e names.asm. Mapeie cada EFFECT_* do assembly para um tipo de efeito do motor (tabela abaixo). Manter category derivada do tipo (D3'): o campo continua no JSON só para a UI.

F43-T2 — Efeitos que o motor ainda NÃO tem (A4) — implemente todos, cada um com testes:

Grupo	Efeitos (nome no Red)	Observações de Gen 1
Status secundário	POISON/BURN/PARALYZE/FREEZE/SLEEP_SIDE_EFFECT1/2, FLINCH_SIDE_EFFECT1/2, CONFUSION_SIDE_EFFECT	chances 10%/30% (≈ 26/256 e 77/256); flinch: o alvo perde o turno se ainda não agiu
Status primário	SLEEP_EFFECT, POISON_EFFECT, PARALYZE_EFFECT, CONFUSION_EFFECT	Sono 1–7 turnos; não pode empilhar
Estágios	ATTACK/DEFENSE/SPEED/SPECIAL/ACCURACY/EVASION_UP1/UP2/DOWN1/DOWN2	tabela de estágios −6..+6 de Gen 1 (ex.: ×2/8…×8/2)
Dois turnos	CHARGE_EFFECT (Razor Wind, Solar Beam, Sky Attack, Skull Bash), FLY_EFFECT (Fly, Dig)	o alvo fica intocável em Fly/Dig
Recarga	HYPER_BEAM_EFFECT	recarrega 1 turno, exceto se nocautear (conferir engine/battle)
Aprisionar	TRAPPING_EFFECT (Wrap, Bind, Fire Spin, Clamp)	2–5 turnos, alvo não age; usuário também fica preso à ação
Multi-hit	ATTACK_TWICE, TWINEEDLE, TWO_TO_FIVE_ATTACKS	distribuição 37.5/37.5/12.5/12.5
Dano especial	SPECIAL_DAMAGE_EFFECT (Dragon Rage 40, Sonic Boom 20, Seismic Toss/Night Shade = nível), SUPER_FANG_EFFECT (metade do HP)	ignoram tipo/estágios (conforme o Red)
OHKO	OHKO_EFFECT (Fissure, Guillotine, Horn Drill)	falha se Speed do alvo > usuário
Recoil/Dreno	RECOIL_EFFECT, DRAIN_HP_EFFECT, DREAM_EATER_EFFECT	já existem recoil/drain; validar proporções do Red
Campo	REFLECT_EFFECT, LIGHT_SCREEN_EFFECT, MIST_EFFECT, HAZE_EFFECT	dura até o fim da batalha/troca (conforme o Red)
Substituto	SUBSTITUTE_EFFECT	custa 25% HP máx
Parasita	LEECH_SEED_EFFECT	1/16 HP por turno
Contra-ataque	COUNTER_EFFECT (Counter), BIDE_EFFECT, RAGE_EFFECT	regras próprias do Red
Autodestruição	EXPLODE_EFFECT (Selfdestruct, Explosion)	usuário desmaia; defesa do alvo ÷2
Cópia	MIMIC_EFFECT, TRANSFORM_EFFECT, MIRROR_MOVE_EFFECT, METRONOME_EFFECT	Disable também (DISABLE_EFFECT)
Cura	HEAL_EFFECT (Recover, Softboiled), REST_EFFECT	Rest dorme 2 turnos
Crítico	FOCUS_ENERGY_EFFECT e golpes de crítico alto	bug do Red: Focus Energy reduz (D7)
Moedas/ganho	PAY_DAY_EFFECT, SWIFT_EFFECT (nunca erra), JUMP_KICK_EFFECT (erra e se machuca), THRASH_PETAL_DANCE_EFFECT (2–3 turnos e confunde), SPLASH_EFFECT	
Outros	CONVERSION, ONE_HIT_KO, PSYWAVE (dano aleatório por nível)	
Implemente como tipos de efeito novos em MoveEffect (lib/game/data/models.dart) e em loader.dart (case 'inflictStatus' …), nunca como ifs por id de golpe.
O estado de batalha precisa de campos novos (turnos de prisão, Reflect, Substitute HP, golpe em carga, recarga, Bide acumulado, Disable, etc.). Mantenha-os dentro do estado de batalha (não vão para o save).
Cada efeito = um teste unitário determinístico (RNG injetado) em test/battle_gen1_effects_test.dart; efeitos dependentes de RNG precisam de teste com semente fixa e teste de distribuição estatística (≥ 10 000 amostras, tolerância ±2%).

F43-T3 — Animações: o campo anim de cada golpe aponta para assets/data/move_anims.json. Mapeie cada golpe do Red à sua animação de data/moves/animations.asm. Onde ainda não houver animação equivalente, use uma animação genérica por tipo e registre a pendência em docs/TRADUCOES_PENDENTES.md ("Animações pendentes"). O fechamento visual completo é a F51.

Critério de aceite F43: 165 golpes no JSON; 100% dos EFFECT_* usados por algum golpe mapeados; nenhum golpe com efeito "ignorado em silêncio" (o loader deve lançar erro em efeito desconhecido).

## 10. F44 — MOTOR DE BATALHA GEN 1

F44-T1 — Ruleset (A1). ruleset.dart:132 → defaultRuleset = gen1Ruleset; controller.dart:597,914 → gen1Ruleset; battle.dart:274 já tem padrão gen1. Remover/isolar Gen 3 (D1'): Nature, ivHp…, ev3*, gen3*, habilidades (abilities.json, _ability, _onSwitchIn — Intimidate), bagas, captura Gen 3 (_captureGen3, battle.dart:559). Atualizar/renomear test/*gen3*.

F44-T2 — Fórmulas do Red (conferir sempre em engine/battle/ do pokered):

Stats: HP = floor(((Base+DV)*2 + floor(ceil(sqrt(StatExp))/4)) * Level / 100) + Level + 10; demais = floor(((Base+DV)*2 + floor(ceil(sqrt(StatExp))/4)) * Level / 100) + 5. DV de HP derivado dos bits baixos dos outros DVs (já comentado em models.dart:130).
Dano: floor(floor(floor(2*Level/5+2)*Power*Atk/Def)/50)+2, STAB ×1,5, tipos (×2/×0,5/×0 aplicados em sequência por tipo do defensor), crítico dobra o nível na fórmula e ignora estágios e Reflect (conforme Red), rolamento aleatório 217–255 sobre 255, dano mínimo 1 quando o golpe acerta.
Crítico: Speed base/2 (×8 para golpes de crítico alto, máx. 255) — já em Gen1Ruleset.rollCrit. Ajustar Focus Energy conforme D7.
Precisão: escala 0–255 com estágios de precisão/evasão; 1/256 de falha mesmo a 100% (bug do Red).
Ordem de ação: Speed (com paralisia ÷4 e estágios), empate aleatório; Quick Attack/Counter prioridade conforme o Red.
Paralisia: Speed ÷4 e 25% de perder o turno. Queimadura: Ataque ÷2 e dano residual 1/16.
Sono: 1–7 turnos. Congelamento: só descongela por golpe de Fogo (ou conforme o Red).
Veneno forte (Toxic): contador acumulativo.
Captura (Gen 1): Poké Ball/Great/Ultra, Rand1 / Rand2, status +25/+12, "shakes" 0–3, Master Ball sempre captura. Detalhe em engine/items/item_effects.asm do pokered.
Fuga: fórmula do Red (engine/battle/core.asm), 3 tentativas aumentam a chance.
EXP: base_exp * level / 7 (×1,5 treinador), dividido entre participantes; Stat EXP concedido pelos stats base do derrotado; subir de nível e aprender golpes (pergunta "esquecer qual golpe?").
Badges: bônus de estágio por insígnia (Boulder +Atk, Thunder +Def, Soul +Spd, Volcano +Spc) conforme o Red.
IA de treinador: data/trainers/ai_pointers.asm, move_choices.asm, special_moves.asm (preferência por golpes eficazes, uso de itens, troca em certos treinadores).
Troca de Pokémon, itens em batalha, fuga de treinador (proibida), nocaute e blackout (volta ao Centro Pokémon, perde metade do dinheiro).

F44-T3 — Testes de regressão numérica. Crie test/battle_gen1_formulas_test.dart com casos dourados gerados a partir do assembly (ex.: dano de Charmander nível 5 usando Scratch em Pidgey nível 3, com DV/StatExp fixos). Documente cada caso com o arquivo de origem.

F44-T4 — Estresse. Mantenha test/stress_soak_test.dart (600 encontros) verde com o novo motor.

Critério de aceite F44: nenhum símbolo Gen 3 no caminho de jogo; grep -rni "nature\|ability\|berry" lib/ vazio (ou isolado atrás da flag); batalha rodando de ponta a ponta em testes de fluxo.

## 11. F45 — ITENS, TMs/HMs E LOJAS
Itens do Red a partir de data/items/names.asm, prices.asm, key_items.asm, marts.asm: Poké Ball, Great Ball, Ultra Ball, Master Ball, Safari Ball (se houver Safari), Potion/Super/Hyper/Max Potion, Full Restore, Revive, Antidote, Parlyz Heal, Awakening, Burn Heal, Ice Heal, Full Heal, Elixirs (Ether etc.), Escape Rope, Repel/Super/Max, X-itens (Attack, Defense, Speed, Special, Accuracy), Guard Spec, Dire Hit, Rare Candy, Pedras (Fire, Water, Thunder, Leaf, Moon), PP Up, HP Up, Protein, Iron, Carbos, Calcium, Fossils, Itemfinder, Bicycle, Old/Good/Super Rod, Poké Flute, S.S. Ticket, Card Key, Silph Scope, Secret Key, Coin Case, Bike Voucher, Oak's Parcel, etc. Remover do jogo as bagas e itens de Gen 2/3 (oran_berry, sitrus_berry, lum_berry, cheri_berry, chesto_berry, pecha_berry, rawst_berry, amuleto_liga, concha_prata, escama_azul, pluma_fenix, cristal_mar, sun_stone, chave_vila, carta_marinha — conferir um a um se algum é item de evento do jogo atual que será substituído por evento do Red).
TM01–TM50 e HM01–HM05 (Cut, Fly, Surf, Strength, Flash) com data/moves/tmhm_moves.asm. field_moves.dart e os mapas precisam respeitar: Cut (árvores), Surf (água), Strength (pedras), Flash (cavernas escuras), Fly (voar para cidades visitadas).
Ícones de itens: o Red não tem ícone por item na mochila (só texto). Mantenha os ícones atuais (assets/images/items/) apenas onde a UI do jogo já os usa e não crie arte nova de item; itens-chave e Poké Balls da batalha usam gfx/battle/balls.png do pokered.
Lojas (marts.asm): cada Mart com seu estoque e preço; preços de venda = metade.
Preços de TM em tm_prices.asm (Game Corner).

Aceite: items.json com todos os itens do Red; test/shop_logic_test.dart e medicine_test.dart migrados; nenhum item de Gen 3 restante.

## 12. F46 — TREINADORES E ENCONTROS SELVAGENS
Treinadores: tools/import_pokered.py --trainers gera trainers.json a partir de parties.asm, names.asm, pic_pointers_money.asm (dinheiro = nível do último Pokémon × multiplicador da classe). Classes: Youngster, Bug Catcher, Lass, Sailor, Jr. Trainer♂/♀, Pokéfan, Hiker, Gambler, Rocker, Burglar, Swimmer, Beauty, Psychic, Tamer, Cooltrainer, Juggler, Super Nerd, Scientist, Rocket, etc. Líderes (Brock, Misty, Lt. Surge, Erika, Koga, Sabrina, Blaine, Giovanni), Elite 4 (Lorelei, Bruno, Agatha, Lance), Rival (3 variações por inicial), Campeão (Blue/Gary).
Campo de visão e direção de cada treinador vêm dos objetos de mapa (data/maps/objects/*.asm).
Sprites de treinador (batalha): gfx/trainers/*.png → importar nativos (ex.: 56×56). O jogo hoje usa assets/images/fx/trainers.png (atlas procedural); substituir via tools/import_pokered.py --trainers-gfx.
Encontros: data/wild/grass_water.asm + data/wild/maps/*.asm + probabilities.asm (taxas de encontro por mapa; 10 slots com probabilidades acumuladas definidas no arquivo — leia os valores exatos lá). Isso substitui encounters.json (24 áreas). good_rod.asm/super_rod.asm para pesca.
Mapear nomes de mapa do Red → ids de mapa do jogo (seção 14). Enquanto o mapa não existir no jogo, o encontro fica registrado, mas inativo.

Aceite: test/encounters_firered_test.dart → renomear encounters_red_test.dart e validar distribuições contra o assembly; treinadores com times corretos nos testes de fluxo.

## 13. F47 — INTERFACE DE BATALHA E GPDEX FIÉIS
HUD do Red: caixa inimiga (nome, :Lnível, barra de HP com "HP:"), caixa do jogador (nome, nível, HP atual/máx, barra EXP). Cores de HP: verde/amarelo/vermelho (já implementado — conferir limiares do Red:

50% verde, > 20% amarelo, ≤ 20% vermelho).

Menu de batalha: LUTAR / PKMN (POKéMON) / MOCHILA (ITEM) / FUGIR (RUN) com cursor ▶ e a caixa de golpes com tipo/PP.
Textos de batalha exatamente como no Red, traduzidos ("Um PIDGEY selvagem apareceu!", "Vai! BULBASAUR!", "Foi super eficaz!", "Acertou em cheio!"…). Centralizar em strings_pt.json.
Transições de encontro (espiral/listras como no Red), troca de Pokémon, evolução, captura (3 balanços + brilho) — alinhar ao Red; a F51 refina as animações.
GPDex: lista de 151 com número, ícone, "visto/capturado", ordem da Pokédex nacional, tela de detalhe (sprite de frente, altura, peso, categoria, descrição, tipos). dex_overlay.dart, dex_logic.dart.
Menu de time com ícones 16×16 e barra de HP; Resumo com stats, golpes, tipo, ID/OT.
PC do Bill (caixas), Centro Pokémon (cura com a animação das 6 bolas), Poké Mart.

Aceite: goldens regenerados em Linux nos 3 tamanhos; test/ui_matrix_test.dart verde; nenhum texto cortado (AutoFitText).

## 14. F48 / F49 — MUNDO: KANTO DO RED
### 14.1 Situação atual (A9) e objetivo

Hoje há 45 mapas originais minúsculos (≤ 22×18 tiles), gerados por tools/build_maps.py (1246 linhas) a partir de uma tabela própria, carregados por lib/game/world/tiled_loader.dart / map_models.dart, com objetos e warps em JSON, eventos em assets/scripts/*.json (100 arquivos) executados por lib/game/script/script_engine.dart (335 linhas). O objetivo é Kanto completo, com os mesmos mapas, conexões, warps, NPCs, placas, itens no chão e treinadores do Red.

### 14.2 Fonte e formato dos dados (verificado em pokered)
Blocos de cada mapa: maps/<Mapa>.blk (1 byte por bloco; 226 arquivos).
Cabeçalho (tileset, tamanho, conexões entre mapas): data/maps/headers/<Mapa>.asm (ex.: PalletTown conecta ao norte com Route1 e ao sul com Route21).
Objetos (warps, placas, NPCs, itens, treinadores): data/maps/objects/<Mapa>.asm.
Tilesets e blocksets: gfx/tilesets/<nome>.png e gfx/blocksets/<nome>.bst (cada bloco do blockset define a composição em tiles 8×8; confirme o tamanho do bloco lendo o .bst e o código que o usa antes de implementar o conversor).
Colisão/portas/bordas/árvores cortáveis/bordas de pulo (ledges): data/tilesets/collision_tile_ids.asm, pair_collision_tile_ids.asm, door_tile_ids.asm, cut_tree_blocks.asm, ledge_tiles.asm, spinner_tiles.asm, bookshelf_tile_ids.asm.
Sprites do overworld (NPCs/jogador): gfx/sprites/, data/sprites/.
Música por mapa: data/maps/songs.asm.
### 14.3 Tarefas do conversor (F48-T1 a T4) — faça e teste antes de converter qualquer cidade

F48-T1 — Ler o formato atual. Leia (com sed -n) tools/build_maps.py, tools/tileset.py, lib/game/world/tiled_loader.dart, map_models.dart, tiles.dart, render_cache.dart, assets/maps/index.json e um mapa pequeno (ex.: assets/maps/home.json). Documente em docs/FORMATO_MAPAS.md: camadas, tamanho do tile, GIDs, colisão, above, warps, objetos, scripts.

F48-T2 — tools/import_pokered.py --maps converte .blk + blockset + tileset em:

um tileset PNG nativo em assets/images/tiles_red/<tileset>.png (2 bpp → 4 tons, sem suavização);
um JSON de mapa no formato do jogo (camadas base/above/colisão), com conexões entre mapas (o Red permite andar de um mapa para o vizinho sem warp: implemente connection north/south/east/west com offset e transição contínua, ou, como alternativa aceita, warp automático na borda; registre a escolha em D12);
objetos: warps, placas, NPCs (com sprite, movimento, texto), itens, treinadores (com campo de visão).
O conversor deve ser idempotente e determinístico; o generatedBy e o hash do pokered vão no JSON.

F48-T3 — Colisão e interações do Red: árvores (Cut), água (Surf), pedras (Strength), ledges (pular em uma direção), portas, escadas, bookshelf/placas (A para ler), "vender/curar" em balcões, "grama alta" (encontros), "tile de cave" (encontros em caverna) e eventos por tile.

F48-T4 — Câmera/viewport: o mundo continua 160×144 (10×9 passos de 16 px). Mapas maiores que a janela rolam; menores ficam centralizados sobre preto (D2). Teste golden por mapa em 393×524 (test/world_map_golden_test.dart) — gerar só em Linux.

### 14.4 Ordem de conversão (um mapa/área por commit; cada um com golden, warps testados e jogável do início ao fim)

F48 (parte 1): Pallet Town → Casa do jogador (1F/2F) → Casa do rival → Laboratório do Prof. Carvalho → Route 1 → Viridian City (Mart, Centro Pokémon, Ginásio, Escola) → Route 22 → Route 2 (e Portão) → Viridian Forest → Pewter City (Museu, Ginásio, Mart, Centro) → Route 3 → Mt. Moon (3 andares) → Route 4.

F49 (parte 2): Cerulean City (Ginásio, Mart, Centro, casa roubada) → Routes 24/25 e Casa do Bill → Route 5 → Caminho Subterrâneo → Day Care → Route 6 → Vermilion City (Ginásio, Porto) → S.S. Anne → Route 11 → Diglett's Cave → Route 9 → Rock Tunnel → Route 10 → Lavender Town → Pokémon Tower → Route 8 → Route 7 → Celadon City (Dept. Store, Game Corner, Esconderijo Rocket, Ginásio) → Routes 16/17 (Cycling Road)/18 → Fuchsia City (Safari Zone, Ginásio) → Routes 15/14/13/12 (Snorlax) → Silph Co. → Saffron City (Dojo, Ginásio) → Routes 19/20/21 → Seafoam Islands → Cinnabar Island (Mansion, Lab, Ginásio) → Route 23 → Victory Road → Indigo Plateau → Elite Four → Sala do Campeão → Cerulean Cave → Power Plant.

### 14.5 Eventos e progressão do Red (scripts)

Estenda o ScriptEngine (comandos novos documentados em docs/SCRIPTS.md) para cobrir: Oak's Parcel, Pokédex, escolha do inicial e batalha com o rival, S.S. Ticket, Snorlax e Poké Flute, Silph Scope, Card Key, Secret Key, bicicleta/Bike Voucher, Safari Zone (regras próprias), troca de itens por Pokémon (Magikarp), fósseis, NPC que dá TMs/HMs, insígnias (8) que liberam HMs/obediência, blackout, Hall da Fama, Pokédex rating. Cada evento = flag de progresso salva no save (v5), idempotente, com teste de script (test/script_engine_test.dart).

### 14.6 Pokémon que pedem outros sistemas

Pesca (Old/Good/Super Rod), Surf/Fly/Cut/Strength/Flash (field moves), Bike, Repel, Escape Rope, Dig, Teleport, Rare Candy, Itemfinder, Game Corner (moedas/prêmios — pode ficar para o final).

### 14.7 Aceite F48/F49

Jogável de ponta a ponta do quarto do jogador até o Campeão sem softlock (usar/estender tools/simulate_campaign.py e test/campaign_balance_test.dart com um bot de campanha que cumpra os eventos obrigatórios); todos os warps bidirecionais (teste automatizado); sem tile "-1 como buraco"; goldens por mapa; docs/MAPAS_KANTO.md com a tabela mapa→arquivo→status.

## 15. F50 — ÁUDIO

Fatos atuais: 26 trilhas (bgm_*), 100 gritos (cry_*), 61 efeitos (sfx_*), 9 jingles, 4 ambientes — tudo gerado por tools/generate_audio.py (onda quadrada/triangular/ruído). Manifesto em assets/data/audio_manifest.json; serviço em lib/game/audio.dart (cry(speciesId) toca cry_<id>).

Política (decisão do autor, registrar em D13): o autor quer o jogo o mais próximo do Red. Há 3 caminhos; implemente o escolhido, pergunte uma vez antes de começar:

Síntese fiel por parâmetros (recomendado, sem arquivos de áudio de terceiros no repo): reimplementar no gerador as 3 vozes do Game Boy (2 pulsos + onda + ruído) lendo os dados do pokered:
Gritos: data/pokemon/cries.asm (base cry, pitch, length) + audio/sfx/cryNN_1/2/3.asm (as 3 vozes de cada grito base) → render determinístico por espécie (151 gritos);
Músicas: audio/music/*.asm (notas/duração/instrumento por canal) → renderizador que interprete o formato de comandos de música do Red (verifique audio/engine_1.asm e audio/notes.asm) e gere OGG em loop com intro (bgm_<nome>_intro.ogg + _loop.ogg, o padrão atual);
Efeitos: audio/sfx/*.asm.
Compor temas originais "no clima" do Red (sem reproduzir as melodias).
Arquivos de áudio fornecidos pelo autor (ele cuida da licença): apenas ler o manifesto e tocar.

Tarefas:

F50-T1: tools/generate_audio.py → módulo novo tools/gb_sound.py (síntese das 4 vozes do GB) + tools/render_cries.py para os 151 gritos. Teste test/audio_contract_test.dart: todo dex tem cry_<id> no manifesto; duração e loudness dentro de limites; nenhum clipping.
F50-T2: mapa de música por mapa (data/maps/songs.asm): Pallet, cidades, rotas, cavernas, torre, Liga, batalha selvagem/treinador/líder/campeão, vitória, evolução, Centro Pokémon, Game Corner, Cycling.
F50-T3: efeitos de menu, colisão, passos, cura, captura, "level up", "item obtido", "insígnia obtida".
F50-T4: AudioService continua com prioridades e grupos de mixagem; sem vazamento de vozes (test/stress_soak_test.dart). Cada trecho longo precisa de fade e cache; APK não pode passar muito de ≈ 12 MB por ABI sem assets (os assets sobem o total — reporte o novo tamanho).
16. F51 — ANIMAÇÕES DE GOLPE E DE CAPTURA
Fonte: data/moves/animations.asm, data/battle_anims/ e gfx/battle/ (move_anim_0/1.png, balls.png, battle_hud_1..3.png, ghost.png…). Hoje o jogo usa assets/images/fx/*.png e assets/data/fx_atlas.json / move_anims.json gerados por tools/generate_battle_fx.py (1565 linhas).
Reimplemente o catálogo de animações do Red (cada golpe = sequência de sub-animações com tilesets de move_anim_0/1, flashes de tela, tremor, deslocamento do sprite, "blink" de dano), mantendo o motor Timeline/FxLayer existente (lib/ui/fx/). Respeitar reduceFlashes (acessibilidade).
Captura: arremesso, sprite entrando na bola, 1–3 balanços, "click" e estrelas — fiel ao Red (engine/battle/ + gfx/battle/balls.png).
Transições de entrada de batalha (espiral/listras conforme selvagem/treinador/líder), troca de sprite do jogador (arremessa Pokébola), faint (sprite desce), ganho de EXP, subida de nível, evolução (pisca entre as formas), Hall da Fama.
Teste de contrato: todo golpe de moves.json tem animação (ou fallback explícito por tipo registrado); timeline sem estouro de tempo; test/move_anims_test.dart, move_fx_test.dart atualizados.
17. F52 — DOCUMENTAÇÃO NOVA, QA FINAL E RELEASE
### 17.1 Documentação (apagar a atual e refazer — sem duplicados)

Apague e recrie, em português:

README.md (o que é, aviso de IP D6, requisitos, rodar/testar/compilar, controles, estrutura, como regenerar assets, link para os docs);
docs/STATUS.md, docs/ROADMAP.md (fases F40–F52 + o que for pendente), docs/DECISOES.md (D1'…D13), docs/FONTES.md, docs/FORMATO_MAPAS.md, docs/MAPAS_KANTO.md, docs/SCRIPTS.md, docs/MECANICAS_GEN1.md (fórmulas implementadas, quirks reproduzidos/omitidos — D7), docs/QA_DEVICE.md, docs/MANUAL_TEST.md, docs/RELEASE_ANDROID.md, docs/TRADUCOES_PENDENTES.md;
docs/AUDITORIA_VISUAL.md só se ainda tiver itens abertos; senão remova;
docs/fases/*.md (F31–F34) arquive em docs/historico/ ou remova (conteúdo da era "criaturas próprias");
CHANGELOG.md: nova entrada 2.0.0 ("réplica do Pokémon Red"); subir pubspec.yaml para version: 2.0.0+3 (o teste test/version_test.dart exige pubspec, CHANGELOG e Gradle sincronizados);
Remover duplicados e mortos: o que não é referenciado por lib/, test/, tools/ ou pubspec.yaml (rode grep -rn por arquivo antes de apagar). Registrar a lista removida em CHANGELOG.md.
### 17.2 QA em aparelho real e sem crash
Completar docs/QA_DEVICE.md (checklist físico em Android; MIUI/Xiaomi sideload já documentado).
Estresse: ≥ 600 encontros acelerados, 3 saves, troca de app (pause/resume), rotação, botão Voltar, notch, pouca memória; crash.log vazio nos testes.
Desempenho: 60 fps no mundo e na batalha em aparelho médio; sem jank ao entrar na batalha (pré-aquecer sprites do mapa atual); memória sob controle com 453 imagens pequenas.
Acessibilidade: texto grande (1.5×), reduzir flashes, remapeamento de teclas, vibração, paleta GB/GBC.
### 17.3 Release
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols (JAVA_HOME conforme o README atual), assinar com o keystore do autor (android/key.properties, ignorado pelo git — nunca versionar).
Atualizar docs/RELEASE_ANDROID.md com tamanhos reais por ABI (hoje ≈ 11,7 / 12,2 / 12,4 MB).
O jogo não vai para a Play Store (sem AAB); distribuição por sideload.
Gerar também flutter build linux --release e flutter build windows --release se o ambiente permitir.
Regenerar todos os goldens em Linux e revisar visualmente os diffs principais.
18. FORMATO DO RELATÓRIO AO FINAL DE CADA FASE
FASE: F4x — <nome>
STATUS: concluída | parcial (por quê)
ARQUIVOS ALTERADOS: <lista com contagem de linhas +/->
ARQUIVOS REMOVIDOS: <lista>
ASSETS GERADOS: <caminhos + contagem + tamanho em MB>
TESTES: <nº antes → nº depois>, novos: <lista>, migrados: <lista>
COMANDOS RODADOS: dart format / flutter analyze / flutter test / check_coverage (resultado de cada um)
COBERTURA: batalha %, modelos %, save %, scripts % (portão: 90/85/80/85)
DECISÕES TOMADAS / PERGUNTAS AO AUTOR: <lista>
RISCOS / PENDÊNCIAS: <lista>
PARADO EM: <linha para docs/STATUS.md>
19. CHECKLIST FINAL (marque tudo antes de declarar o projeto pronto)
[ ] assets/images/pokemon/ removida; nada de HTML/_RG no repo.
[ ] 151 sprites de frente (56×56 canvas) e 151 de costas (32×32, exibidas 64×64), 4 tons, sem borrão.
[ ] 151 espécies com stats/tipos/EXP/evoluções/learnsets/TM-HM/Pokédex do Red, em PT-BR.
[ ] Growth.mediumSlow implementada e testada contra a tabela do Red.
[ ] 165 golpes; todos os efeitos da seção 9 implementados e testados; loader falha em efeito desconhecido.
[ ] Motor Gen 1 padrão; nenhum caminho Gen 3 alcançável; fórmulas com testes dourados do assembly.
[ ] Captura, fuga, EXP/Stat EXP, crítico, precisão 1/256, status, IA de treinador conforme o Red.
[ ] Itens/TMs/HMs/lojas do Red; sem bagas/itens de Gen 2–3.
[ ] Treinadores e encontros selvagens do Red (tabelas geradas do assembly).
[ ] UI de batalha, time, PC, Mart, Centro Pokémon e GPDex (151) fiéis ao Red, nos 3 tamanhos.
[ ] Kanto completo jogável do início ao Campeão, sem softlock; warps e conexões testados.
[ ] Gritos (151), músicas e efeitos conforme a política D13; sem clipping.
[ ] Animações de golpe e de captura conforme o Red; reduceFlashes respeitado.
[ ] Save v5 com aviso de incompatibilidade; sem crash ao abrir save antigo.
[ ] Shiny/"rara" desativados (D8); lendários por script.
[ ] flutter analyze limpo; testes verdes; cobertura ≥ portão; CI verde; goldens em Linux.
[ ] Docs novas em PT-BR; README com aviso de IP; .gitignore sem test/failures e coverage.
[ ] APK por ABI assinado, tamanho reportado; crash.log vazio nos fluxos de QA.
[ ] Logo GPMON intacta (assets/brand/gpmon.png, assets/images/logo.png, ícone, splash).
20. PRIMEIRA AÇÃO (faça agora)
Leia README.md, docs/STATUS.md, docs/ROADMAP.md, docs/DECISOES.md, pubspec.yaml.
Rode a baseline (F40-T1) e reporte o resultado.
Faça a única pergunta de configuração ao autor (junte tudo numa mensagem curta): (a) repo privado ou assets de terceiros fora do git (D6/F40-T4)? (b) política de áudio: síntese fiel / composição original / arquivos do autor (D13)? (c) evolução por troca: como tratar no jogo single-player (D11)? (d) conexões de mapa: transição contínua ou warp na borda (D12)?
Depois das respostas, execute F40 → F41 → F42 … na ordem, sem pular fases e sem misturar tarefas.
