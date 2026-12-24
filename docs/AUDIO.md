# ÁUDIO — música, SFX e gritos

Atualizado em 2026-12-18 · Responsável: DeepSeek (opencode)

## Objetivo

Reproduzir o áudio do Red: ~50 faixas, 151 gritos distintos, ~80 SFX e os
jingles, com mixer que separa música e efeitos.

## Manifesto atual (Fase D)

O áudio v1 foi aposentado: o manifesto tem **293 entradas / 331 OGGs**
(42 BGM, 7 jingles, 93 SFX, 151 gritos), **10,65 MB**, pico **0,899**.
Encontros tocam `sfx_encounter` (+ `sfx_alert` quando há alerta de treinador);
evolução usa `sfx_evolve`; não há ambiências de batalha (`amb_battle_*`).

## Música (F50-T2/F50-T4/F50-T5, catálogo completo)

`tools/gb_music.py` lê `audio/music/*.asm` (tempo, notas, duty, envelope,
vibrato, ondas, ruído/bateria, `sound_call`/`sound_ret`/`sound_loop`) e
sintetiza as quatro vozes do APU do DMG. `tools/render_music.py --pokered
--all` gera o **catálogo completo de 46 faixas de `audio/music/*.asm`**
(F50-T2/F50-T4/F50-T5): as 24 músicas de mapa de `data/maps/songs.asm` (Pallet,
Cities1/2, Celadon, Cinnabar + Mansão, Vermilion, Lavender, SS Anne, Safari
Zone, Routes 1–4, Indigo Plateau, Gym, Pokécenter, Oak's Lab, Game Corner,
Dungeon 1–3, Pokémon Tower, Silph Co.), título, batalha final, batalhas
selvagem/treinador/líder, os três temas de vitória de `defeated*.asm`, bike
(`bikeriding`), surf (`surfing`), Hall da Fama, encontros (`meet*`/`museumguy`),
`introbattle`, `unusedsong`, o jingle de cura (`pkmnhealed`), `jigglypuffsong`
e `credits`. Cada loop vira um par `bgm_*_intro.ogg` + `bgm_*_loop.ogg`; as
faixas de uma passada (`bgm_victory_*`, `bgm_intro_battle`, `jingle_heal`,
`jingle_jigglypuff`, `jingle_credits`) têm `loop: false`. Tudo entra no
manifesto com `source: pokered`; `tools/generate_audio.py --pokered` integra a
regeração e, sem pokered, preserva as trilhas fiéis já commitadas.

Integrações de runtime (F50-T5): tocar/desmontar a Bicicleta troca a trilha
para `bgm_bikeriding` e restaura a música do mapa; o Hall da Fama toca
`bgm_hall_of_fame`; a página de créditos toca `jingle_credits`; a máquina de
cura usa o jingle fiel `jingle_heal` (`Music_PkmnHealed`).

`tools/build_maps_from_pokered.py` lê `data/maps/songs.asm` e associa cada uma
das 222 constantes de mapa ao asset exato (`MUSIC_PALLET_TOWN` →
`bgm_pallettown`, `MUSIC_CITIES1` → `bgm_city`, `MUSIC_GAME_CORNER` →
`bgm_gamecorner`, etc.), substituindo as categorias genéricas por música real
por mapa (F50-T4). A correção de `note_type speed, volume, fade` (três
argumentos, incluindo o volume/instrumento do canal de onda) também foi
aplicada na regeração das 46 faixas.

Limitação conhecida: o Red faz loop **independente por canal** (polimetria).
O asset único usa o maior ponto de loop e pode apresentar emenda de fase nas
faixas cujos canais têm comprimentos diferentes; a alternativa fiel seria
renderizar quatro stems e sincronizá-los no runtime.

## Gritos (151) — concluído

`tools/gb_sound.py` sintetiza as vozes de pulso e ruído do DMG (duty cycle
fixo/rotativo, envelope, trigger por nota, LFSR e modificadores de
pitch/tempo) seguindo `audio/engine_1.asm`. `tools/render_cries.py --pokered`
lê `data/pokemon/cries.asm` pelo `internalIndex` de `species.json`, gera
`assets/audio/cry_<slug>.ogg` (16 kHz, mono, Vorbis) e mescla o manifesto com
`source: pokered`. `tools/generate_audio.py --pokered` integra a regeração;
sem pokered, preserva os gritos Gen 1 existentes. Testes:
`test/gen1_cries_test.dart` (151 entradas, unicidade, estágio e forma) e o
contrato de áudio. Orçamento atual: **12 MB** (~10,65 MB ocupados com
151 gritos fiéis, 42 BGM, 7 jingles e 93 SFX).

## SFX (F50-T3/F50-T6, concluído)

`tools/gb_music.py` ganhou suporte a `square_note`/`noise_note`, `pitch_sweep`
(sweep do DMG) e os canais 5–8; `tools/gb_sfx.py` aceita também o canal 3
usado pelo Pokéflute. Ele lê os cabeçalhos `audio/headers/sfxheaders*.asm` e
os scripts `audio/sfx/*.asm`; `tools/render_sfx.py --pokered --all` gera os
**93** SFX fiéis usados pelo runtime em `assets/audio/sfx_*.ogg` (16 kHz, mono,
Vorbis), com `source: pokered` no manifesto. A F50-T3 cobriu UI/menu, batalha,
status, captura e categorias de golpe; a F50-T6 ampliou para mundo (colisão,
barranco, Força, Corte), itens/insígnias, PC, cura de status, teleporte/voo,
troca, Pokéflute, Safari, SS Anne, Pokédex, slots e fuga. O mapa por golpe usa
`data/moves/sfx.asm` como referência de timbre por categoria.

`JINGLE_SFX_TARGETS` no mesmo script converte os jingles de evento
`jingle_levelup`, `jingle_capture`, `jingle_key` e `jingle_badge` em SFX
originais do Red, no canal de jingle e 16 kHz. `jingle_heal`, `jingle_credits`
e `jingle_jigglypuff` vêm de `audio/music`. `tools/generate_audio.py --pokered`
integra a regeração; sem pokered, preserva todos os SFX e jingles Gen 1
existentes.

Hooks de runtime (F50-T6): colisão/barranco (`world_game.dart`), Força/Corte,
itens comuns (`sfx_item`) e itens-chave (`jingle_key`), abrir/fechar PC
(`controller.dart`), trocas/depósito/retirada/soltura no PC (`pc_overlay.dart`)
e tentativa de fuga em batalha (`battle_menu.dart`).

## Mixer

- Buses separados (BGM/SFX), ducking dos SFX sobre a música.
- Retomar a música do mapa no ponto em que parou ao sair da batalha.
- Faixa de HP baixo (bip) e silêncio dramático antes do Hall da Fama.
- Volumes mestre/música/efeitos em OPÇÃO; mutar ao perder foco; suportar
  troca de fone/Bluetooth sem crash.
- Falha de áudio **loga** e não derruba o jogo.

## Critério de aceite

`test/audio_contract_test.dart`: todo asset do manifesto existe, sem órfãos;
os 151 gritos Gen 1 têm entrada; as 24 músicas de mapa fiéis usam par
intro/loop, os 3 temas de vitória e `bgm_intro_battle` são one-shot, o
catálogo completo de 46 músicas-fonte, os 93 SFX e os jingles de evento fiéis usam
`source: pokered`; todo literal `sfx_*`/`jingle_*` de `lib/` existe no
manifesto; nenhum SFX de golpe ausente; áudio total ≤ 12 MB.
`test/gen1_cries_test.dart`: as 151 espécies têm grito único com estágio e
forma coerentes.
