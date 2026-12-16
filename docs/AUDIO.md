# ÁUDIO — música, SFX e gritos

Atualizado em 2026-12-15 · Responsável: DeepSeek (opencode)

## Objetivo

Reproduzir o áudio do Red: ~50 faixas, 151 gritos distintos, ~80 SFX e os
jingles, com mixer que separa música e efeitos.

## Música

- **Preferido:** o autor fornece OGG/MP3 em `assets_src/audio/`;
  `tools/build_audio.py` normaliza loudness (−16 LUFS), corta silêncio e cria
  loop sem emenda (intro + loop), gerando `audio_manifest.json`.
- **Fallback:** sintetizador de 4 canais do Game Boy (2 pulsos, onda, ruído) a
  partir de `audio/music/*.asm` do pokered.
- Mapa → música conforme `data/maps/songs.asm` (Pallet, Rotas, Cidades,
  Floresta, Cavernas, S.S. Anne, Ginásio, Batalhas selvagem/treinador/líder/
  rival/campeão, Silph, Vitória, Hall da Fama, Créditos…).

## Gritos (151) — concluído

`tools/gb_sound.py` sintetiza as vozes de pulso e ruído do DMG (duty cycle
fixo/rotativo, envelope, trigger por nota, LFSR e modificadores de
pitch/tempo) seguindo `audio/engine_1.asm`. `tools/render_cries.py --pokered`
lê `data/pokemon/cries.asm` pelo `internalIndex` de `species.json`, gera
`assets/audio/cry_<slug>.ogg` (16 kHz, mono, Vorbis) e mescla o manifesto com
`source: pokered`. `tools/generate_audio.py --pokered` integra a regeração;
sem pokered, preserva os gritos Gen 1 existentes. Orçamento atual: **2,5 MB**
(~2,42 MB ocupados). Testes: `test/gen1_cries_test.dart` (151 entradas,
unicidade, estágio e forma) e o contrato de áudio.

## SFX

Lista do Red: passo, bump, porta, menu, seleção, HP baixo, super/pouco eficaz,
level up, cura, obter item, evolução, pokébola (arremesso/balanço/estalo),
troca, salvar, PC liga/desliga, Game Corner, Safári, etc.

## Mixer

- Buses separados (BGM/SFX), ducking dos SFX sobre a música.
- Retomar a música do mapa no ponto em que parou ao sair da batalha.
- Faixa de HP baixo (bip) e silêncio dramático antes do Hall da Fama.
- Volumes mestre/música/efeitos em OPÇÃO; mutar ao perder foco; suportar
  troca de fone/Bluetooth sem crash.
- Falha de áudio **loga** e não derruba o jogo.

## Critério de aceite

`test/audio_contract_test.dart`: todo asset do manifesto existe, sem órfãos;
todo grito da v1 e os 151 do Gen 1 têm entrada; nenhum SFX de golpe ausente.
`test/gen1_cries_test.dart`: as 151 espécies têm grito único com estágio e
forma coerentes.
