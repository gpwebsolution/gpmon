# GPMON — Progresso

> **Próxima: F23-T5** — validar em dispositivo real (MIUI/Xiaomi, áudio, toque).
> F24-T1/T2/T3/T4 (Pokébolas, medicina, dinheiro e sortimento) concluídas como
> adiantamento; F24-T5+ e F25 seguem na fila.
> Lacunas vs. Pokémon Red documentadas na seção 2.3 e nas Fases 24/25 do
> `PLANO_MESTRE.md`.

## F23 — T5: ajuste mobile (Poco X4 5G Pro) (parcial)

- **O que fez**: a câmera do mundo deixou de usar resolução fixa 160×144 e agora
  usa `visibleGameSize`: em retrato mantém 160 colunas e revela mais altura; em
  paisagem mantém 144 linhas e revela mais largura, preenchendo o espaço do jogo
  sem tarjas. O `Shell` deixa o mundo ocupar toda a área acima do deck (antes ele
  ficava com só ~40% da tela). O deck subiu de 30%/260 dp para 40% (240–420 dp);
  `MobileDeck` dimensiona D-Pad/A/B pela largura/altura e coloca START/SELECT
  acima, sem o `FittedBox` que encolhia tudo. README e `docs/MANUAL_TEST.md`
  descrevem o layout e a rotação.
- **Teste**: `test/touch_controls_test.dart` (2) e `test/world_viewport_test.dart`
  (1); suíte completa **333 testes**; `flutter analyze` limpo. APK/AAB release
  recompilados com o ajuste.
- **Pendência**: validar no Poco a instalação, áudio, toque, rotação e saves;
  o restante do checklist da F23-T5 segue aberto.

## F23 — T4: splash, ícones e orientação (concluída)

- **O que fez**: auditou a arte Android da F20-T6 (ícone adaptativo/redondo,
  monochrome, splash por densidade e tema Android 12+) e adicionou testes de
  regressão para o splash `values-v31`/`values-night-v31`, o logo centralizado
  nos `launch_background` e o manifest sem `android:screenOrientation`, com
  `orientation`/`screenSize` no `configChanges`. `docs/RELEASE_ANDROID.md`
  documenta splash, ícones e suporte a retrato/paisagem.
- **Teste**: `flutter test test/android_assets_test.dart` → 6 verdes; suíte
  completa **332 testes**; `flutter analyze` limpo.
- **Pendência**: validação em aparelho real fica na F23-T5.

## F23 — T3: AAB e sideload (concluída)

- **O que fez**: gerou o AAB de release assinado com o mesmo keystore do APK
  (`build/app/outputs/bundle/release/app-release.aab`, 57,7 MB). Novo
  `docs/RELEASE_ANDROID.md` documenta build APK/AAB, verificação de versão e
  assinatura, sideload via `adb`/arquivo, restrições MIUI/Xiaomi, upload no Play
  Console com Play App Signing e checklist de release; README aponta para ele.
- **Teste**: `jarsigner -verify -certs` → `jar verified`; `keytool -printcert`
  mostra `CN=GPMON, O=GP Web Solution` e validade até 2054; `aapt2` confirma
  `versionCode=1`/`versionName=1.0.0` no APK.
- **Pendência**: teste em dispositivo real (instalação/áudio/toque) fica na
  F23-T5; splash/ícones/orientação na F23-T4.

## F23 — T2: versionamento e changelog (concluída)

- **O que fez**: manteve a versão canônica `1.0.0+1` no `pubspec.yaml` (o `+1`
  vira `versionCode` e `1.0.0` vira `versionName` no APK) e criou `CHANGELOG.md`
  no formato Keep a Changelog com as notas da versão 1.0.0. README ganhou a
  política de versionamento (minor/patch e incremento obrigatório do build) e
  novo `test/version_test.dart` protege a sincronia entre pubspec, changelog e
  Gradle.
- **Teste**: `flutter test test/version_test.dart` → 2 verdes; suíte completa
  **330 testes**; `flutter analyze` limpo. `aapt2 dump badging` confirma
  `versionCode='1'` e `versionName='1.0.0'` no APK release.
- **Pendência**: nenhuma; AAB/Play Store seguem na F23-T3.

## F23 — T1: build debug e release assinado (concluída)

- **O que fez**: gerou keystore PKCS12 local (`android/gpmon-release.jks`, 4096
  bits, alias `gpmon`) e `android/key.properties`, ambos ignorados pelo git.
  `android/app/build.gradle.kts` passou a ler o keystore e assinar o release com
  ele, com fallback para as chaves de debug quando o arquivo não existe. README
  documenta criação do keystore, `JAVA_HOME` e verificação com `apksigner`.
- **Build**: `flutter build apk --debug` → `app-debug.apk`;
  `flutter build apk --release` → `app-release.apk` (62,6 MB).
- **Teste**: `apksigner verify --print-certs` confirma no release
  `CN=GPMON, O=GP Web Solution` (SHA-256 `4204…52a6e`); debug continua com
  `CN=Android Debug`.
- **Pendência**: nenhuma; AAB/Play Store seguem na F23-T3.

## F22 — T5: golden tests de HUD/telas (concluída)

- **O que fez**: novo `test/golden_screens_test.dart` renderiza em 160x144 e
  compara três goldens: HUD de batalha (`hud.png`), tela de título
  (`title_screen.png`) e lista de criaturas da pausa (`party.png`). O teste
  carrega `Data`, `Maps`, `FxAtlas`, a fonte bitmap e a PixelifySans, pré-cacheia
  as imagens assíncronas e usa `Random(7)` nas criaturas para HP determinístico.
- **Teste**: `flutter test test/golden_screens_test.dart` → 3 verdes; suíte
  completa **328 testes**; `flutter analyze` limpo.
- **Pendência**: nenhuma; próxima é F23-T1 (build debug/release assinado).

## F22 — T4: profile de memória/CPU (concluída)

- **O que fez**: novo `MapRenderCache` pré-computa, por mapa, os `Rect` de
  origem/destino dos tiles, quais águas encostam em terra, as posições de
  placas/sinais, os gatilhos de placa e o clima. O laço do mundo reutiliza um
  buffer de atores e um comparador estático, `Paint`s fixos para sombra, tint,
  fade e flash, e não reconstrói mais o `Set` de sinais nem reconsulta o clima a
  cada frame. `FxSprite.frameRect` e `SpriteSheet.drawFrame` guardam os
  retângulos por frame; a câmera muta o `Vector2` existente em vez de alocar um
  novo. A chuva usa `Paint`s estáticos e um `Float32List` reaproveitado com
  `drawRawPoints` (um comando por frame em vez de 48 `Offset`s + `drawLine`).
- **Teste**: novo `test/render_cache_test.dart` valida identidade dos `Rect` e
  caches de costa/placas/sinais/clima em todos os mapas reais;
  `fx_atlas_test` confirma a reutilização dos retângulos de frame. Suíte
  completa **325 testes**; `flutter analyze` limpo.
- **Pendência**: nenhuma; goldens adicionados em F22-T5.

## F22 — T3: testes de input START/SELECT (concluída)

- **O que fez**: `test/input_test.dart` passou a cobrir o caminho completo de
  START/SELECT. Verifica o mapeamento de teclado (`P` → START, `Shift` →
  SELECT), START abrindo a pausa sem empilhar enquanto modal, SELECT alternando
  o som e gravando `sound` em `options`, e que nenhum dos dois é tratado como
  direção. Os testes do `InputRouter` e do toque (`StartSelect`) continuam
  cobrindo a prioridade da UI e os botões na tela.
- **Teste**: `test/input_test.dart` → 8 verdes; suíte completa **321 testes**;
  `flutter analyze` limpo.
- **Pendência**: nenhuma; performance coberta em F22-T4.

## F22 — T2: testes de encontro (concluída)

- **O que fez**: novo `test/encounter_flow_test.dart` verifica o jingle/cry da
  transição, o alerta de treinador, a BGM de batalha e de lendário, a tabela
  rara (`rareWild`), o registro na GPDEX e o bloqueio de encontros raros antes
  da Liga. `AudioService.init` agora aceita um `AudioBackend` para testes.
- **Teste**: `test/encounter_flow_test.dart` → 6 verdes; suíte completa **316
  testes**; `flutter analyze` limpo.
- **Pendência**: nenhuma; input START/SELECT coberto em F22-T3.

## F22 — T1: teste de fluxo crítico (concluída)

- **O que fez**: novo `test/flow_test.dart` valida o caminho casa → laboratório →
  Rota 1 → Rota 2 → cidade → Ginásio → Liga, o bloqueio da Rota 1 sem inicial,
  encontros/espécies válidos, os três iniciais, os líderes dos dois ginásios, a
  captura/registro na GPDEX e a abertura da Liga com duas insígnias.
- **Teste**: `test/flow_test.dart` → 5 verdes; suíte completa **310 testes**;
  `flutter analyze` limpo.
- **Pendência**: nenhuma; encontros aprofundados em F22-T2.

## F21 — T5: tutorial inicial e dicas contextuais (concluída)

- **O que fez**: o script `intro_home` ensina movimentação, confirmação e menu.
  Novo `tutorial.dart` escolhe uma dica por mapa/progresso (laboratório, Esferas,
  grama alta, cura, ginásios, Liga e caverna). Cada dica grava a flag
  `hint:<id>` no save e aparece uma vez por 7 s em um banner não bloqueante.
- **Teste**: novo `test/tutorial_test.dart` cobre progressão, não repetição,
  localização PT/EN, controles no script e o banner. Suíte completa **305
  testes** verdes; `flutter analyze` limpo.
- **Pendência**: novas dicas podem ser adicionadas em `tutorial.dart` conforme
  novas áreas entrarem.

## F21 — T4: internacionalização PT/EN (concluída)

- **O que fez**: `strings_pt.json` foi ampliado para **208 chaves** e recebeu um
  `strings_en.json` equivalente. O loader carrega os dois locales, `GameData`
  guarda `stringsEn` e `Data.string`/`Data.format` aplicam o idioma ativo com
  fallback para PT. A opção **IDIOMA** (PORTUGUÊS/INGLÊS) foi adicionada ao
  painel, persiste em `options['language']` e alterna na hora. Título, pausa,
  loja, PC, GPDEX, Hall da Fama, HUD e menus/ações de batalha foram traduzidos.
- **Teste**: novo `test/i18n_test.dart` cobre paridade PT/EN, fallback,
  interpolação, ciclo/normalização do idioma e a linha IDIOMA no painel. Suíte
  completa **298 testes** verdes; `flutter analyze` limpo.
- **Pendência**: textos de conteúdo (diálogos, nomes, descrições e mensagens do
  motor de batalha) continuam em PT; localizar conteúdo fica para uma fase
  futura.

## F21 — T3: acessibilidade (concluída)

- **O que fez**: submenu **ACESSO** com contraste alto, fonte grande e flashes
  reduzidos. O contraste aplica uma matriz sobre a paleta ativa; a fonte usa
  `TextScaler` composto com a escala do sistema (validado em título, opções,
  pausa e diálogo); a redução de flashes limita clarões, remove inversões de
  tela e preserva tremores/partículas. As opções persistem no save.
- **Teste**: `test/options_test.dart` cobre ciclos/valores e o submenu;
  `test/accessibility_test.dart` cobre filtro de contraste, inversão suprimida
  e layout com fonte grande. Suíte completa **293 testes** verdes;
  `flutter analyze` limpo.
- **Pendência**: i18n PT/EN fica em F21-T4.

## F21 — T2: remapeamento de teclas e sensibilidade do D-Pad (concluída)

- **O que fez**: novo `KeyBindings` com padrões e overrides persistidos em
  `options['keyBindings']`, reset e rótulos legíveis. O `InputRouter` ganhou
  auto-repeat configurável para menus (delay + intervalo), cancelado ao soltar
  a direção ou remover a tela. O `Shell` usa os bindings dinâmicos, ignora
  repeats do SO e respeita a captura de tecla. OPÇÕES ganhou **D-PAD**
  (lento/normal/rápido) e **TECLAS**, com captura de tecla bruta (ESC cancela)
  e RESTAURAR.
- **Teste**: novo `test/key_bindings_test.dart` cobre defaults/overrides,
  persistência, rótulos, sensibilidade e repetição; `options_test` cobre a
  captura no painel. Suíte completa **287 testes** verdes; `flutter analyze`
  limpo.
- **Pendência**: i18n fica em F21-T4.

## F21 — T1: tela de opções completa (concluída)

- **O que fez**: novo `OptionsPanel` em tela cheia no título e na pausa, com
  velocidade de texto (lento/médio/rápido), animações de batalha, paleta
  GBC/GB, controles de toque, SOM e volumes de geral/música/efeitos em 8
  passos. O controlador preserva as opções ao começar um novo jogo e mantém
  `touchControls` sincronizado; `PaletteService.apply` envolve a tela do
  `Shell`, aplicando o modo GB em título, mundo, batalha e menus. A caixa de
  diálogo usa `FxTimings.textTypeDelay` (17/33/50 ms).
- **Teste**: novo `test/options_test.dart` cobre normalização/ciclos, volume,
  atraso do texto, setters e o painel (layout + input). Suíte completa **281
  testes** verdes; `flutter analyze` limpo.
- **Pendência**: i18n fica em F21-T4.

## F20 — T7: sprites de NPCs e objetos de mapa (concluída)

- **O que fez**: o gerador ganhou **13 paletas novas de NPC** (lojista,
  marinheiro, minerador, explorador, guia, mãe, criança, guarda, pescador,
  viajante, líder, elite e campeão) e duas animações de mundo: `world_plate`
  (4 frames, solta/pressionada) e `world_sign` (3 frames com brilho). O
  `build_maps.py` troca o sprite por identidade via `NPC_SPRITES` e marca o
  gatilho da caverna com `visual: plate`. O mundo desenha sinais em qualquer
  posição, itens ainda não coletados com ícone real + sombra + flutuação, e a
  placa afunda/pisca quando o jogador está sobre ela.
- **Teste**: novo `test/map_objects_test.dart` confere sprite de todo NPC no
  atlas, ícone/flag de cada item de mapa, frames da placa e arte de
  placa/sinal; `fx_atlas_test` cobre os novos sprites. Suíte completa **275
  testes** verdes; `flutter analyze` limpo.
- **Pendência**: idle animado de NPCs e transições de menu ficam para F25-T3.

## F20 — T6: ícone, splash e arte da loja Android (concluída)

- **O que fez**: `tools/generate_assets.py` passou a gerar a camada
  **monochrome** do ícone adaptativo (mdpi→xxxhdpi), um **splash logo**
  transparente próprio (200 dp em mdpi até 800 px em xxxhdpi),
  `assets/store/icon_512.png` e `assets/store/feature_1024x500.png` (logo +
  criatura sobre gradiente). O manifest ganhou `roundIcon`; os XMLs
  `mipmap-anydpi-v26`/`v33` cobrem ícone normal e redondo, com monochrome no
  Android 13+; `launch_background` usa `@drawable/splash_logo`, centralizado em
  retrato e paisagem.
- **Teste**: novo `test/android_assets_test.dart` valida tamanhos dos assets da
  loja, splash nas 5 densidades, monochrome, XML redondo e referência ao splash.
  Suíte completa **271 testes** verdes; `flutter analyze` limpo.
- **Pendência**: assinatura de release e AAB/Play Store ficam na F23-T3.

## F20 — T5: sprites de criaturas com sombra e idle (concluída)

- **O que fez**: novo `CreatureSprite` desenha uma sombra elíptica padronizada
  sob a criatura e alterna o idle em **2 frames** (base e respiração de −1 px)
  com `FrameClock` + `ValueNotifier`; a árvore só é reconstruída quando a fase
  muda (a cada `FxTimings.idleStep` = 45 frames), sem alocação por frame. O
  `PixelImage` continua aplicando a paleta shiny. O widget entrou na batalha,
  na ficha da GPDex e no resumo da pausa.
- **Teste**: novo `test/creature_sprite_test.dart` valida a alternância 0/1 do
  idle, os **100 PNGs** frente/costas em 32×32 e a presença do contorno padrão
  `#1b241a`, além do widget com sombra sem exceções. Suíte completa
  **267 testes** verdes; `flutter analyze` limpo.
- **Pendência**: a arte ainda reutiliza a base por tipo (fogo/água/grama etc.);
  silhuetas exclusivas por criatura ficam para uma revisão de arte futura.

## F20 — T4: batalha com bioma + fase do dia + clima (concluída)

- **O que fez**: `Battle` ganhou `battleWeather` e `battleDayPhase`, definidos
  no início da batalha a partir do mapa (`weatherForMap`) e do tempo de jogo
  (`dayPhaseForSeconds`). A `BattleViewport` recebe clima/fase e a cena usa
  `BattleClimateOverlay`, uma camada animada por `FrameClock` que aplica
  `dayTint` (amanhecer/dia/entardecer/noite) e `drawWeather` (chuva/neve), a
  mesma função do mapa. O clima também aparece nas margens do viewport
  imersivo. Os fundos por bioma (grama/água/caverna/ginásio) continuam válidos
  e agora combinam com o horário e o clima da rota.
- **Teste**: `test/battle_viewport_test.dart` cobre os parsers de clima/fase,
  fallbacks e uma batalha noturna com neve sem exceções. Suíte completa
  **264 testes** verdes; `flutter analyze` limpo.
- **Pendência**: assinatura de release e AAB/Play Store ficam na F23-T3.

## F20 — T3: retratos e telas de VS completas (concluída)

- **O que fez**: `tools/generate_assets.py` gera **5 fundos de VS 160×144**
  (`vs_bg_rival`, `vs_bg_leader`, `vs_bg_elite`, `vs_bg_champion`,
  `vs_bg_default`) com gradiente, faixa diagonal, linhas de velocidade,
  aura/emblema atrás do retrato e palco. `trainerVsBackdrop(sprite)` e
  `trainerVsLabel(sprite)` classificam rival/líder/Elite/Campeão pelo sprite.
  A `TrainerVsBar` agora mostra o fundo próprio, um "VS" grande, o retrato
  ampliado de **96×96** e um painel inferior com classe + nome, mantendo a
  animação de entrada (`reveal`, `dx`, `dy`, opacidade).
- **Teste**: `test/trainer_vs_test.dart` valida fundo/rótulo por tipo, retrato
  de 96 px, painel/nome e revelação zero. Suíte completa **262 testes** verdes;
  `flutter analyze` limpo.
- **Pendência**: os retratos ainda são o sprite 56×56 ampliado; arte exclusiva
  por personagem fica para uma revisão futura de arte.

## F20 — T2: ícones de item, Esfera, TM e insígnia (concluída)

- **O que fez**: `tools/generate_assets.py` passou a gerar **32 ícones 16×16** em
  `assets/images/items/<id>.png` — poções/medicina, status, revive, as 4
  Esferas, as 3 pedras, a chave e as 11 TMs — e **8 insígnias** em
  `assets/images/badges/badge_<i>.png`. `Item.iconAsset`, `badgeNames` e
  `badgeIconAsset(i)` centralizam os caminhos. A MOCHILA da pausa virou uma
  lista real de itens (ícone, quantidade, descrição e rolagem; TMs abrem o
  seletor de ensino e Poção pode ser usada fora da batalha). A loja mostra o
  ícone na lista, quantidade, confirmação e resultado; a mochila da batalha
  mostra o ícone do item selecionado; o diálogo de recompensa no mapa exibe o
  ícone do item; a pausa e os slots do CONTINUAR mostram as insígnias
  conquistadas.
- **Teste**: novo `test/item_icons_test.dart` valida os 32 ícones no bundle,
  os 8 das insígnias, exclusividade dos caminhos, categorias principais e a
  contagem de insígnias do save (bitmask em `SaveSlotInfo`).
  Suíte completa **261 testes** verdes; `flutter analyze` limpo.
- **Pendência**: o PC guarda criaturas (não itens), então os ícones de item não
  têm onde aparecer nele; a loja da Liga e os itens de campo seguem em
  F24-T6.

## F20 — T1: tileset com biomas, transições e sombras (concluída)

- **O que fez**: o tileset passou de **17 para 39 tiles**. `tools/tileset.py`
  virou a fonte única dos índices; entraram `sand` (areia), `cave`/`cave_wall`
  (caverna), `wood` (piso de interior), `shore` (costa areia/água) e `shadow`
  (sombra translúcida), além de 16 variantes `path_edge_*`. O
  `tools/build_maps.py` escolhe a variante do caminho por uma máscara N/S/W/E
  dos vizinhos, calcula e emite a nova camada `shadow` (árvores e telhados
  projetam sombra no piso abaixo) e passou a usar areia na Cidade Porto/Rota 3,
  caverna nas cavernas e madeira nos interiores. O loader/mapa expõem
  `tileCount` e `shadowAt`; o mundo desenha a sombra antes dos atores.
- **Teste**: novo `test/tileset_test.dart` (4 casos) cobre índices, pisos por
  mapa, transição de caminho e sombras; `test/data_test.dart` agora deriva o
  range de `map.tileCount` em vez de `stairsTile`. Suíte completa **257 testes**
  verdes; `flutter analyze` limpo.
- **Pendência**: os tiles novos são arte procedural simples; falta revisar em
  dispositivo real e evoluir para autotiles de canto/curva (F20-T1 pode ser
  revisada numa futura melhoria de autotiles).

## F24 — T4: sortimento progressivo e compra em lote (concluída)

- **O que fez**: `ShopEntry` ganhou `minBadges` e `flag`; `ShopLogic`
  (`availableEntries`) filtra o sortimento pelo número de insígnias e a loja só
  lista o que está liberado (comprar item bloqueado falha). Vila libera a Grande
  Esfera com 1 insígnia; a Loja de TMs libera TMs 6–11 + Hiper Poção/Restaurador
  com 1; Porto libera Ultra/Hiper/Revive com 1 e Poção Máxima/Restaurador
  Total/Revive Máximo/Pedra d'Água com 2. A quantidade já aceitava ↑↓ ±1 e
  ←→ ±10; **SELECT** agora define o máximo (vender/comprar tudo), mantendo o
  teto de 99 e a confirmação.
- **Teste**: `test/shop_logic_test.dart` cobre o crescimento do sortimento da
  Vila (1 insígnia) e os itens finais do Porto (2 insígnias). Suíte completa
  **252 testes** verdes; `flutter analyze` limpo.
- **Pendência**: loja exclusiva da Liga precisa de NPC/mapa novo (extensão da F24-T4).

## F24 — T3: dinheiro no HUD e economia de treinadores (concluída)

- **O que fez**: `GameState.maxMoney = 999999` com `addMoney` limitando teto e
  piso; o load de save também corta valores acima do teto. O saldo `¥` passou a
  aparecer na pausa, no cabeçalho da MOCHILA e em cada slot do CONTINUAR
  (`SaveSlotInfo.money`). Ao vencer um treinador, o jogo mostra
  `Você recebeu ¥N!` antes das falas do NPC; a primeira insígnia de cada líder
  soma +¥500 e aparece na mensagem. O Campeão mantém o diálogo de final sem
  sobrescrever o `onDone`.
- **Teste**: teto/piso de dinheiro, save acima do teto limitado ao carregar e
  `money` persistido no slot. Suíte completa **250 testes** verdes;
  `flutter analyze` limpo.
- **Pendência**: SFX de moeda e flash no valor ficaram na F24-T5; sortimento
  progressivo na F24-T4.

## F24 — T2: itens de cura, status e revive (concluída)

- **O que fez**: `items.json` ganhou 11 itens — Hiper Poção (200), Poção Máxima
  (HP cheio), Restaurador Total (HP + status), Antídoto, Cura Paralisia,
  Despertar, Cura Queimadura, Cura Gelo, Restaurador (todos os status), Revive
  (metade do HP) e Revive Máximo (cheio). `Battle.useMedicine(idx, itemId)`
  interpreta `effect.kind` = `heal` (`amount`/`cureStatus`), `status`
  (`cures`/`curesAll`) e `revive` (`fraction`), consome o item só quando há
  efeito e passa o turno; `usePotion` virou atalho para ele. A MOCHILA da
  batalha passou a listar toda medicina possuída (não só poções) e o seletor de
  alvo aceita criaturas desmaiadas para revive. Vila vende Antídoto/Cura
  Paralisia; Porto vende Hiper Poção/Restaurador/Revive.
- **Teste**: novo `test/medicine_test.dart` com 7 casos (status certo/errado,
  revive metade/cheio, Poção Máxima, Hiper Poção, Restaurador Total e poção que
  não revive). Suíte completa **248 testes** verdes; `flutter analyze` limpo.
- **Pendência**: itens de campo (Repelente, Corda de Fuga, Doce Raro) ficaram na
  F24-T6; usar essas medicines fora da batalha fica para a F26 (menus/save).

## F24 — T1: múltiplos tipos de Esfera (concluída)

- **O que fez**: entraram `ball_great` (Grande Esfera, ¥600, `ballFactor` 8),
  `ball_ultra` (Ultra Esfera, ¥1200, fator 6) e `ball_master` (Esfera Mestra,
  fator 1 + `guaranteed`, não comprável). A Esfera básica ganhou `ballFactor`
  12 e `Battle.useBall([ballId])` usa o divisor do item na fórmula Gen 1
  (Mestra captura sempre), expõe `ballUsed` e consome o item correto. A loja da
  Vila passou a vender a Grande Esfera e a Loja Porto vende Grande + Ultra. Na
  batalha, a MOCHILA virou uma lista dinâmica (poções de cura + todas as
  esferas possuídas + VOLTAR) com janela de 4 linhas e cursor; `usePotion`
  aceita o item e usa o `amount` do JSON. A arte de arremesso escolhe
  `sphere_great`/`sphere_ultra`/`sphere_master`; `generate_battle_fx.py` ganhou
  as 3 paletas novas (22 imagens/203 sprites no atlas).
- **Teste**: `test/battle_engine_test.dart` cobre Mestra garantida e consumida,
  esfera especial aplicando fator/arte e poção usando o `amount` do item. Suíte
  completa **241 testes** verdes; `flutter analyze` limpo.
- **Pendência**: Esfera Mestra como recompensa de mapa fica na F24-T4;
  os ícones por esfera foram feitos na F20-T2.

## F20 — T0: auditoria de lacunas vs. Pokémon Red (documentação)

- **O que fez**: auditoria do catálogo (`items.json`, `shops.json`, `lib/`) contra
  o Pokémon Red. Confirmado que **dinheiro e loja já existem**: `GameState.money`
  (inicial 3000), recompensa por treinador
  (`nível × moneyBonus`), `giveMoney` em scripts, `ShopLogic` com comprar/vender,
  quantidade, falta de dinheiro, item-chave não vendável e venda pela metade, e
  `¥` exibido na loja (sem teto máximo explícito). Registrado o que faltava: só
  **uma Esfera** (`ball`, rate 255; resolvido na F24-T1), apenas 2 poções e 3 pedras (medicina resolvida na F24-T2), sem
  Revive/status, sem ícones por item (só
  `potion.png`/`ball.png` na mochila), sem saldo na pausa e sem SFX de moeda.
  Documentadas também as lacunas de **imagens** (tileset, retratos, ícones,
  fundo por clima, idle, objetos de mapa) e de **áudio/animações** (moeda, uso de
  item, insígnia, GPDex, reverb/camadas). Nada foi implementado nesta tarefa.
- **Teste**: só documentação; nenhuma mudança de código/asset. `PLANO_MESTRE.md`
  ganhou a seção **2.3** (tabela de lacunas), a Fase 20 foi ampliada e entraram
  as **Fases 24 (economia/lojas/Pokébolas), 25 (áudio/animações) e 26
  (menus/save)**; retrato atual e matriz de referência sincronizados (50
  espécies, 80 golpes, 22 mapas, 12 treinadores, 136 entradas/147 WAVs, 238
  testes).
- **Pendência**: nenhuma; próxima continua F20-T1 (tileset). F24/F25 ficam na
  fila após a arte.

## F19 — T5: Expansão de espécies, golpes e itens (concluída)

- **O que fez**: o catálogo passou de 22 para **50 espécies** (+28) e de 45
  para **80 golpes** (+35). Entraram linhas de inseto, psíquico, fantasma,
  lutador e veneno, novas linhas de voador/pedra/terra/gelo e cinco espécies
  isoladas. Foram adicionadas as TMs `tm09` (Ferroada), `tm10` (Onda Mental) e
  `tm11` (Golpe Marcial), com itens e entrada na loja `tm`; sprites e cries
  para todas as espécies; encontros nas Rotas 1–3, Rota Marítima, Caverna
  Costeira e tabelas raras. `tools/generate_audio.py` ganhou formas de áudio
  para bug/psychic/ghost/fighting/poison e `tools/generate_assets.py` recebeu as
  28 criaturas.
- **Teste**: novo `test/area19_t5_test.dart` cobre sprites/cries, efeitos dos
  golpes, TMs na loja e presença em encontros/evoluções; `content_t5_test`
  subiu para 50 espécies/80 golpes/11 TMs/18 itens; `rare_encounter_test`
  passou a aceitar 8+ espécies raras. Áudio em 136 entradas/147 WAVs
  (~6,94 MB, abaixo do limite de 7 MB). `flutter analyze` limpo;
  **238 testes** verdes.
- **Pendência**: nenhuma; FASE 19 concluída. Próxima é F20-T1 (tileset).

## F19 — T4: NPCs com scripts, itens escondidos e placas (concluída)

- **O que fez**: `tools/build_maps.py` passou a emitir objetos `item` (com
  `itemId`, `count`, `flag` e `script` opcional). Foram espalhados oito itens
  escondidos com flag única: Poção na casa e na vila, Esfera nas Rotas 1 e 3,
  Super Poção nas Rotas 2 e Marítima, Pedra da Folha na Caverna Costeira e
  TM03 no Fundo da Caverna. Entraram NPCs com scripts (`npc_menino` na Cidade
  Porto, `npc_cliente_porto` na Loja Porto, `npc_marujo` na Rota Marítima e
  `npc_minerador` na Caverna Costeira) e a placa `sign_deep` no Fundo da
  Caverna.
- **Teste**: novo `test/area19_t4_test.dart` cobre itens em tiles acessíveis,
  ids válidos, flags únicas, NPCs com scripts carregados e a placa com script.
  `flutter analyze` limpo; **234 testes** verdes.
- **Pendência**: nenhuma; próxima é F19-T5 (espécies, golpes e itens).

## F19 — T3: Cavernas, água (Surf) e puzzle simples (concluída)

- **O que fez**: a flag `surf` (ensinada pelo Pescador na Casa do Pescador)
  libera andar sobre a água e ativa encontros aquáticos; o jogador também passa
  a usar o sprite de Surf quando está sobre água. Entraram os mapas `sea_route`
  (Rota Marítima, chuva e encontros de água), `cave1` (Caverna Costeira, com
  encontros em toda a área) e `cave1_deep` (Fundo da Caverna), ligados por warps
  e por uma placa de pressão que abre a passagem com a flag `cave_open`.
  `tools/build_maps.py` agora emite objetos `trigger` (com `script`/`onceFlag`);
  no fundo da caverna o Explorador entrega uma `water_stone` uma única vez
  (flag `cave_reward`). Scripts novos: `sign_sea`, `sign_cave`, `cave_plate` e
  `cave_reward`; `npc_pescador` foi estendido para conceder Surf.
- **Teste**: novo `test/cave_surf_test.dart` cobre o helper de água/encontros,
  as conexões `town3`↔`sea_route`↔`cave1`↔`cave1_deep`, o bloqueio por
  `cave_open` e as recompensas únicas; `data_test` agora espera 22 mapas.
  `flutter analyze` limpo; **230 testes** verdes.
- **Pendência**: nenhuma; próxima é F19-T4 (NPCs com scripts, itens escondidos e
  placas).

## F19 — T2: Rota 3, Cidade Porto e interiores com portas visíveis (concluída)

- **O que fez**: novos mapas `route3` (liga a Cidade Brisa à Cidade Porto),
  `town3` (Cidade Porto) e dois interiores — `store` (Loja Porto) e
  `house_porto` (Casa do Pescador) —, com portal visível no prédio externo e no
  interior. `tools/build_maps.py` abriu a borda oeste de `town2` e montou os
  prédios (telhado/parede/porta), passagens e cenário. Também entraram o
  treinador `tino` (Pescador, sprite `trainer_class_sailor`), a loja `porto`
  (poções, esferas e Pedra da Água), os encontros `route3`/`rare_route3` e os
  scripts `npc_tino`, `npc_pescador`, `npc_marinheiro`, `sign_route3` e
  `sign_town3`.
- **Teste**: novo `test/area19_test.dart` cobre ligações, portas visíveis nos
  dois lados, warps simétricos, treinador/loja/encontros e scripts. `data_test`
  agora espera 19 mapas e `rare_encounter_test` inclui `rare_route3`.
  `flutter analyze` limpo; **225 testes** verdes.
- **Pendência**: nenhuma; próxima é F19-T4 (NPCs, itens escondidos e placas).

## F19 — T1: tile de escada dedicado (concluída)

- **O que fez**: novo tile `stairs` (índice 16 em `tiles.png`, que passou de 256
  para 272 px) com arte própria de degraus, animação `world_stairs` (3 frames) e
  helpers `stairsTile`/`stairsAt` em `world_game.dart`. `tools/build_maps.py`
  mapeia `X`→16 e usa escada em `(6,5)` no quarto e na casa, mantendo a porta
  externa da casa em `(3,6)`; o metadata do tileset agora é calculado por
  `len(TILE)` e o loader valida os tiles 0–16.
- **Teste**: `data_test` aceita tiles 0–16 e confere a escada nas duas salas (com
  a porta externa ainda em 7); `world_anim_test` cobre `stairsAt`;
  `fx_atlas_test` exige `world_stairs`. `flutter analyze` limpo; **222 testes**
  verdes; assets regenerados por `generate_assets.py`, `generate_battle_fx.py`
  e `build_maps.py`.
- **Pendência**: nenhuma; próxima é F19-T2 (mais rotas/cidades e interiores).

## F18 — T5: jingle de encontro e de criatura rara (concluída)

- **O que fez**: novo `jingle_rare` (arpejo de D maior mais longo, acorde final
  com brilho) e `EncounterKind.rare` com transição de 1,25 s e flash dourado.
  `encounterKindForWild(battleBg, rare: true)` devolve `rare`; `startWild` passa
  `rare: rareWild || legendary`, então encontros raros e lendários usam a
  fanfarra própria, enquanto o encontro comum continua em `jingle_encounter`.
- **Teste**: `encounter_transition_test` cobre `rare` (jingle/flash/duração
  distintos) e `audio_contract_test` exige `jingle_encounter` e `jingle_rare`.
  `flutter analyze` limpo; **221 testes** verdes; áudio em 108 entradas/119 WAVs
  (~6,80 MB).
- **Pendência**: nenhuma; próxima é F19-T1 (tile de escada dedicado).

## F18 — T4: SFX de UI completos (concluída)

- **O que fez**: `sfx_save` novo (confirmação ascendente + clique) e
  `sfx_cancel` virou descendente (900→620 Hz). Toda a UI passou a usar as cinco
  categorias: navegação → `sfx_cursor`, confirmar/A → `sfx_select`, voltar/B →
  `sfx_cancel`, inválido → `sfx_menu_error` e salvar → `sfx_save` (com erro
  usando `sfx_menu_error`). O som legado `sfx_move` deixou de ser usado na UI.
- **Teste**: `test/audio_contract_test.dart` exige os cinco ids no manifesto e
  confere que `lib/ui` referencia cada um e não usa mais `sfx_move`.
  `flutter analyze` limpo; **219 testes** verdes; áudio em 107 entradas/118 WAVs
  (~6,75 MB).
- **Pendência**: nenhuma; próxima é F18-T5 (jingle de encontro/raro).

## F18 — T3: mixagem, ducking e fade de área (concluída)

- **O que fez**: novo enum `MixGroup` (`bgm`/`jingle`/`sfx`/`cry`/`ambient`) com
  ganho fixo de loudness aplicado em toda reprodução: cry 1,08×, jingle 0,90×,
  SFX/BGM 1,00× e ambiência 0,35× (substitui a antiga `_ambientMix`). O ducking
  passou a usar o ganho do grupo de BGM no cálculo de profundidade/restauração.
  `playMap` agora faz **fade de área**: fade-out de um terço do fade antes de
  trocar de trilha e fade-in de 260 ms na nova; `playBgm` ganhou o parâmetro
  `crossfade` e `RpgGame._loadMap` passou a usar `playMap` (mesma trilha não
  reinicia).
- **Teste**: `test/audio_service_test.dart` cobre a ordem de loudness dos grupos
  (cry > SFX > jingle > ambiente), o fade-out/fade-in na troca de área, o no-op
  na mesma trilha e o `playBgm` comum sem fade-out. `flutter analyze` limpo;
  **218 testes** verdes.
- **Pendência**: nenhuma; próxima é F18-T4 (SFX de UI).

## F18 — T2: cries por espécie e estágio (concluída)

- **O que fez**: `tools/generate_audio.py` passou a montar cada cry com uma
  **forma por tipo** (`TYPE_FORMS`: onda, formante e ruído próprios para fogo,
  água, grama, elétrico, pedra, terra, normal, voador, gelo e dragão), além de
  uma **camada de formante** que ganha corpo nos estágios finais. O estágio é
  derivado da linha evolutiva (`evolution_stages`, profundidade 0–2) e inclina
  pitch (`1,06×/1,00×/0,94×`) e duração (`0,92×/1,00×/1,10×`); lendários sem
  linha soam como forma final. O manifesto de cada cry ganhou `stage` e `form`.
- **Teste**: novo caso em `test/audio_contract_test.dart` confere estágio/forma
  de todas as 22 espécies, exige ≥4 timbres distintos, cries byte a byte únicos
  e duração crescente por estágio em cada família. `flutter analyze` limpo;
  **215 testes** verdes; áudio em 106 entradas/117 WAVs (~6,74 MB).
- **Pendência**: nenhuma; próxima é F18-T3 (mixagem/loudness).

## F18 — T1: mais trilhas por área (concluída)

- **O que fez**: `tools/generate_audio.py` ganhou cinco trilhas novas —
  `bgm_city`, `bgm_forest`, `bgm_cave`, `bgm_league` e `bgm_legendary` —, cada
  uma com intro+loop, padrões/andamentos próprios e a mesma saída 22050 Hz mono
  8-bit; `bgm_route` e `bgm_battle` foram removidas e o script apaga os WAVs
  antigos. O manifesto passou a listar as novas entradas. `build_maps.py` mapeia
  as áreas (Vila/Cidade Brisa → cidade, Rota 1/Rota 2 → floresta, Liga/Elites →
  liga, Sala do Campeão → caverna), e a batalha selvagem usa `bgm_legendary`
  quando o inimigo tem `rarity == legendary`.
- **Teste**: `test/audio_contract_test.dart` exige os novos ids de BGM;
  `test/map_warps_test.dart` confere que todo mapa referencia uma trilha
  existente no manifesto (com asset presente). `flutter analyze` limpo;
  **214 testes** verdes; áudio em 106 entradas/117 WAVs (~6,73 MB, sob o teto de
  7 MB).
- **Pendência**: nenhuma; próxima é F18-T2 (cries por espécie/estágio).

## F17 — T5: ciclo dia/noite e clima afetando encontros (concluída)

- **O que fez**: novo `lib/game/world/day_cycle.dart` com fases amanhecer/dia/
  crepúsculo/noite (1 minuto real = 1 hora, começando 08:00), paleta de tinta
  por fase e multiplicadores de encontro. `GameController.tickPlayTime(dt)`
  acumula `state.playTimeSeconds`, chamado pelo `RpgGame.update`; o mundo pinta
  a fase sobre a cena e a checagem de encontro combina fase + clima (noite
  1,30×, crepúsculo 1,15×, amanhecer 1,10×; chuva 1,15×, neve 1,10×), com
  clamp em 0–255.
- **Teste**: `test/day_cycle_test.dart` cobre hora/fases nas fronteiras,
  multiplicadores, taxa clampada, alfa da paleta e acúmulo de tempo no
  controller. `flutter analyze` limpo; **213 testes** verdes.
- **Pendência**: FASE 17 concluída; próxima é F18-T1 (mais trilhas).

## F17 — T4: animações de mundo (concluída)

- **O que fez**: novo `lib/game/world/weather.dart` com `weatherForMap` (lê o
  campo `weather` do mapa e cai em chuva para biomas de água) e desenho
  determinístico de chuva/neve por `_time` (48 gotas / 36 flocos + tinta), sem
  timers ou aleatório. `tools/build_maps.py` exporta `weather` e marca Rota 1
  como neve e Rota 2 como chuva; portas mostram o frame aberto quando o jogador
  está sobre o tile e a água continua em `world_water`/`world_coast`.
  Escadas dedicadas ficam para F19-T1 (hoje usam porta/warp).
- **Teste**: `test/weather_test.dart` cobre clima explícito e fallback por
  bioma, contagem de partículas, fase/posição determinística dentro da área e
  `drawWeather` sem exceção. `flutter analyze` limpo; **208 testes** verdes.
- **Pendência**: nenhuma; próxima é F17-T5 (clima/ciclo dia-noite).

## F17 — T3: status/atributo/recall/send-out refinadas (concluída)

- **O que fez**: novo `lib/ui/battle/status_fx.dart` com `statusFxFor` (sprite,
  cor, contagem e movimento por condição) e `StatusFxPainter` — veneno sobe,
  queimadura vira brasas, paralisia faisca, sono orbita e gelo cai — usado na
  aplicação, no tick e no bloqueio de status (com flash/tint/zoom curtos).
  `StatFxPainter` ganhou segunda onda de setas + anel de pulso, e a animação
  passou a `FxTimings.statChange` (24) com flash/zoom. Recall agora desenha
  `RecallFxPainter` (feixe vermelho encolhendo + faíscas convergindo) e fecha
  com burst; o envio usa `SpawnFxPainter` (anel + faíscas) durante a
  materialização, com zoom de câmera.
- **Teste**: `test/status_fx_test.dart` confere perfil único/sprite válido por
  status, movimentos coerentes e que status/recall/spawn/stat desenham sem
  exceção. `flutter analyze` limpo; **203 testes** verdes.
- **Pendência**: nenhuma; próxima é F17-T4 (animações de mundo).

## F17 — T2: golpes com câmera e mais frames (concluída)

- **O que fez**: `FxLayerController` ganhou `zoom(amount, frames)` e
  `pan(dx, dy, frames)`, com getters `cameraScale`/`cameraOffset`; o `FxLayer`
  aplica a escala centralizada e soma o deslocamento ao shake em pixels de tela.
  `BattleOverlay` dispara a câmera no frame de impacto (`anim.impactAt`) de cada
  golpe: zoom proporcional à força (maior em golpes fortes) e pan/parallax na
  direção do alvo; golpes em si mesmo só aproximam. As animações de
  `move_anims.json` foram alongadas em ~25% (23–69 frames), reescalando os
  átomos com tempo explícito para manter o mesmo ritmo relativo.
- **Teste**: `test/fx_camera_test.dart` cobre zoom no meio/fim, pan com
  ease-out/expiração, multiplicação de zooms simultâneos e convivência com o
  shake. `flutter analyze` limpo; **199 testes** verdes.
- **Pendência**: nenhuma; próxima é F17-T3 (animações de status/recall).

## F17 — T1: transições de batalha por contexto (concluída)

- **O que fez**: novo `lib/game/encounter_transition.dart` classifica o encontro
  pelo bioma do mapa (grama, água, caverna, ginásio) ou pelo tipo de treinador
  (comum, rival, líder, Elite, Campeão), definindo jingle, duração, paleta de
  flash em 4 fases e aviso `sfx_alert`. `RpgGame.startEncounter` agora recebe o
  `EncounterKind`, toca jingle + cry (espécie) e desenha a paleta do contexto.
  `GameController` aplica a mesma transição em `startTrainer` e `runBattle`
  (Liga/scripts), usando o cry da criatura inicial do treinador.
- **Teste**: `test/encounter_transition_test.dart` cobre contexto por
  bioma/treinador, jingle e flash de 4 fases para todos os tipos, durações
  crescentes e cores distintas. `flutter analyze` limpo; **195 testes** verdes.
- **Pendência**: nenhuma; próxima é F17-T2 (golpes com câmera e mais frames).

## F14 — T4: barra "VS treinador" (concluída)

- **O que fez**: novo `TrainerVsBar` (`lib/ui/battle/trainer_vs.dart`) exibe um
  painel `HudBox` com "VS" e o nome do treinador (`Battle.trainerName`) ao lado
  de um sprite ampliado de 80×80 sem suavização. O `BattleOverlay` reutiliza a
  animação de entrada/saída do treinador (`trainerSlide`/`trainerExit` com
  `FrameClock`) e agora revela o painel e o sprite juntos, mantendo-os durante
  as mensagens até o `sendOut`.
- **Teste**: `test/trainer_vs_test.dart` confere sprite 80×80, painel `HudBox`
  e os dois `PixelText` (VS + nome), além de revelação/deslocamento zero sem
  exceção. `flutter analyze` limpo; **190 testes** verdes.
- **Pendência**: nenhuma; próxima é F17-T1 (transições de batalha por contexto).

## F14 — T3: moldura/parallax e ambiente por contexto (concluída)

- **O que fez**: `BattleViewport` ganhou `_BattleAtmosphere`, uma camada com
  `FrameClock`/`Ticker` (sem timers) que desenha moldura de cantos e partículas
  à deriva com cor por tema. O áudio passou a gerar 4 loops ambientes de 1,5 s
  (grama, água, caverna, ginásio) em 22050 Hz/8-bit; `AudioService.playAmbient`
  usa um canal reservado (voz 6), mix baixo, é idempotente e não é roubado por
  SFX. `BattleOverlay` inicia/para o ambiente conforme `battleBg`.
- **Teste**: ambiente toca em loop no canal reservado e para; contrato de áudio
  aceita `amb_*` em 22050/8-bit; total 6,91 MB (teto 7 MB); viewport sem
  overflow nos 3 tamanhos. `flutter analyze` limpo; **188 testes** verdes.
- **Pendência**: nenhuma; próxima é F14-T4 (tela "VS treinador").

## F14 — T2: fundo de batalha por contexto (concluída)

- **O que fez**: `tools/generate_assets.py` passou a gerar 4 fundos (grama,
  água, caverna, ginásio) com paletas/detalhes por tema. O `build_maps.py`
  grava `battleBg` em cada mapa; `MapDef`/loader expõem o valor, `Battle`
  carrega o contexto e `BattleViewport`/`BattleOverlay` usam o asset no
  full-bleed e na cena 160×144, com fallback para grama. Rota 2 = água,
  ginásio/Liga = ginásio, Elite 4/Campeão = caverna.
- **Teste**: todo mapa tem `battleBg` válido e asset existente; `battleBgAsset`
  cobre os 4 temas e faz fallback; batalha carrega o contexto. `flutter
  analyze` limpo; **187 testes** verdes.
- **Pendência**: nenhuma; próxima é F14-T3 (moldura/parallax e ambiente).

## F15 — T4: variante rara "brilho" com paleta e SFX (concluída)

- **O que fez**: `PixelImage` ganhou `shiny`, aplicando rotação de matiz (140°)
  em runtime sem PNG extra; batalha, time/resumo e boxes do PC mostram a paleta
  alternativa. `BattleEvent.shiny` dispara o novo `sfx_shiny` (arpejo
  cristalino) e um flash curto antes de "CRIATURA BRILHANTE!". A flag `shiny`
  já persistia no save e agora tem teste.
- **Teste**: shiny sobrevive ao save; `PixelImage` só filtra quando shiny;
  intro emite evento + mensagem e `sendOut` carrega `shiny`. Áudio em 99
  entradas/106 WAVs (~6,78 MB); `flutter analyze` limpo; **184 testes** verdes.
- **Pendência**: nenhuma; próxima é F14-T2 (fundo por bioma).

## F16 — T4/T5: final real, Hall da Fama e pós-jogo (concluída)

- **O que fez**: o final deixou de disparar com 2 insígnias e agora acontece só
  ao vencer o `champion` (`finishLeague`, idempotente por `ending`). Ele grava a
  flag `champion`, um Hall da Fama com nome/data/tempo/insígnias e a equipe com
  espécie/nível, e abre Hall + créditos. `EndingOverlay` lê o formato novo e o
  legado (lista de ids); os créditos mostram Campeão e data. O script
  `npc_champion` ganhou revanche opcional. Saves antigos com `champion` seguem
  carregando e com raros/lendário liberados.
- **Teste**: `finishLeague` idempotente e Hall rico; save antigo com
  `champion`/Hall legado carrega e libera raros; script do Campeão tem batalha
  inicial + revanche. `flutter analyze` limpo; **181 testes** verdes.
- **Pendência**: nenhuma nesta frente; próxima é F15-T4 (brilho).

## F16 — T2/T3: mapa da Liga, portão e sala do Campeão (concluída)

- **O que fez**: `tools/build_maps.py` ganhou `league_room` e os mapas
  `league_gate`, `league_elite1..4` e `champion_room` (portas ao sul/norte,
  warps bidirecionais, atendente de cura com `league_heal`). A Cidade Brisa
  ganhou saída norte para o portão. O guarda da Liga roda `league_gate`:
  `ifBadge` 2 → `league_open`; as portas para a Elite 1 exigem a flag, com texto
  de bloqueio. Mapas regenerados pelo script (15 no total).
- **Teste**: `test/map_warps_test.dart` percorre todos os warps (destino válido,
  não sólido e retorno) e confere a cadeia da Liga; `data_test` atualizado para
  15 mapas; `flutter analyze` limpo; **178 testes** verdes.
- **Pendência**: resolvida em F16-T4/T5 (final agora exige o Campeão).

## F16 — T1: estrutura da Liga em dados (concluída)

- **O que fez**: adicionou `elite1`–`elite4` e `champion` em `trainers.json`
  (níveis 16–24 e 26–28, acima do `lider2`) com sprites `trainer_elite` e
  `trainer_champion` existentes. Criou scripts `npc_elite1..4`, `npc_champion`,
  `league_gate` e `league_heal`. Novo comando `ifBadge` no `ScriptEngine` e
  `ScriptHost.badgeCount`; o portão exige 2 insígnias. `_battleBgm` e
  `_victoryJingle` usam a trilha de líder para `elite*`/`champion` (sem áudio
  novo, dentro do teto).
- **Teste**: `test/league_data_test.dart` (times, espécies, golpes, scripts,
  portão) + `test/script_engine_test.dart` (ifBadge); `flutter analyze` limpo;
  **175 testes** verdes.
- **Pendência**: mapa/salas/warps e portão físico (F16-T2/T3).

## F15 — T2: encontros por raridade e insígnias (concluída)

- **O que fez**: `EncounterTable` ganhou `requiresBadges` (mínimo de insígnias)
  além de `requiresFlag`, com `unlockedBy(flags, {badges})` e `totalWeight`.
  Slots sem `weight` usam `Rarity.baseWeight` (comum 50 → lendário 1). O loader
  valida espécie, níveis, peso > 0, soma > 0 e faixa 0–8 de insígnias.
  `GameState.badgeCount` (popcount) alimenta o sorteio em `world_game`, e
  `startWild` marca `rareWild` também para tabelas por insígnia. `rare_route1/2`
  exigem 2 insígnias + `champion`.
- **Teste**: `test/rare_encounter_test.dart` (bloqueio/liberação por insígnias,
  soma de pesos, espécies, pesos por raridade); `flutter analyze` limpo;
  **170 testes** verdes.
- **Pendência**: insígnias finais e portão da Liga ficam na F16.

## F14 — T1: viewport de batalha imersivo (concluída)

- **O que fez**: extraiu o layout/escala para `lib/ui/battle/battle_viewport.dart`
  (`BattleViewport`), com `battle_bg` em `BoxFit.cover` cobrindo a área e a cena
  160×144 centralizada em `FittedBox` (`BoxFit.contain`, pixels nítidos).
  `BattleOverlay` passou a usá-lo e `main.dart` deixou de forçar `AspectRatio`
  durante a batalha, liberando a área disponível em retrato/paisagem. Controles
  continuam no deck/colunas, sem sobrepor a cena.
- **Teste**: `test/battle_viewport_test.dart` em 360×800, 800×360 e 1280×720
  sem overflow; `flutter analyze` limpo; **167 testes** verdes.
- **Pendência**: conferir visual em aparelho real; fundo por bioma (F14-T2).

## T0 — Linha de base e sincronia de documentação (concluída)

- **O que fez**: confirmou a base verde (analyze limpo, 164 testes, áudio 98
  entradas/105 WAVs/6,76 MB) e corrigiu contradições: `PROMPT_APK.md` agora usa
  P=START/Shift=SELECT/Enter=A e 164 testes; `PLANO_MESTRE.md` reflete F15-T0/T1/
  T3/T5, dívida do `main.dart` resolvida e líder padronizado como **Maré**;
  `README.md` e `AUDIT` com 98 entradas/105 WAVs/164 testes; seção F13 do
  `PROGRESS.md` preenchida; `MANUAL_TEST.md` ganhou controles, 3 slots, raro e
  final.
- **Teste**: `dart format .`, `flutter analyze` limpo, `flutter test` → **164
  verdes**.
- **Pendência**: próxima tarefa = F14-T1 (viewport imersivo).

## F13 — Correções críticas de jogabilidade (concluída)

- **T1 — porta/escada:** quarto (`home_up`) e casa (`home`) usam porta (`D`) em
  `(6,5)` com warps simétricos; `tools/build_maps.py` é a fonte e os mapas foram
  regenerados. `test/data_test.dart` verde.
- **T2 — START/SELECT:** `Btn` ganhou `start`/`select`; widget `StartSelect` no
  toque (retrato/paisagem); teclado `P` = START, `Shift` = SELECT (Enter/Z/Espaço
  continuam A). START abre a pausa; SELECT alterna o som. `test/input_test.dart`.
- **T3 — encontro audível:** `jingle_encounter` + cry + flash antes da BGM;
  `RpgGame.startEncounter` congela o jogador e `encounterPending` evita duplicata.
- **T4 — layout responsivo:** deck limitado a `min(30%, 260 px)` no retrato e tela
  10:9 sem overflow; `StartSelect` em `FittedBox`. `test/touch_controls_test.dart`.
- **T5 — 3 slots de save:** CONTINUAR lista nome/tempo/insígnias; A carrega, B
  cancela, slot vazio dá erro; `VolumeRow` com `Expanded`. `test/title_slot_test.dart`.

Plano completo em `docs/PLANO_MESTRE.md`; prompt de APK em `docs/PROMPT_APK.md`.

## F15 — T3: lendário pós-campeão (concluída)

- **O que fez**: nova espécie **Dracoluz** (`dragon/electric`, raridade
  `legendary`, 2,4 m, stats altos) com sprites frente/costas gerados por
  `tools/generate_assets.py` e cry próprio. Entra apenas em `rare_route2`, com
  peso baixo, e a tabela exige a flag `champion`.
- **Teste**: `test/rare_encounter_test.dart` cobre raridade lendária e presença
  só na tabela rara; áudio em 98 entradas; `flutter analyze` limpo;
  **164 testes** verdes.
- **Pendência**: shiny/variante rara (F15-T4) e aviso sonoro exclusivo (F18-T2).

## F15 — T5: aviso "CRIATURA RARA!" (concluída)

- **O que fez**: `Battle.rareWild` adiciona a mensagem "CRIATURA RARA!" antes do
  texto de entrada do selvagem; `controller.startWild` marca a batalha como rara
  quando a tabela forçada tem `requiresFlag`. O cry da espécie continua no envio.
- **Teste**: `test/battle_intro_test.dart` verifica aviso e envio; `flutter
  analyze` limpo; **163 testes** verdes.
- **Pendência**: SFX/cry exclusivo de raro (F18-T2).

## F15 — T1: raridade por espécie (concluída)

- **O que fez**: novo enum `Rarity` (`common/uncommon/rare/legendary`) em
  `Species`, com `isRare`; o loader valida o campo. `species.json` marca
  7 comuns (iniciais), 7 incomuns (formas intermediárias) e 7 raras (formas
  finais).
- **Teste**: `test/rare_encounter_test.dart` cobre raridade válida e formas
  finais raras; `flutter analyze` limpo; **162 testes** verdes.
- **Pendência**: usar a raridade nas tabelas/UI e criar lendários (F15-T2/T3/T5).

## F15 — T0: encontros raros liberados após o campeão (concluída)

- **O que fez**: `EncounterTable` ganhou `requiresFlag` + `unlockedBy`; `MapDef`
  ganhou `rareEncounterId`; `tools/build_maps.py` emite o campo nas rotas;
  `encounters.json` tem `rare_route1`/`rare_route2` com formas evoluídas e
  `requiresFlag: "champion"`. `world_game` rola o raro antes do encontro normal;
  `controller.startWild` aceita `tableId`.
- **Teste**: `test/rare_encounter_test.dart` (raros bloqueados sem `champion`);
  `flutter analyze` limpo; **161 testes** verdes.
- **Pendência**: aviso visual "Criatura rara!" e raridade por espécie (F15-T1/T5).

## F14 — T0: fundo de batalha full-bleed (concluída)

- **O que fez**: quando há batalha, `lib/main.dart` desenha `battle_bg.png` em
  `BoxFit.cover` atrás do viewport 160×144, cobrindo a moldura preta em retrato
  e paisagem. Controles de toque permanecem ativos.
- **Teste**: `flutter analyze` limpo; **161 testes** verdes.
- **Pendência**: viewport imersivo real (F14-T1), separando o frame do HUD.

## F13 — T2: START/SELECT no toque e no teclado (concluída)

- **O que fez**: `Btn` ganhou `start` e `select` sem afetar direções; novo widget
  `StartSelect` (pílulas SELECT/START) aparece no deck retrato e na coluna
  paisagem, com `FittedBox` para não estourar. Teclado: `P` = START e `Shift` =
  SELECT (mantidos Z/Espaço = A, X/Esc = B). START abre a pausa; SELECT alterna
  o som. README de controles atualizado.
- **Teste**: `test/input_test.dart` (3 testes) + `flutter analyze` limpo;
  **155 testes** verdes.
- **Pendência**: validar toque em aparelho real.

## F13 — T5: seleção visual de 3 slots de save (concluída)

- **O que fez**: CONTINUAR no título agora abre a lista dos 3 slots com nome,
  tempo de jogo e insígnias (`SaveSlotInfo`); A carrega o slot, B cancela e slot
  vazio dispara erro. `VolumeRow` usa `Expanded` no rótulo para não estourar com
  fontes largas.
- **Teste**: `test/title_slot_test.dart` (abre, mostra 1 save + 2 vazios, B
  volta); `flutter analyze` limpo; **158 testes** verdes.
- **Pendência**: opção de apagar slot com confirmação (fica para a F21).

## F13 — T4: layout responsivo sem overflow (concluída)

- **O que fez**: no retrato, o deck de controles agora fica limitado a
  `min(30% da tela, 260 px)` e a tela 10:9 ocupa o restante, eliminando overflow;
  `StartSelect` é envolvido em `FittedBox` no retrato e na paisagem.
- **Teste**: `test/touch_controls_test.dart` (START/SELECT e tela estreita);
  `flutter analyze` limpo; **157 testes** verdes.
- **Pendência**: conferir visualmente em aparelho real.

## F13 — T3: transição e áudio de encontro (concluída)

- **O que fez**: novo `jingle_encounter` (gerado por `tools/generate_audio.py`,
  manifesto com 97 entradas); `RpgGame.startEncounter` congela o jogador, toca
  jingle + cry, pisca a tela (~0,85 s) e só então inicia a batalha.
  `controller.startWild` usa `encounterPending` para não duplicar encontros.
- **Teste**: `flutter analyze` limpo; testes de áudio verdes; áudio < 7 MB.
- **Pendência**: validar volume/tempo em aparelho real.

## F13 — T1: porta/escada visível entre quarto e casa (concluída)
- **O que fez**: o quarto usava `=` (cerca, sólida) como saída em `(6,5)` e a casa
  tinha a "escada" em piso comum em `(6,2)`, então o jogador começava no quarto e
  não descia. `tools/build_maps.py` passou a usar porta (`D`) em `(6,5)` nas duas
  salas, com warps simétricos `home_up(6,5)↔home(6,5)`; mapas regenerados.
- **Teste**: `flutter test test/data_test.dart` → 10 verdes; mapas reprodutíveis.
- **Pendência**: trocar a porta por um tile de escada dedicado (F19-T1).

## F12 — T7: início de duas salas, rival e SFX por tipo (concluída)

- **O que fez**: novo mapa `home_up` (quarto) ligado por escada ao andar de
  baixo; novo jogo começa no quarto e o roteiro leva à mãe, ao laboratório e ao
  rival Davi, que também está no laboratório e comenta a escolha do inicial.
  Nove SFX de tipo (`electric`, `rock`, `ground`, `flying`, `psychic`, `bug`,
  `ghost`, `dragon`, `fighting`) gerados em `tools/generate_audio.py`; os 23
  golpes novos de T5 foram reauditados em `move_anims.json` para usar
  projétil/impacto/som coerentes. Layout mobile ganhou área de controle
  dedicada e modo imersivo (sem barras de sistema) para a batalha usar a tela.
- **Teste**: `flutter analyze` limpo; `flutter test` com **152 testes** verdes;
  áudio em 6,7 MB / 96 entradas / 103 WAVs; mapas em 9.
- **Pendência**: validação visual no celular após instalar o novo APK.

## F12 — T6: final, plataformas, CI e documentação (concluída)

- **O que fez**: Hall da Fama e créditos após as duas insígnias
  (`lib/ui/ending_overlay.dart`, `openEnding`/`showCredits`/`closeEnding`),
  insígnias dos líderes Rocha e Maré, BGM de líder para ambos; pastas
  `linux/` e `windows/` versionadas (janela 800×720); workflow
  `.github/workflows/ci.yml` (format, analyze, test); README, manual e
  auditoria de áudio atualizados (21 espécies, 45 golpes, 87 sons/6,6 MB).
- **Teste**: `test/ending_test.dart`; 152 testes verdes; `flutter analyze`
  limpo; `dart format` sem alterações.
- **Pendência**: builds de desktop/Android não executados neste ambiente.

## F12 — T5: conteúdo, Rotas 2 e ginásio (concluída)

- **O que fez**: 21 espécies (7 linhas com terceira evolução), 45 golpes
  todos com animação própria, 8 TMs compráveis e ensináveis pelo menu
  (substituindo golpe quando o time está cheio), Rota 2, Cidade Brisa e
  Ginásio Brisa com dois líderes, treinadores eventuais, encontros e scripts.
  Sprites e cries novos gerados por `tools/`.
- **Teste**: `test/content_t5_test.dart` e `test/tm_logic_test.dart`;
  151 testes verdes; `flutter analyze` limpo; áudio em 6,6 MB.
- **Pendência**: nenhuma; segue T6 (final, plataformas, CI e documentação).

## F12 — T4: fade real e warps por frames (concluída)

- **O que fez**: `lib/ui/fx/fade.dart` com `FadeTimeline` no `FrameClock`
  (12 frames em `FxTimings.fadeOut/fadeIn`), aplicado ao desenho do mundo e
  usado por warps e comandos `fadeOut`/`fadeIn` dos scripts via
  `GameController.fade`. `battleAnimations:false` torna o comando instantâneo.
- **Teste**: `test/fade_timeline_test.dart` (duração exata, skip, cancel,
  duração zero); `flutter analyze` limpo.
- **Pendência**: nenhuma; segue T5 (conteúdo).

## F12 — T3: PC de armazenamento (concluída)

- **O que fez**: `lib/game/pc_logic.dart` com depositar/retirar/trocar caixa/
  soltar e as regras (última criatura, última saudável, time máx. 6, caixa
  cheia avança para a próxima com espaço, giro 1–12). `lib/ui/pc_overlay.dart`
  com menu, listas roláveis, confirmação dupla ao soltar e toque. NPC PC no
  Centro de Cura (gerado por `tools/build_maps.py`), overlay no `main.dart` e
  `openPc`/`closePc` no controller. Tudo persiste no save atual.
- **Teste**: `test/pc_logic_test.dart` (8 testes de regras, limites e
  persistência); `flutter analyze` limpo.
- **Pendência**: nenhuma; segue T4 (fade).

## F12 — T2: GPDex e dexCaught (concluída)

- **O que fez**: `GameState.dexCaught` (alias persistido de `dexOwned`) e
  `registerCaught`; migração deriva capturados de time/caixas quando o save
  não tem o campo; batalhas de treinador marcam vistos e evoluções/capturas
  marcam capturados. `lib/game/dex_logic.dart` (ordem/estados/contadores) e
  `lib/ui/dex_overlay.dart` (lista 001…N, ficha, cry, toque). Acesso no menu
  de pausa (GPDEX) e NPC Ajudante na vila (role `dex`).
- **Teste**: `test/dex_logic_test.dart` (ordenação, visto × capturado,
  contadores) + migração v1 existente; `flutter analyze` limpo.
- **Pendência**: nenhuma; segue T3 (PC).

## F12 — T1: loja funcional (concluída)

- **O que fez**: `lib/game/shop_logic.dart` com compra/venda puros (falta de
  dinheiro, teto de 99, item-chave não vendável, venda pela metade);
  `lib/ui/shop_overlay.dart` com COMPRAR/VENDER/SAIR, lista, quantidade
  (↑↓ ±1, ←→ ±10), confirmação e mensagem. `openShop`/`closeShop` no
  controller, overlay registrado no `main.dart`, NPC lojista na vila
  (gerado por `tools/build_maps.py`) e `shops.json` com Super Poção.
- **Teste**: `test/shop_logic_test.dart` (6 testes de lógica + smoke de
  widget); `flutter analyze` limpo.
- **Pendência**: nenhuma; segue T2 (GPDex).

## F12 — T0: linha de base verde (concluída)

- **O que fez**: conferiu o repositório limpo no commit `melhorando`; rodou
  `flutter pub get`, `dart format .`, `flutter analyze` e `flutter test` antes
  de qualquer mudança. Nenhum arquivo truncado ou JSON inválido encontrado.
- **Teste**: `dart format .` sem mudanças; `flutter analyze` com
  **No issues found**; `flutter test` com **121 testes** verdes.
- **Pendência**: nenhuma; segue T1 (loja).

## F11 — T7: peso e emenda do áudio (concluída)

- **O que fez**: SFX/cries a 16 kHz 16-bit; BGM WAV 22050 mono 8-bit
  (**6,30 MB** no total, meta ≤7 MB). OGG não aplicável: audioplayers no
  Windows (Media Foundation) não garante OGG; manifesto ganhou
  formato/rate/bits; `docs/MANUAL_TEST.md` com 25 linhas.
- **Teste**: `audio_contract_test` valida taxas/canais/bits e teto de 7 MB;
  `flutter analyze` limpo; **121 testes** passando.
- **Pendência**: sem dispositivo; emenda/ducking não ouvidos em tela.

## F11 — T6: mundo animado restante (concluída)

- **O que fez**: água vira `world_coast` perto da terra; luz da torre no canto
  do telhado (`world_tower`); PC liga/desliga nas prateleiras (`world_pc` a
  2 FPS); sequência da máquina de cura no Centro (6 esferas + `jingle_heal` +
  coração da enfermeira), tudo derivado de `_time`.
- **Teste**: `test/world_anim_test.dart` cobre costa, torre, PC e esferas;
  `flutter analyze` limpo; **119 testes** passando.
- **Pendência**: sem dispositivo; sequência visual não inspecionada em tela.

## F11 — T5: transição de entrada reage à força do inimigo (concluída)

- **O que fez**: eixo `enemyStronger` em `wipeStyleFor` cria `wildStrong` e
  `trainerStrong` (12 faixas + segunda passada); rival/líder mantêm os estilos;
  durações `introWipeStrong`/`introFlashStrong` em `FxTimings`.
- **Teste**: matriz contexto × força e widget de transição forte;
  `flutter analyze` limpo; **114 testes** passando.
- **Pendência**: nenhuma; segue T6.

## F11 — T4: ducking de BGM em cry/crítico/desmaio/esfera (concluída)

- **O que fez**: ducking curto (50% por 10 frames) em cry, `sfx_crit`,
  `sfx_faint` e `sfx_ball_break`; restaura o volume do slider e usa geração
  para não acumular em sons seguidos.
- **Teste**: FakeAudioBackend cobre disparo, restauração, cries seguidos e
  mute; `flutter analyze` limpo; **111 testes** passando.
- **Pendência**: nenhuma; segue T5.

## F11 — T3: fidelidade de dano (concluída)

- **O que fez**: teto 997 e piso 1; efetividade por tipo do defensor com floor
  em cada passo (`Battle.applyTypeMultipliers`); testes de limite ±6, fuga de
  treinador e reset de estágios na troca.
- **Teste**: `flutter analyze` limpo; **107 testes** passando.
- **Pendência**: nenhuma; segue T4.

## F11 — T2: animação própria por golpe (concluída)

- **O que fez**: `move_anims.json` com 22 assinaturas únicas e intenção do Red
  (avanço linear, varrida, darken na mordida, multi-acerto, anéis, projéteis,
  invert no gelo).
- **Teste**: contrato de assinatura, ≥1 átomo além de sfx, sprites/sfx e
  intenção; `flutter analyze` limpo; **101 testes** passando.
- **Pendência**: avanço do atacante aproximado por caminho linear; segue T3.

## F11 — T1: prova e documentação do que já foi feito (concluída)

- **O que fez**: testes de desempate de Velocidade (RNG alternado, 50/50), de
  `resolveForget(i)`/`-1`/fila de dois, de nível 100 travando XP e de
  participante fora de campo esquecendo o mais fraco sem prompt. Corrigida a
  ordem do Red com `EvKind.evolve`: subiu → levelUp/jingle → prompt de golpe.
- **Teste**: `dart format .`, `flutter analyze` limpo; `flutter test` com
  **98 testes** passando.
- **Pendência**: nenhuma nesta tarefa; segue T2.

## F10 — Transições por contexto, mundo animado e HUD (concluída)

### O que foi feito

- **Transições por contexto**: `BattleWipeStyle` escolhe 4 varreduras de
  entrada — selvagem (faixas horizontais), treinador (colunas verticais),
  rival (diagonais) e líder (íris) — a partir de `isTrainer`/`trainerSprite`.
  A lógica ficou em `wipeStyleFor`, testável fora da UI.
- **Mundo animado**: o mundo passou a desenhar `world_anim` para água, grama
  alta, flor, árvore, porta e máquina de cura, com frames a 4–8 FPS derivados
  de `_time`. Personagens usam `world_chars` (3 frames por direção) com
  fallback para os sprites antigos.
- **"!" de treinador com caminhada**: ao ser visto, o treinador mostra "!" e
  anda tile a tile até ficar adjacente ao jogador, então inicia a batalha.
  O jogador fica travado durante a caçada (timeout de 3 s).
- **HUD fiel**: caixas 9-slice com `hud_box_*`, barras de HP/EXP com
  `hud_hp_*`/`hud_exp_*`, ícones de status `hud_status_*`, cursor
  `hud_cursor_*` e seta `hud_arrow_down_*`; textos do HUD usam a fonte bitmap
  `pixel_font.json` (`PixelText`).
- **Diálogo**: quebra em até 2 linhas e ▼ piscando a cada 30 frames
  (`_Blink`, dirigido pelo `FrameClock`, sem `Timer`/`DateTime.now`).
  O menu de batalha, a equipe e as caixas de informação usam o novo HUD.

### Decisões

- O atlas é carregado no `onLoad` do mundo e no boot; `PixelFont` tem fallback
  para `Gb.text` caso o JSON não esteja carregado (testes isolados).
- A fonte 5x7 só tem maiúsculas; acentos são dobrados para a letra-base no HUD.
- A caminhada do treinador reutiliza a interpolação dos `_Actor` existentes e
  não bloqueia o jogador por tempo indeterminado (timeout de 3 s).

### Verificação

- `dart format .`, `flutter analyze`: **No issues found**.
- `flutter test`: **91 testes passando** (84 da F9 + 2 de HUD/fonte + 1 de
  estilo + 4 de transição por contexto).
- Testes novos: `wipeStyleFor`, carga/medida da fonte, desenho de
  `HudBox`/`HudBar`/`PixelText` e as quatro transições de batalha.

### Pendências

- Fase 3: desempate de velocidade, UI de "esquecer qual golpe?" e confirmação
  ao atingir nível 100.

## F9 — Áudio: volume na UI e BGM com intro+loop (concluída)

### O que foi feito

- **Menu de volume**: título e pausa ganharam itens **MÚSICA** e **EFEITOS**
  com barras de 8 passos no estilo Game Boy (`VolumeRow` em `gb.dart`).
  Esquerda/direita ajustam em tempo real; `A` sobe um passo. O SOM geral
  continua como alternância separada.
- **Persistência**: `GameController.setBgmVolume/setSfxVolume/setMasterVolume`
  atualizam `state.options` e o `AudioService` (que grava em
  `SharedPreferences`). `newGame()` preserva os volumes escolhidos no título.
- **Intro + loop**: o backend `AudioplayersBackend` agora usa dois players
  (`_bgmIntro` e `_bgmLoop`). O loop é pré-carregado enquanto a introdução toca
  e retoma sem reabrir o asset, evitando o gap de carga na emenda.
- **Trilhas divididas**: 7 BGMs longas (título, mundo, rota, centro e as três
  de batalha selvagem/treinador/líder) são geradas como
  `*_intro.wav` + `*_loop.wav`. A intro é a cauda da própria faixa com
  fade-in curto; o loop é a faixa inteira, preservando a emenda original.
  Vitórias continuam em arquivo único.
- **Contrato de áudio**: teste novo valida que todo asset/intro do manifesto
  existe em `assets/audio`, que não há WAVs órfãos, que golpes só usam SFX
  existentes e que os ids de BGM esperados estão presentes.

### Decisões

- O manifesto usa `asset` = arquivo de loop e `intro` = arquivo de entrada;
  o campo `intro` já existia no modelo/backend, então saves e ids não mudaram.
- A escolha de 1,2 s de intro mantém o clique de entrada baixo sem alongar
  demais o começo da trilha. O fade de 30 ms evita estalo no primeiro sample.
- No título (sem save), os volumes ficam no estado corrente do controller e
  são copiados para o novo jogo; ao continuar, valem os do save.

### Verificação

- `dart format .`, `flutter analyze`: **No issues found**.
- `flutter test`: **84 testes passando** (79 da F8 + 1 de intro + 4 de
  contrato de áudio).
- `python3 tools/generate_audio.py`: 79 WAVs (72 entradas, 7 pares
  intro/loop) e manifesto com 72 entradas.

### Pendências

- Emenda audível em dispositivo real ainda não verificada (sem Java/Android
  neste ambiente); validada por contrato e pela estrutura de dois players.

## F8 — Mecânica Gen 1 e estabilização (concluída)

### O que foi feito

- **Crítico Gen 1 corrigido**: o golpe de crítico alto usa
  `min(255, (Velocidade-base ~/ 2) * 8)`; o crítico normal usa `base ~/ 2`.
  O cálculo virou `Battle.critThreshold`, testável de forma pura.
- **Stat exp Gen 1 corrigida**: bônus agora é
  `floor(ceil(sqrt(EV)) / 4)` (`Creature.statExpBonus`), com EVs persistidos
  em 0–65535 e clamp na carga de saves antigos.
- **Esfera em batalha de treinador**: gasta a Esfera e emite
  `ballThrow` + novo `ballBlocked`; a UI desvia a Esfera com SFX, mantendo as
  mensagens do Red ("O treinador bloqueou a Esfera!" / "Não seja um ladrão!").
- **Sono**: acordar consome o turno (não ataca no turno em que acorda).
- **Congelamento**: a IA de treinador troca de criatura quando está congelada
  (ou sem PP), em vez de ficar travada a batalha inteira.
- **Insígnias**: bônus ×1,125 (9/8) em Ataque (Boulder), Defesa (Thunder),
  Velocidade (Soul) e Especial (Marsh/Volcano) para o lado do jogador.
- **Categoria de golpe**: o loader deriva físico/especial do tipo na Gen 1
  (Fogo/Água/Planta/Elétrico/Psíquico/Gelo/Dragão = especial); `moves.json`
  já estava coerente e agora é validado pela regra.
- **Save antigo**: `Creature.fromJson` deriva/valida `dvh`, faz clamp de EVs e
  lê saves v2 antigos (EV 252, sem `dvh`) sem exceção.
- **Barra de HP**: confirmado que `hpBarFrames == 0` aplica o estado final
  (`_animateFrames` chama `apply(1)`), sem divisão por zero.
- **Menu**: confirmado LUTAR/CRIATURA/MOCHILA/FUGIR na UI, no teclado, no toque
  e em `_selectMain` (índices 0–3).

### Decisões

- Mantivemos a fórmula de dano inteira e o bug de precisão 255/256 já
  existentes; os testes novos usam um `Random` falso (`_NoCritRandom`) para não
  depender de seed nem sofrer com o 1/256.
- O bônus de insígnia não acumula entre insígnias do mesmo atributo; é aplicado
  antes dos estágios e da queimadura, como no cálculo do Red.
- Saves v1 continuam migrando para o slot 0; saves v2 antigos são apenas
  normalizados na leitura, sem reescrever o arquivo.

### Verificação

- `dart format .`, `flutter analyze`: **No issues found**.
- `flutter test`: **79 testes passando**.
- Testes novos: limiar de crítico, bônus de stat exp, dano especial
  determinístico, insígnia, esfera bloqueada, sono, IA congelada, XP de
  treinador, save v2 antigo e barra de HP com 0 frames.

### Pendências

- Fase 3 (desempate de velocidade, UI de esquecer golpe, confirmação nível 100).

## F1 — Núcleo de animação por frames (concluída)

> Decisão: como nenhuma fase tinha sido executada ainda e o pedido não indicava
> um número, comecei pela **F1** (fundação). F3 depende de `FrameClock`,
> `Timeline` e `FxLayer`; executá-la antes exigiria reimplementar tudo isso
> escondido na própria F3.

### O que foi feito

- **`lib/ui/fx/timings.dart`**: todas as durações em frames a 60 FPS
  (`FxTimings`), incluindo velocidade de texto (1/2/3 frames por caractere),
  piscadas (3 on / 3 off), tremor curto/forte, passo do mundo e pausas de
  batalha. `framesForMs` apenas para adaptar código legado.
- **`lib/ui/fx/frame_clock.dart`**: `FrameClock` com acumulador de passo fixo
  (dt variável → frames de 1/60 s), limite de passos por tick, `speed`
  global (0.5×/1×/2×/4×), `skip()` para concluir timelines ativas, `advance()`
  para testes manuais e `dispose()` seguro (cancela listeners).
- **`lib/ui/fx/timeline.dart`**: `FxAction`, `FxTween`, `FxTrack` com
  keyframes, easings (linear/stepped/stepEnd/in-out), `sequence`, `parallel`,
  `wait`, `call`, `repeat`, `CancelToken` e `Timeline.play()` → `Future<void>`.
  Cancelar conclui o Future sem exceção; `skip` aplica o estado final.
- **`lib/ui/fx/palette.dart`**: `PaletteService` com 4 tons GB, conversão
  aproximada para GB, e `ColorFilter.matrix` para inversão, grayscale,
  escurecer 1–3 degraus, tonalizar por tipo e flash branco.
- **`lib/ui/fx/fx_layer.dart`**: `FxLayer` com `Ticker` + `CustomPainter`,
  `RepaintBoundary` na cena e efeitos: `screenShake` (linear/alternado/decay),
  flash, fade em tons (4 passos), máscara, scanline, inversão/tonalização,
  `paletteCycle`, partículas por `SpriteSheet` (line/arc/zigzag/spiral/fall/
  rise/radial/stationary) e `ScanlineImage.draw` (recorte por faixas).
  Nada disso aloca imagens por frame; o repaint é restrito à camada.
- **`lib/ui/battle_overlay.dart`**: removidos `_animate`, `_wait` e `_say`
  baseados em `Future.delayed`/`DateTime.now`. Todas as animações usam
  `FrameClock` + `Timeline`. Texto digita por frames conforme
  `options['textSpeed']`; A/B chama `clock.skip()`. `FxLayer` aplica o flash de
  entrada e o tremor de golpes fortes. `battleAnimations: false` pula apenas as
  animações decorativas (texto e HP continuam).
- **`test/fx_timeline_test.dart`**: duração exata em frames, ordem de
  `sequence`, duração de `parallel`, `skip`, cancelamento, `call()` de 0 frames,
  keyframes e velocidades de texto.

### Verificação

- `dart format .` sem mudanças pendentes.
- `flutter analyze`: **No issues found**.
- `flutter test`: **34 testes passando**.
- `grep -rn "Future.delayed|DateTime.now" lib/ui`: nenhum resultado.

### Pendências / próximos passos

- **F2**: gerar atlas de FX/treinadores/partículas/HUD em `tools/` (ainda não
  existe `assets/images/fx/`); `FxLayer` já consome `SpriteSheet`.
- **F3**: transições de entrada/saída e envio de criaturas usando o núcleo.
- O modo GB ainda é utilitário (`PaletteService`), sem chave global de opções;
  a integração visual fica para a F5/F13.
- `FxLayer` já desenha shake/filtros, mas o fundo de batalha ainda é o
  `battle_bg.png` atual (arte da F2/F3).

## F2 — Pipeline de arte de animações (concluída)

### O que foi feito

- **`tools/generate_battle_fx.py`** (reprodutível, Pillow, sem dependências
  externas): gera **16 PNGs / 184 sprites** em `assets/images/fx/` e o
  `assets/data/fx_atlas.json`. Todo o desenho é procedural (retângulos/pixels),
  sem copiar nenhum sprite de jogo existente.
- **Esferas** (`sphere_{ember,leaf,drop,gale,volt}.png`): 12 frames 8×8 cada
  (fechada girando, aberta, balanço E/D, escurecida) + ícone 16×16
  (`*_icon.png`).
- **Partículas** (`particles.png`): 31 grupos — estrelas 3 tamanhos, faísca,
  chama, gota, bolha, onda, folha (8), 3 raios, gelo, pedra, anel psíquico,
  bolha de veneno, Zzz 3 tamanhos, setas ↑↓ 2 tamanhos, suor, estrela de
  confusão, coração, brilho de cura, nuvem de envio (6), explosão (6), linha de
  velocidade e fio de captura (6).
- **Treinadores** (`trainers.png`): 22 entradas 56×56 — player de costas (5
  frames de arremesso), player de frente, rival, professor, 8 classes, 8 líderes,
  Elite e Campeão. Silhuetas e paletas distintas por classe/tipo.
- **HUD** (`hud.png`): 78 tiles 8×8 (molduras 9-slice de caixa/info), barras de
  HP verde/amarelo/vermelho (esquerda/meio/direita + fill + parciais 1–7), EXP,
  cursores ▶/▷, seta ▼, ícones de status PSN/BRN/PAR/SLP/FRZ, ♂/♀ e o tile
  `:L` (16×8).
- **Fonte de pixel** (`pixel_font.png` + `pixel_font.json`): 5×7 em células 8×8,
  maiúsculas, dígitos e pontuação usada pela UI.
- **Mundo animado** (`world_anim.png`): água (4), flores (3), árvore e grama
  (3 cada), porta (3), luz da torre (4), ondas da costa (4), máquina de cura
  (4), PC on/off (2), balcão e sombra.
- **Personagens do mundo** (`world_chars.png`): 6 personagens × 12 frames
  (3 por direção, frames 0–2/3–5/6–8/9–11) + poses especiais (ledge, surf,
  bike, pesca 3) — compatível com `world_game.dart`.
- **`lib/ui/fx/atlas.dart`**: `FxAtlas.load()` lê `fx_atlas.json` via
  `rootBundle`, valida caminho de imagem e expõe `sprite`/`maybe`/`decode`.
  `FxSprite.frameRect(i)` calcula o recorte ciclando `frames`, respeitando
  `columns`/`rows`.
- **Integração**: `assets/images/fx/` adicionado ao `pubspec.yaml`; `main()`
  chama `await FxAtlas.load()` depois de `Data`/`Maps`/`Scripts`.
- **`tools/preview_fx.py`**: folha de contato 4× em `build/fx_preview.png`
  para inspeção visual.
- **`test/fx_atlas_test.dart`**: atlas carrega, grupos essenciais existem,
  player de costas tem 5 frames, todos os sprites cabem nas imagens decodificadas
  e `frameRect` avança/cicla corretamente.

### Decisões

- Assets 100% gerados por código com sementes fixas; a fonte da verdade é o
  script + JSON, então dá para regenerar tudo sem binários "misteriosos".
- Packer simples em prateleiras com 1 px de margem; o teste de bounds garante
  que nenhum sprite sai da imagem.
- Tiles de mundo em 16×16 para casar com o `tiles.png`/mapas atuais; o
  escalonamento para 2× fica no render (F8).
- `fx_atlas.json` descreve imagem, retângulo, `frames`, `columns`/`rows` e
  `fps`; nenhum nome/coordenada fica hardcoded em Dart.
- O atlas é carregado uma única vez no boot; `decode()` usa
  `offsetInBytes`/`lengthInBytes` corretamente.

### Verificação

- `python3 tools/generate_battle_fx.py` → `OK: 16 imagens, 184 sprites`.
- `python3 tools/preview_fx.py` → `build/fx_preview.png`.
- `dart format .`, `flutter analyze`: **No issues found**.
- `flutter test`: **38 testes passando** (34 + 4 do atlas).

### Pendências / próximos passos

- **F3**: transições de batalha e entrada/saída de criaturas consumindo
  `trainers.png`, esferas e `FrameClock`.
- **F4**: animações por tipo de golpe (usar `particles.png` e o campo `anim`
  de `moves.json`).
- **F8**: trocar o desenho do mundo por `world_anim.png`/`world_chars.png`.
- **F10**: montar as caixas reais de batalha/HUD com `hud.png` + `pixel_font`.

## F3 — Transições de batalha e introdução (concluída)

### O que foi feito

- **Dados de treinador**: `TrainerDef.sprite` (campo `sprite` opcional em
  `trainers.json`, lido pelo loader). Rival → `trainer_rival`, Caio →
  `trainer_youngster`, Líder Rocha → `trainer_leader_rock`.
- **Motor**: `Battle.trainerSprite`; novos eventos `trainerIn` e `recall`.
  `start()` anuncia o treinador antes das falas; `switchTo` e `_enemySwitch`
  emitem `recall` antes de recolher a criatura. O controller propaga
  `trainer.sprite` nas duas entradas de batalha de treinador.
- **Atlas**: `FxAtlas.load()` pré-decodifica todas as imagens e expõe
  `decodedImage`; novo `FxSpriteView` desenha um frame do atlas em Canvas com
  `FilterQuality.none`, escalando para o tamanho pedido.
- **`FxTimings`**: `introWipe`, `trainerSlide`, `trainerExit`, `sendOutPause`,
  `materialize`, `recall` e `battleFadeOut`, todos em frames.
- **`lib/ui/battle_overlay.dart`**:
  - **Transição de entrada**: varredura em 8 faixas (`_WipePainter`) a partir
    da tela preta, seguida de flash de paleta. Sem animações, revela direto.
  - **Treinador**: entra deslizando da direita com fade; sai antes da criatura
    inimiga se materializar. `trainerIn` sem sprite no atlas é ignorado.
  - **Envio**: o treinador do jogador (costas, 5 frames de arremesso) lança a
    esfera em arco; explosão branca no destino; criatura cresce de 15% a 100%
    com fade e clarão; a barra de HP enche ao final.
  - **Selvagem**: sem esfera, surge crescendo no lugar com leve subida.
  - **Retorno**: `recall` aplica tom vermelho, encolhe e sobe/desce a criatura
    até sumir (troca de criatura).
  - **Saída**: fade para preto (`battleFadeOut`) antes de `finishBattle`.
  - A/B durante a sequência chama `FrameClock.skip()`, concluindo a intro;
    `battleAnimations:false` aplica apenas os estados finais.
- **Testes**: `test/battle_intro_test.dart` (sprite nos dados, ordem
  `trainerIn` → falas → `sendOut`, selvagem sem `trainerIn`, `recall` antes da
  troca) e `test/battle_overlay_test.dart` (smoke da intro de treinador e
  selvagem, sem exceções, com atlas carregado).

### Decisões

- O treinador adversário ocupa o lado inimigo durante a intro e sai quando a
  criatura é enviada; assim a mesma composição serve para treinador e selvagem.
- Eventos novos são lógica pura (sem Flutter); a UI só os reproduz.
- `FxSpriteView` usa `CustomPainter` em vez de widgets de imagem para manter
  pixel perfect e evitar custo de decodificação por frame.
- O atlas já chega decodificado ao boot (84 KB), simplificando o desenho síncrono
  de treinadores/esferas.

### Verificação

- `dart format .`, `flutter analyze`: **No issues found**.
- `flutter test`: **44 testes passando** (38 + 4 de eventos + 2 de UI).

### Pendências / próximos passos

- **F4**: animações por tipo de golpe usando `particles.png` e `moves.json`.
- **F6/F7**: partículas de golpe e captura completa (a esfera de captura ainda
  usa o `ball.png` atual; o atlas já tem as esferas por tipo).
- **F8**: aplicar `world_anim.png`/`world_chars.png` e o aviso "!" de treinador
  no overworld.
- **F10**: substituir `GbBox`/`HpBar` provisórios por `hud.png` + `pixel_font`.

## F4–F7 — Áudio, golpes declarativos e batalha fiel ao Red (concluída)

> Executada em sete etapas (A–G): fundação de áudio, geração de assets,
> animações declarativas, eventos do motor, UI de batalha, contexto de áudio e
> documentação/testes.

### O que foi feito

- **Áudio v2** (`lib/game/audio.dart` + `lib/game/audio/`):
  - `audio_manifest.json` gerado por `tools/generate_audio.py` (72 entradas:
    BGMs selvagem/treinador/líder e vitórias, jingles de nível/evolução/captura/
    derrota/cura, SFX de golpes/status/captura, cries procedurais por espécie).
  - `AudioBackend` abstrato + `AudioplayersBackend`; `FakeAudioBackend` nos testes.
  - Pool de 8 vozes com prioridade, fade, ducking de BGM em jingles, loop de HP
    baixo na voz reservada, `skipDecorative()` (prioridade < 60), ciclo de vida,
    volumes master/BGM/SFX persistidos em `GameState.options`.
  - Contexto de batalha no controller: selvagem/treinador/líder e jingles de
    vitória correspondentes, retomando a BGM do mapa.
- **Golpes declarativos** (`assets/data/move_anims.json`):
  - 21 golpes + `struggle` com `frames`, `impactAt`, cor, projétil, partículas,
    sprite de impacto e átomos (`sfx`, `shake`, `flash`, `tint`, `darken`,
    `invert`, `hideTarget`) em frames absolutos ou `atImpact`.
  - `lib/ui/fx/move_anims.dart`: loader com validação contra `FxAtlas` e o
    manifesto de SFX, fallback seguro e `MoveAnimPlayer` sobre `FrameClock`.
- **Motor** (`lib/game/battle.dart`):
  - Novos eventos `effectiveness`, `statusTick`, `statusBlock`, `lowHp`,
    `multiHitCount`, `recoil`, `drain`, `cry`; `moveId` e `multiplier`.
  - Ordem do Red: usou golpe → animação → erro/imune → múltiplos acertos → HP
    (`lowHp` ao cruzar 1/5) → crítico → efetividade → status/atributo → dreno/
    recuo → desmaio com cry. Fim de turno usa `statusTick` + HP.
- **UI** (`lib/ui/battle_overlay.dart`):
  - Golpes reproduzidos por `MoveAnimPlayer`, com SFX nos frames exatos.
  - Acerto pisca o sprite (sem flash branco); desmaio afunda com recorte inferior;
    atributo usa `StatFxPainter`; status tinge/treme/pisca por tipo.
  - Captura com Esfera tipada pelo elemento (`closed/open/swing_l/swing_r`),
    arremesso em arco, balanços com clique e estrelas de sucesso.
  - Evolução com silhuetas alternando espécie antiga/nova, jingle e **B para
    cancelar**; level-up e captura com jingles próprios.
  - `battleAnimations:false` mantém textos/HP/SFX essenciais; A/B acelera e corta
    SFX decorativos.
- **Testes**: `test/audio_service_test.dart` (10) e `test/move_anims_test.dart`
  (4), além dos testes de batalha/UI existentes. `fake` controla completions.

### Decisões

- BGM em arquivo único com `ReleaseMode.loop` (sem intro/loop separados por ora);
  o campo `intro` do manifesto já prepara essa evolução.
- Variante de acerto (normal/super/weak) toca no evento `effectiveness`, após a
  barra de HP, como no Red; os átomos de impacto cuidam de flash/tremor/tinta.
- Crítico e efetividade vêm depois da barra de HP; texto "usou golpe" vem antes
  da animação.
- `MoveAnimPlayer` dispara SFX uma única vez por átomo; `skipDecorative()` não
  interrompe cries, críticos, desmaios nem jingles de progressão.
- A evolução mantém a espécie antiga quando B é pressionado durante a animação.

### Verificação

- `python3 tools/generate_audio.py` → 72 WAVs + manifesto; `assets/audio` ~12 MB.
- `python3 tools/generate_battle_fx.py` → atlas/Esferas/partículas.
- `dart format .`, `flutter analyze`: **No issues found**.
- `flutter test`: **79 testes passando** (contagem real após F8; a marca antiga de 66 ficou desatualizada).
- `grep -rn "Future.delayed\|DateTime.now" lib/ui`: nenhum resultado.

### Pendências / próximos passos

- Auditar visualmente em dispositivo real o timing fino de cada golpe e o volume
  relativo das BGMs (a mixagem é procedural).
- Evoluir para BGM com intro + loop separados usando o campo `intro`.
- Substituir as caixas provisórias de batalha por `hud.png` + `pixel_font` (F10).
- Roteiro manual e limitações detalhadas em `docs/AUDIT_BATTLE_FX_AUDIO.md`.

## P1 — Arquitetura de dados e fundações (concluída)

### O que foi feito

- **Conteúdo 100% em JSON** (nada de espécies/golpes/itens/mapas hardcoded em Dart):
  - `assets/data/types.json` — 15 tipos da Gen 1 + matriz completa.
  - `assets/data/moves.json` — 21 golpes (incluindo `struggle`) com `effects` declarativos e `anim`.
  - `assets/data/species.json` — 6 espécies com tipos duplos, Especial, taxa de captura, curva de XP, evoluções, learnset e dados de GPDex.
  - `assets/data/items.json` — itens com bolso, preço, categoria e efeito.
  - `assets/data/trainers.json` — rival, Caio e Líder Rocha, com times e falas.
  - `assets/data/encounters.json` — tabela de 10 slots da Rota 1 (pesos /256).
  - `assets/data/shops.json`, `tms.json`, `strings_pt.json`.
- **Loaders tipados** em `lib/game/data/`:
  - `models.dart`, `loader.dart`; validação falha alto com `DataException` (golpe/espécie/item/treinador inexistente, tile fora do tileset, largura inválida).
  - `lib/game/data.dart` virou fachada (`Data.load()`, `Data.moves`, `Data.species`, ...). O conteúdo é carregado antes de `runApp`.
- **Mapas em Tiled JSON**:
  - `assets/maps/*.json` com camadas `ground`, `collision`, `above` e `objects` (warp, npc, sign, item, trigger).
  - `lib/game/world/tiled_loader.dart`, `map_models.dart` e `Maps.load()`.
  - Os 5 mapas antigos migrados por `tools/build_maps.py` (ferramenta reprodutível).
- **Scripts de eventos**:
  - `assets/scripts/*.json` + `lib/game/script/script_engine.dart` e `scripts.dart`.
  - Validação de referências ao carregar: item/espécie/treinador/mapa inexistente falha alto.
  - Comandos: `text`, `choice`, `setFlag`, `clearFlag`, `ifFlag`, `giveItem`, `giveCreature`, `giveMoney`, `battle`, `warp`, `heal`, `playBgm`, `playSfx`, `emote`, `wait`, `shop`, `pc`, `dex`, `fadeOut`, `fadeIn`, `end`.
  - NPCs (mãe, moradores, professora/enfermeira, professor, rival, Caio, líder), placas e intro usam scripts.
  - Escolha do inicial, batalha de treinador e cura no Centro passam pelo motor de scripts.
- **GameState v2**:
  - `saveVersion`, `playerName`, `rivalName`, `trainerId`, `money`, `badges` (bitmask), `dexSeen`/`dexOwned`, `playTimeSeconds`, `flags`, itens (com `pockets`), `boxes[12][20]` + `currentBox`, `options`, `lastCenter`, `hallOfFame`.
  - Compatibilidade: `box`, `healMap/X/Y` continuam funcionando como getters/setters.
- **Save v2**:
  - 3 slots, envelope `{savedAt, state}`, listagem de slots.
  - `FileSaveStorage` grava em arquivo temporário e faz `rename` (atômico); fallback para `SharedPreferences`.
  - Migração automática de `gpmon_save_v1`/`lumina_quest_save_v1` para o slot 0.
- **Máquina de estados**: `lib/game/app_state.dart` (`AppScreen`, `ScreenStack`) integrada ao `GameController`.
- **PlatformInfo**: removido `dart:io Platform` do controller; `lib/game/platform_info.dart` com implementação IO e fake para testes.
- **Testes**: `test/data_test.dart` (matriz 15×15, integridade de dados/mapas/scripts, round-trip v2, 3 slots, migração v1) + testes antigos atualizados. `flutter analyze` limpo e `flutter test` verde.

### Decisões

- `Data.load()`, `Maps.load()` e `Scripts.load()` são chamados uma única vez em `main()`; testes chamam em `setUpAll`.
- Mapas usam índices de tile 0–15 do `tiles.png` atual, com `firstgid: 0` no JSON. O parser valida contra `tilecount`.
- O rival escolhe o inicial forte contra o do jogador (`Data.rivalPickFor` agora usa a matriz de tipos).
- Saves v1 são migrados apenas para o slot 0; slots 1/2 começam vazios.
- `options` já inclui `textSpeed`, `battleAnimations`, `sound`, `touchControls`, `colorMode`, `classicMode`; a UI completa dessas opções fica para P5/P10.
- Comandos `shop`, `pc` e `dex` existem no motor, mas as telas ainda mostram um aviso provisório (P5/P10).
- `fadeOut`/`fadeIn` de script são no-op por enquanto; o fade de warp já funciona no mundo.

### Pendências (para as próximas fases)

- P2: o motor de batalha ainda usa as fórmulas antigas (a matriz de 15 tipos já está carregada, mas dano/captura/status serão reescritos).
- P3: ~~animações de batalha ainda usam `Future.delayed`~~ — resolvido em F1/F4–F7 (tudo em frames).
- P5/P10: telas reais de loja, PC, GPDex, opções e seleção de 3 slots.
- P7: apenas 6 espécies/21 golpes; conteúdo em escala ainda não iniciado.
- Strings de UI ainda estão em vários arquivos; `strings_pt.json` existe, mas a centralização total fica para P5.
- Build Android não pôde ser testado neste ambiente porque `JAVA_HOME`/`java` não estão disponíveis. `flutter analyze` e `flutter test` passam.

### Como testar manualmente

1. `flutter pub get`
2. `flutter run` (Android ou desktop com suporte)
3. Novo jogo → deve aparecer o diálogo de intro (script `intro_home`).
4. Falar com a mãe, sair de casa, entrar no laboratório e escolher o inicial (script `npc_prof`).
5. Ir à Rota 1, andar na grama alta, batalhar e tentar capturar.
6. Derrotar Caio/rival/Líder (scripts + `battle`).
7. Voltar ao Centro, curar (script `npc_nurse`).
8. Salvar pelo menu, voltar ao título e usar CONTINUAR.
9. Ler as placas da vila e da Rota 1 (scripts de placa).
