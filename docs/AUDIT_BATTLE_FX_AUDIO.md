# Auditoria — animações e áudio de batalha

Este documento registra como a batalha do GPMON reproduz o ritmo do Pokémon
Red (160×144, 60 FPS lógicos), o que é gerado por script e quais decisões
conscientes foram tomadas. Nenhum asset de terceiros é usado.

## Ordem canônica dos eventos

O motor (`lib/game/battle.dart`) só emite eventos; a UI
(`lib/ui/battle_overlay.dart`) decide como desenhá-los. Para um golpe:

1. `msg "<Criatura> usou <golpe>!"` — texto antes da animação (como no Red).
2. `useMove` — animação declarativa (`move_anims.json`) + SFX de golpe.
3. `miss` + `msg "Mas errou!"`, ou `effectiveness` (0×) + `msg "Não afeta..."`.
4. `multiHitCount` (golpes múltiplos), se aplicável.
5. `hp` por acerto (barra desce; `lowHp` dispara ao cruzar 1/5 do HP).
6. `crit` + `msg "Golpe crítico!"` (depois da barra).
7. `effectiveness` (variante de som normal/super/weak + texto quando ≠ 1×).
8. `status`/`statChange`, depois `drain`/`recoil` e seus `hp`.
9. `faint` + `cry` da espécie, se o alvo caiu.

No fim do turno: `statusTick` → `msg` → `hp`; veneno/queimadura usam o mesmo
caminho de HP (`_emitHp`), garantindo que o som e a barra fiquem sincronizados.

## Áudio

- **Manifesto** `assets/data/audio_manifest.json`: 137 entradas geradas por
  `tools/generate_audio.py`. Cada entrada tem `asset`, `kind`
  (`bgm`/`jingle`/`sfx`/`cry`), `loop`, `volume` e `priority`; cries incluem
  `stage` (0–2) e `form` (onda do tipo primário).
- **Cries**: forma por tipo (`TYPE_FORMS`) com formante/ruído próprios; o
  estágio evolutivo inclina pitch e duração e o formante ganha corpo nas formas
  finais; lendários sem linha soam como estágio 2.
- **SFX de UI**: navegação → `sfx_cursor`; confirmar → `sfx_select`; voltar →
  `sfx_cancel`; inválido → `sfx_menu_error`; salvar → `sfx_save`. O antigo
  `sfx_move` ficou só como compatibilidade e não é mais chamado pela UI.
- **Jingles**: encontro comum usa `jingle_encounter`; encontros raros e
  lendários usam `jingle_rare` via `EncounterKind.rare` (flash dourado, 1,25 s).
- **Backends** (`lib/game/audio/audio_backend.dart`): `AudioBackend` abstrato +
  `AudioplayersBackend`. Nos testes, `FakeAudioBackend` controla completions e
  permite verificar roubo de canal sem plugin de áudio.
- **Pool de 8 vozes** com prioridade: voz 7 é reservada ao loop de HP baixo.
  Sons de prioridade alta não são roubados por baixos; ao encher, o menor
  `priority` cede o canal.
- **Prioridades**: cry 90, crítico 85, desmaio 84, acerto 78–82, alerta/jingle
  70, Esfera 60–68, HP baixo 65, cura 60, status 55, atributo 52, golpe 40,
  menu ~20. `skipDecorative()` corta apenas sons com prioridade < 60.
- **Contexto**: selvagem → `bgm_battle_wild`; treinador → `bgm_battle_trainer`;
  líder → `bgm_battle_leader`; lendário → `bgm_legendary`. Vitória usa o jingle
  correspondente e retoma a BGM do mapa. Cura/level-up/evolução/captura usam
  jingles próprios.
- **Mixagem por grupo**: `MixGroup` aplica ganho fixo — cry 1,08×, jingle 0,90×,
  SFX/BGM 1,00× e ambiência 0,35×. O ducking de jingles/cries usa o ganho do
  grupo de BGM e é geracional (não acumula).
- **Fade de área**: `playMap` faz fade-out de ~87 ms antes de trocar e fade-in
  de 260 ms na nova trilha; a mesma trilha não reinicia.
- **Ciclo de vida**: app em background pausa a BGM e retoma ao voltar. Volume
  master/BGM/SFX fica em `GameState.options` e é persistido.
- **Decisão de loop**: exploração/batalha usam par `_intro` + `_loop` (o intro
  toca uma vez e o loop entra em `ReleaseMode.loop`); jingles e SFX são WAVs
  únicos.

## Animações de golpe

- `assets/data/move_anims.json` cobre os 80 golpes + `struggle`.
- Campos: `frames`, `impactAt`, `color` (`type` ou `#RRGGBB`), `path`,
  `projectile`, `projectiles`, `arc`, `trail`, `spin`, `ring`, `status`,
  `impactSprite`, `impactCount` e `atoms`.
- Átomos: `sfx`, `shake`, `flash`, `tint`, `darken`, `invert`, `hideTarget`.
  `at` é um frame absoluto; `atImpact: true` usa `frames * impactAt`.
- `MoveAnims.load()` valida contra `FxAtlas` e contra os SFX do manifesto;
  IDs desconhecidos caem em `MoveAnim.fallback` (nunca quebram a batalha).
- `MoveAnimPlayer` executa a timeline no `FrameClock` e dispara cada átomo no
  frame exato. Nada de `Future.delayed`/`DateTime.now` em `lib/ui`.
- **Câmera**: no frame de impacto, `BattleOverlay` aciona
  `FxLayerController.zoom`/`pan` — aproximação proporcional à força e
  parallax na direção do alvo (golpes em si mesmo só aproximam), somados ao
  shake. As animações declarativas têm 23–104 frames.

## Comportamentos de UI

- **Acerto**: o sprite pisca (some/volta) e treme — sem flash branco. Cura
  pulsa em verde.
- **Desmaio**: o sprite afunda e é recortado por baixo (sem girar/fade).
- **Atributo**: `StatFxPainter` mostra setas subindo/descendo em duas ondas
  + anel de pulso, com flash/zoom curto.
- **Status**: partículas próprias por condição (`StatusFxPainter`): bolhas
  subindo, brasas, faíscas, Zzz orbitando e gelo caindo, além de flash/tint.
- **Recall/send-out**: `RecallFxPainter` (feixe vermelho + faíscas
  convergindo) e `SpawnFxPainter` (anel + faíscas) na materialização.
- **Captura**: a Esfera básica é tipada (`sphere_{ember,drop,leaf,gale,volt}`) e
  Grande/Ultra/Mestra usam `sphere_great`/`sphere_ultra`/`sphere_master`, com
  frames `closed`/`open`/`swing_l`/`swing_r`; arremesso em arco, abertura,
  balanços, cliques, quebra ou estrelas de sucesso. Contra treinador, a esfera é
  gasta e desviada (`ballBlocked`) com som e animação de arremesso, sem capturar.
- **Evolução**: silhuetas alternando espécie antiga/nova, jingle de evolução e
  **B cancela** (mantém a espécie antiga). A opção `battleAnimations: false`
  mantém os estados finais e os SFX essenciais.

## Mecânica Gen 1 (F8)

- Crítico: normal `Velocidade-base ~/ 2`; crítico alto
  `min(255, (Velocidade-base ~/ 2) * 8)`.
- Stat exp: bônus `floor(ceil(sqrt(EV)) / 4)`, EVs em 0–65535, `dvh` derivado.
- Dano inteiro como no Red: crítico dobra o nível, queimadura corta Ataque
  físico pela metade, precisão usa o bug 255/256.
- Sono dura 1–7 turnos e acordar consome o turno; congelamento só sai por
  golpe de Fogo e a IA de treinador troca quando está congelada/sem PP.
- Veneno/queimadura causam 1/16 do HP máximo no fim do turno.
- Insígnias dão ×1,125 a Ataque/Defesa/Velocidade/Especial do jogador.
- Categoria de dano é derivada do tipo (regra da Gen 1), não do JSON.
- Esfera em treinador: `ballThrow` → `ballBlocked` → mensagens, gastando a
  Esfera e passando o turno.

## HUD, mundo e transições (F10)

- **HUD**: caixas 9-slice `hud_box_*`; HP `hud_hp_{green,yellow,red}_*`; EXP
  `hud_exp_*`; status `hud_status_*`; cursor `hud_cursor_*`; seta
  `hud_arrow_down_*`. Texto via `pixel_font.json` (`PixelText`), 5x7 em célula
  8x8, com acentos dobrados para a letra-base. Fallback para `Gb.text` se a
  fonte não estiver carregada.
- **Diálogo**: até 2 linhas; ▼ alterna a cada 30 frames por um listener do
  `FrameClock` (sem `Timer`/`DateTime.now`).
- **Transições de batalha**: `wipeStyleFor` escolhe selvagem (faixas
  horizontais), treinador (colunas), rival (diagonais) ou líder (íris).
- **Mundo**: água, grama alta, flor, árvore, porta, escada e máquina de cura
  usam `world_anim`; jogador/NPCs usam `world_chars` (3 frames por direção).
  Portas abrem no frame final quando o jogador pisa nelas, escadas têm tile
  dedicado (índice 16) e mapas externos podem ter
  chuva/neve determinística (`world/weather.dart`, sem timers). O ciclo
  dia/noite (`world/day_cycle.dart`) tinge a cena e ajusta a taxa de encontro
  por fase e clima.
  O treinador que vê o jogador mostra "!" e caminha até ficar adjacente antes
  da batalha (timeout de 3 s).

## Verificação

- `python3 tools/generate_audio.py` gera 137 entradas / 148 WAVs (11 pares
  intro+loop) + manifesto (~6 s), ~6,95 MB.
- `python3 tools/generate_battle_fx.py` gera atlas/partículas/Esferas/HUD.
- `dart format .`, `flutter analyze`: sem problemas.
- `flutter test`: suíte completa verde — 238 testes em 2026-12-07.
- `grep -rn "Future.delayed\|DateTime.now" lib/ui`: nenhum resultado.

## Roteiro manual

1. Novo jogo → Rota 1 → encontro selvagem: conferir BGM selvagem, entrada sem
   treinador, golpe (texto antes da animação) e captura com Esfera tipada.
2. Lutar contra Davi/Caio: BGM de treinador, aviso "!", vitória com jingle de
   treinador e retorno à BGM do mapa.
3. Líder Rocha: BGM/vitória de líder.
4. Usar golpe super efetivo e não efetivo: variantes de som e texto após a
   barra de HP.
5. Deixar o inicial com HP ≤ 1/5: loop de HP baixo inicia e para ao curar.
6. Evoluir no nível 12: silhuetas + jingle; segurar B cancela.
7. Em Ajustes, desligar animações: batalha continua, textos/HP/SFX essenciais
   permanecem; A/B acelera e corta SFX decorativos.

## Limitações conhecidas

- BGM de exploração/batalha usa par `_intro` + `_loop`; não há ainda reverb/eco
  fake nem camadas extras (F25-T5).
- A captura usa quatro Esferas (fator 12/8/6 e Mestra garantida) com paletas
  próprias no arremesso; Safari Ball e ícones por esfera na loja ficam para
  F24/F20-T2.
- Medicina em batalha cobre 13 itens (poções, status, Restaurador Total e
  Revive); ainda não há ícones por item (a mochila usa texto) nem uso desses
  itens fora da batalha — ver F20-T2, F24-T6 e F26. Itens de campo (Repelente,
  Corda de Fuga, Doce Raro) ainda não existem.
- Captura/evolução usam o atlas e o `FrameClock`; não há ainda uma tela de
  status pós-captura dedicada (registro na GPDex fica em F25-T4).
- O modo `battleAnimations: false` pula visuais decorativos, mas mantém jingles
  de progressão (level-up/evolução/captura) para não perder feedback.
