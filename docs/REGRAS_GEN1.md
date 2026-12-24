# REGRAS Gen 1 — referência de implementação

Atualizado em 2026-12-13 · Responsável: DeepSeek (opencode)

Fonte: [`pret/pokered`](https://github.com/pret/pokered). Toda fórmula aqui foi
conferida nos arquivos citados; o que ainda depende de leitura do motor está
marcado **(confirmar)**.

## Atributos e DVs

- **DVs** 0–15 em Ataque, Defesa, Velocidade e Especial.
- **HP DV** = bits menos significativos: `(Atk&1)<<3 | (Def&1)<<2 | (Spd&1)<<1 | (Spc&1)`.
- **Stat Exp** 0–65535 por atributo (ganho ao derrotar = base stats do alvo).
- Fórmula (`data/pokemon/base_stats/*.asm` + rotina de status):
  ```
  termo = (Base + DV) * 2 + floor(ceil(sqrt(StatExp)) / 4)
  HP    = floor(termo * Nivel / 100) + Nivel + 10
  outro = floor(termo * Nivel / 100) + 5
  ```
- **Especial é único** (Ataque Especial = Defesa Especial).
- Teto de atributo: **999** (`MAX_STAT_VALUE`).
- DVs de treinador: `ATKDEFDV_TRAINER = $98` (Atk 9, Def 8) e
  `SPDSPCDV_TRAINER = $88` (Spd 8, Spc 8) — `constants/battle_constants.asm`.

## Dano (`engine/battle/core.asm`)

```
dano = floor(floor(floor((2*Nivel/5 + 2) * Poder * A / D) / 50) + 2)
```
Depois, nesta ordem:
1. **STAB** ×1,5 (se o tipo do golpe é de um dos tipos do atacante).
2. **Efetividade de tipo**: multiplica por `fator/10` e trunca **a cada par**
   que casa (`TypeEffects`), na ordem da tabela. Fatores
   (`constants/battle_constants.asm`): super = 20, more = 15, neutro = 10,
   pouco = 5, nulo = 0.
   - Se o dano virar 0 por efetividade (ex.: 0.25× ou imunidade), o golpe
     **erra** (`wMoveMissed`).
3. **Aleatório**: `dano * rnd(217..255) / 255` (`data/battle/`).
4. Limites **antes** da efetividade: mínimo 2, máximo 999
   (`MIN_NEUTRAL_DAMAGE`, `MAX_NEUTRAL_DAMAGE`).

**Físico × especial é por TIPO:** Normal, Lutador, Voador, Veneno, Terra,
Pedra, Inseto e Fantasma usam Ataque/Defesa; Fogo, Água, Planta, Elétrico,
Psíquico, Gelo e Dragão usam Especial.

**Crítico:** limiar = `floor(VelBase / 2)`; golpes de alto crítico ×8; teto 255.
Sorteia `rnd(0..255) < limiar`. No crítico o **nível é dobrado** no dano e
**ignoram-se estágios e queimadura**.

## Estágios (`data/battle/stat_modifiers.asm`)

| Estágio | Multiplicador |
|---:|---:|
| -6 | 25/100 |
| -5 | 28/100 |
| -4 | 33/100 |
| -3 | 40/100 |
| -2 | 50/100 |
| -1 | 66/100 |
| 0 | 1 |
| +1 | 15/10 |
| +2 | 2 |
| +3 | 25/10 |
| +4 | 3 |
| +5 | 35/10 |
| +6 | 4 |

Precisão/evasão usam a **mesma** tabela no Red, com a evasão refletida
(`14 - mod`); implementado em `lib/core/stat_stages.dart`.

## Ordem de turno

- A Gen 1 **não tem tabela de prioridade**. Só dois golpes são especiais:
  **Quick Attack** sempre age antes e **Counter** sempre age depois. Se ambos
  usam o mesmo especial, decide a Velocidade.
- Demais golpes: maior Velocidade efetiva (após estágios) age primeiro.
- Paralisia: Velocidade `>>2` (mínimo 1) — ver `lib/core/turn_order_gen1.dart`.
- Empate total: `BattleRandom < 50 percent + 1` (= 128/256) favorece o jogador.

## Status

- Um Pokémon só pode ter **um** status principal por vez.
- **Paralisia:** Velocidade ÷4; 25% de "totalmente paralisado" (`< 63/256`).
- **Queimadura:** Ataque ÷2 no dano físico + 1/16 do HP por turno.
- **Veneno:** 1/16 do HP; **Toxic** multiplica pelo contador crescente
  (1×, 2×, 3×…). **B-08:** o Leech Seed usa o mesmo contador e adiciona +1 por
  turno, então Toxic + Leech Seed acelera o dano do veneno.
- **Sono:** contador 1–7; não age; ao acordar **perde o turno**.
- **Congelamento:** só descongela ao receber golpe de Fogo com chance de
  queimar (Fire Spin não descongela).
- **Confusão:** contador 2–5 (`rng & 3 + 2`); ~50% de se ferir com golpe físico
  sem tipo, poder 40, sem STAB/crítico/rolagem.
- **Imunidade por tipo do golpe:** golpe do mesmo tipo do alvo não aplica
  queimadura/congelamento/paralisia (Body Slam não paralisa Normal). Exceção:
  **Thunder Wave** paralisa Elétrico, mas não Ground.
- Fontes: `engine/battle/core.asm` e `engine/battle/effects.asm`;
  implementado em `lib/core/status_gen1.dart`.

## Efeitos de golpe (`engine/battle/effects.asm`, `core.asm`)

As chances usam `P percent = P*255/100` (divisão inteira); efeitos
secundários usam `+ 1` no limite, exceto confusão.

| Efeito | Limite (`BattleRandom <`) | P |
|---|---:|---:|
| Veneno secundário 1 / 2 | 52 / 103 | 20% / 40% |
| Queimadura, congelamento ou paralisia secundária 1 | 26 | 10% |
| Queimadura, congelamento ou paralisia secundária 2 | 77 | 30% |
| Flinch secundário 1 / 2 | 26 / 77 | 10% / 30% |
| Confusão secundária | 25 | 10% (sem +1) |
| Queda de stat como efeito de dano | 85 | 33% +1 |
| Golpe comum de queda de stat "errar" (bug) | 64 | 25% +1 |

- **Status garantido** (Sing, PoisonPowder, Thunder Wave…): aplica se o golpe
  acertar, respeitando a imunidade por tipo do golpe (`status_gen1.dart`).
- **Multi-hit:** Double Kick/Twineedle = 2 golpes; 2–5 golpes usa
  `rnd(0..3)`, e só re-sorteia se cair em 2/3 → 3/8, 3/8, 1/8, 1/8.
- **Dano fixo:** Sonic Boom 20, Dragon Rage 40, Seismic Toss/Night Shade =
  nível do usuário, Super Fang = `max(1, HP/2)`, Psywave = `rnd` em
  `[1, nível*1.5)`.
- **OHKO:** exige Velocidade do usuário `>=` a do alvo (a precisão de 30% é
  testada antes); sem isso, falha.
- **Recuo:** 1/4 do dano (Struggle 1/2), mínimo 1. **Dreno:** cura 1/2 do
  dano, mínimo 1. **Cura:** Recover/Softboiled metade do HP máximo; Rest cura
  tudo e dorme 2 turnos.
- **Jump Kick que erra:** 1 de dano (bug do `wDamage` zerado).
- **Pay Day:** espalha moedas = `nível * 2`.
- **Explosion/Selfdestruct:** usuário desmaia; **Hyper Beam** recarrega;
  **Swift** nunca erra; **Splash** não faz nada.
- Efeitos que dependem de estado: **os 20 estão no motor** (`Battle` +
  `lib/core/volatile_gen1.dart`): Charge (dois turnos), Disable, Fly (fora de
  alcance), Focus Energy, Haze, Leech Seed, Light Screen, Mist, Rage, Reflect,
  Substitute, Thrash/Petal Dance, Bide, Conversion, Metronome, Mimic, Mirror
  Move, Whirlwind/Roar/Teleport, Transform e trapping.
- Implementado em `lib/core/move_effect_gen1.dart`, nos helpers de
  `lib/core/volatile_gen1.dart` e ligado ao runtime em `lib/game/battle.dart`.

## Captura (`engine/items/item_effects.asm`, `ItemUseBall`)

1. Em batalha de treinador a bola é bloqueada e gasta.
2. **Master Ball** sempre captura.
3. `Rand1 = rnd(0..255)`; aceita se `Rand1 <= 255` (Poké), `<= 200` (Great),
   `<= 150` (Ultra/Safari). Reamostra até aceitar.
4. **Status** subtrai de `Rand1`: sono/congelado 25; queimado/paralisado/
   envenenado 12. Se `Rand1 < status`, captura garantida.
5. `X = min( floor((MaxHP*255)/BallFactor) / max(floor(HP/4),1), 255 )`,
   `BallFactor` = 8 (Great) ou 12 (Poké/Ultra/Safari).
6. Se `(Rand1 - status) > CatchRate` → falha.
7. `Rand2 = rnd(0..255)`; se `Rand2 > X` → falha.
8. Falhou? `Y = floor(CatchRate*100 / BallFactor2)` (255/200/150 por bola);
   `Z = floor(X*Y/255) + Status2` (0; 5; 10) decide balanços:
   `<10` = 0, `<30` = 1, `<70` = 2, senão 3.
9. Mensagens do Red para cada nível de balanço; capturar mostra a Pokédex se
   for novo, pergunta apelido e envia ao PC se o time estiver cheio.

## Experiência e evolução

- `exp = floor(baseExp * nivelDoDerrotado / 7)`; ×1,5 em treinador; dividido
  entre os participantes; nível máximo 100.
- Curvas (`data/growth_rates.asm`): a Gen 1 tem **6** grupos, não 4:
  - **Medium Fast:** `n³`
  - **Slightly Fast:** `(3/4)n³ + 10n² − 30`
  - **Slightly Slow:** `(3/4)n³ + 20n² − 70`
  - **Medium Slow:** `(6/5)n³ − 15n² + 100n − 140`
  - **Fast:** `4n³/5`
  - **Slow:** `5n³/4`
- Evolução por nível (B cancela), por pedra (Fire/Water/Thunder/Leaf/Moon) e
  por **troca** (Kadabra, Machoke, Graveler, Haunter). Fonte:
  `data/pokemon/evos_moves.asm`.

## IA de treinador

`TrainerAiGen1` + dados de `trainers.json` reproduzem
`engine/battle/trainer_ai.asm` e `data/trainers/ai_pointers.asm`:

- escolha de golpe todo turno (`AIEnemyTrainerChooseMoves`) com peso `$50`
  para golpe desabilitado e as modificações 1–4 da classe;
- rotina por classe com rolagem `BattleRandom` e `ai.uses`, gasto só ao usar
  item, reset no envio de novo inimigo e `wAILayer2Encouragement` crescente a
  cada golpe inimigo executado;
- itens de IA (Poção/Super/Hiper Poção, Restaurador, Restaurador Total,
  X Ataque/Defesa/Velocidade e Guard Spec), sem consumir a mochila do jogador;
- troca quando a rotina manda (Juggler, CooltrainerF, Agatha), escolhendo o
  primeiro Pokémon saudável da equipe como `EnemySendOut` do Red;
- batalhas sem metadados de IA mantêm a heurística legada como fallback.
