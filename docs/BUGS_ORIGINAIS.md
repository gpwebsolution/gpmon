# BUGS ORIGINAIS da Gen 1 (mantidos por fidelidade)

Atualizado em 2026-12-11 · Responsável: DeepSeek (opencode)

Chave de configuração: `keepOriginalBugs = true` (padrão). Cada bug tem um ID
para teste e deve ser implementado **de propósito**, com referência ao pokered.

| ID | Bug | Efeito | Referência |
|---|---|---|---|
| B-01 | Golpes de precisão 100% | Chance de 1/256 de errar (a precisão é comparada com `rand < acc`, não `<=`). | `engine/battle/core.asm` (MoveHitTest) |
| B-02 | Focus Energy | Em vez de aumentar o crítico, **reduz** (bug de inversão). | `engine/battle/core.asm` |
| B-03 | Hyper Beam | Não recarrega se derrubar o alvo. | `engine/battle/core.asm` |
| B-04 | Wrap/Bind/Fire Spin/Clamp | Alvo preso não age até o efeito terminar; pode ser reativado. | `engine/battle/core.asm` |
| B-05 | Psíquico × Fantasma | Comportamento real a confirmar na rotina de dano (ver `PENDENCIAS.md` D-02). | `data/types/type_matchups.asm` + `core.asm` |
| B-06 | Especial único | Ataque Especial = Defesa Especial (um só atributo). | `data/pokemon/base_stats` |
| B-07 | Estágios extremos | Multiplicadores fixos truncados (ex.: -6 = 25/100). | `data/battle/stat_modifiers.asm` |
| B-08 | Toxic + Leech Seed | Contador de veneno crescente acumula com Leech Seed. | `engine/battle/core.asm` |
| B-09 | Crítico ignora estágios/queimadura | Crítico dobra o nível no cálculo e ignora modificadores. | `engine/battle/core.asm` |
| B-10 | Sonolência/contagem | Sono de 1–7 turnos; acordar consome o turno. | `engine/battle/core.asm` |

> Cada bug será implementado com um teste em `test/core/` que reproduz a seed
> e o resultado esperado do pokered (Fase 2).
