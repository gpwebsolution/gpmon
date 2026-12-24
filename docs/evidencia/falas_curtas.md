# Falas curtas em `assets/maps/gen1`

Atualizado em 2026-12-21 · Responsável: opencode

Auditoria das falas com até 4 caracteres nos mapas Gen 1 (fora scripts).
Todas foram comparadas com `/tmp/pokered` (`pret/pokered`). Nenhuma é
placeholder da v1: são páginas originais do Red (`para`) ou gritos de
Pokémon (`_FuchsiaCityPokemonText`).

| Mapa | TextId | PT | Original no pokered | Veredito |
|---|---|---|---|---|
| game_corner | `TEXT_GAMECORNER_GYM_GUIDE` | `Ei!` | `_GameCornerGymGuideChampInMakingText`: `"Hey!"` + `para` | fiel |
| celadon_mart_3f | `TEXT_CELADONMART3F_GAMEBOY_KID3` | `Hã?` | `_CeladonMart3FGameBoyKid3Text`: `"Huh?"` + `para` | fiel |
| fuchsia_city (Chansey) | `TEXT_FUCHSIACITY_CHANSEY` | `!` | `_FuchsiaCityPokemonText`: `"!"` | fiel (grito) |
| fuchsia_city (Voltorb) | `TEXT_FUCHSIACITY_VOLTORB` | `!` | `_FuchsiaCityPokemonText`: `"!"` | fiel (grito) |
| fuchsia_city (Kangaskhan) | `TEXT_FUCHSIACITY_KANGASKHAN` | `!` | `_FuchsiaCityPokemonText`: `"!"` | fiel (grito) |
| fuchsia_city (Slowpoke) | `TEXT_FUCHSIACITY_SLOWPOKE` | `!` | `_FuchsiaCityPokemonText`: `"!"` | fiel (grito) |
| fuchsia_city (Lapras) | `TEXT_FUCHSIACITY_LAPRAS` | `!` | `_FuchsiaCityPokemonText`: `"!"` | fiel (grito) |
| fuchsia_city (Fossil) | `TEXT_FUCHSIACITY_FOSSIL` | `!` | `_FuchsiaCityPokemonText`: `"!"` | fiel (grito) |
| celadon_diner | `TEXT_CELADONDINER_COOK` | `Oi!` | `_CeladonDinerCookText`: `"Hi!"` + `para` | fiel |
| oaks_lab | `TEXT_OAKSLAB_OAK2` | `?` | `_OaksLabOak2Text`: `text "?"` / `done` | fiel ao original |

Observação: `TEXT_CINNABARLABFOSSILROOM_SCIENTIST1` tem `"Olá!"` apenas como
primeira página do script `gen1_cinnabarlabfossilroomscientist1text`; o
restante do diálogo original (`Hiya! I am important...`) está no mesmo script.

O vínculo `TEXT_OAKSLAB_OAK2 → gen1_oakslabentry` foi removido: o Red não
abre a cena de entrada ao falar com o Oak 2; ele responde apenas `?`. A cena
de entrada continua disparada por `onMapEntered` em `gen1_oakslabentry`.
