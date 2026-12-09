# DECISÕES — GPMON

Registro curto de decisões de arquitetura/design. Data no formato AAAA-MM-DD.

- **D1 — Ruleset de batalha (2026-12-07): B.** Adotar ruleset Gen 3
  "FRLG-like" via interface `Ruleset`, mantendo os testes Gen 1 e criando os de
  Gen 3, com resolução 160×144 até F33-T8. Implementação iniciada em F33-T1
  (stats/IV/EV/Natureza e save v4); dano em F33-T2 e habilidades/bagas em F33-T3.
- **D2 — Política de viewport do mundo (2026-12-07):** janela lógica fixa
  (10×9 tiles em 160×144; 15×10 se virar GBA) escalada por fator inteiro quando
  possível, centralizada na área acima do deck; mapas menores que a janela são
  centralizados sobre preto. A opção "mais cenário" vira **OPÇÕES > TELA:
  PADRÃO / AMPLA**. A câmera passa a ser calculada pelo jogo, sem depender do
  cache do Flame. **Implementado em F30-T2/T3 (2026-12-07).**
- **D3 — Classe física/especial dos golpes (2026-12-07):** regra Gen 3 (pelo
  tipo), com override explícito por golpe quando necessário. Só implementar em
  F33.
- **D4 — Resolução em modo GBA (240×160) (2026-12-07): PENDENTE.** Só avaliar
  depois de F33-T8, condicionada a D1=B.
- **D5 — Armazenamento de save (existente):** 3 slots, JSON versionado com
  migração v1→v2 e escrita atômica (`.tmp` → rename). Preservar em todas as
  mudanças; autosave de recuperação (`.bak`) entra em F32-T4.
