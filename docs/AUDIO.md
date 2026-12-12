# ÁUDIO — música, SFX e gritos

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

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

## Gritos (151)

Sintetizador com os parâmetros do pokered (`data/pokemon/cries.asm`,
`audio/engine_1.asm`): base de cry, modificador de frequência e comprimento,
usando canais de pulso/ruído. Teste: 151 gritos existem, duração/frequência
média dentro da tabela de referência.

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

`test/audio_contract_test.dart`: todo mapa/evento resolve uma faixa; todo grito
1–151 existe; nenhum SFX ausente.
