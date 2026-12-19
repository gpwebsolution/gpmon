# NPCs e sprites do jogador (Fase 5 V4)

- Sprites de NPC no manifesto: **67**.
- Mapas com NPC: **200**; NPCs: **815**; sprites usados: **66**.
- Paleta dos NPCs: os 3 tons opacos fixos do gerador (`#181818`, `#885030`, `#F8D8A8`), como no overworld do Red (paleta única; o original não varia por instância).
- Jogador (COR): `PAL_REDMON` (`#FFEFFF`, `#FFA55A`, `#D65231`, `#181010`) em `red_walk`, `red_bike`, `red_surf` e pesca; no VERDE o PNG DMG original.

## Repetições do mesmo sprite no mesmo mapa

Repetições são esperadas no Red (mesmo sprite reutilizado); o audit confirma que não há sprite fora do manifesto nem cor fora da paleta fixa de overworld.

| Mapa | Sprite | Vezes |
|---|---|---:|
| `route_17` | `biker` | 10 |
| `route_20` | `swimmer` | 9 |
| `saffron_city` | `rocket` | 9 |
| `power_plant` | `poke_ball` | 8 |
| `route_19` | `swimmer` | 8 |
| `cinnabar_gym` | `super_nerd` | 7 |
| `ss_anne_kitchen` | `cook` | 7 |
| `fuchsia_gym` | `rocker` | 6 |
| `route_14` | `cooltrainer_m` | 6 |
| `route_16` | `biker` | 6 |
| `seafoam_islands_b3f` | `boulder` | 6 |
| `fighting_dojo` | `hiker` | 5 |
| `pokemon_tower_5f` | `channeler` | 5 |
| `rocket_hideout_b1f` | `rocket` | 5 |
| `route_12` | `fisher` | 5 |
| `route_21` | `swimmer` | 5 |
| `route_23` | `guard` | 5 |
| `route_3` | `youngster` | 5 |
| `ss_anne_2f_rooms` | `gentleman` | 5 |
| `ss_anne_b1f_rooms` | `sailor` | 5 |
| `viridian_forest` | `youngster` | 5 |
| `celadon_gym` | `cooltrainer_f` | 4 |
| `mt_moon_b2f` | `rocket` | 4 |
| `route_11` | `gambler` | 4 |
| `route_11` | `youngster` | 4 |
| `route_13` | `cooltrainer_f` | 4 |
| `route_14` | `biker` | 4 |
| `route_15` | `cooltrainer_f` | 4 |
| `route_21` | `fisher` | 4 |
| `route_8` | `cooltrainer_f` | 4 |
| `saffron_gym` | `youngster` | 4 |
| `victory_road_3f` | `boulder` | 4 |
| `celadon_city` | `gramps` | 3 |
| `celadon_gym` | `beauty` | 3 |
| `celadon_mart_3f` | `gameboy_kid` | 3 |
| `cerulean_city` | `super_nerd` | 3 |
| `fuchsia_meeting_room` | `safari_zone_worker` | 3 |
| `mt_moon_1f` | `youngster` | 3 |
| `museum_1f` | `scientist` | 3 |
| `oaks_lab` | `poke_ball` | 3 |
| `pokemon_tower_3f` | `channeler` | 3 |
| `pokemon_tower_4f` | `channeler` | 3 |
| `pokemon_tower_6f` | `channeler` | 3 |
| `pokemon_tower_7f` | `rocket` | 3 |
| `rock_tunnel_1f` | `hiker` | 3 |
| `rock_tunnel_1f` | `cooltrainer_f` | 3 |
| `rock_tunnel_b1f` | `hiker` | 3 |
| `rock_tunnel_b1f` | `super_nerd` | 3 |
| `rocket_hideout_b4f` | `rocket` | 3 |
| `route_13` | `cooltrainer_m` | 3 |
| `route_18` | `cooltrainer_m` | 3 |
| `route_24` | `cooltrainer_m` | 3 |
| `route_25` | `youngster` | 3 |
| `route_25` | `hiker` | 3 |
| `route_3` | `cooltrainer_f` | 3 |
| `route_8` | `super_nerd` | 3 |
| `route_9` | `hiker` | 3 |
| `saffron_gym` | `channeler` | 3 |
| `silph_co_5f` | `clipboard` | 3 |
| `silph_co_6f` | `silph_worker_m` | 3 |
| `silph_co_7f` | `silph_worker_m` | 3 |
| `silph_co_7f` | `rocket` | 3 |
| `ss_anne_1f_rooms` | `gentleman` | 3 |
| `ss_anne_bow` | `sailor` | 3 |
| `victory_road_1f` | `boulder` | 3 |
| `victory_road_2f` | `super_nerd` | 3 |
| `victory_road_2f` | `boulder` | 3 |
| `viridian_gym` | `cooltrainer_m` | 3 |
| `viridian_gym` | `hiker` | 3 |
| `bills_house` | `super_nerd` | 2 |
| `blues_house` | `daisy` | 2 |
| `celadon_city` | `rocket` | 2 |
| `celadon_mansion_1f` | `monster` | 2 |
| `celadon_mart_2f` | `clerk` | 2 |
| `celadon_mart_5f` | `clerk` | 2 |
| `cerulean_city` | `guard` | 2 |
| `cerulean_city` | `cooltrainer_f` | 2 |
| `cinnabar_lab_fossil_room` | `scientist` | 2 |
| `cinnabar_lab_metronome_room` | `scientist` | 2 |
| `copycats_house_2f` | `bird` | 2 |
| `fighting_dojo` | `poke_ball` | 2 |
| `fuchsia_city` | `youngster` | 2 |
| `fuchsia_city` | `monster` | 2 |
| `game_corner` | `beauty` | 2 |
| `game_corner` | `clerk` | 2 |
| `mr_fujis_house` | `monster` | 2 |
| `mt_moon_1f` | `cooltrainer_f` | 2 |
| `mt_moon_b2f` | `fossil` | 2 |
| `oaks_lab` | `oak` | 2 |
| `oaks_lab` | `pokedex` | 2 |
| `oaks_lab` | `scientist` | 2 |
| `pewter_city` | `super_nerd` | 2 |
| `pokemon_mansion_2f` | `pokedex` | 2 |
| `rock_tunnel_b1f` | `cooltrainer_f` | 2 |
| `rocket_hideout_b3f` | `rocket` | 2 |
| `route_1` | `youngster` | 2 |
| `route_10` | `super_nerd` | 2 |
| `route_10` | `hiker` | 2 |
| `route_10` | `cooltrainer_f` | 2 |
| `route_11` | `super_nerd` | 2 |
| `route_13` | `beauty` | 2 |
| `route_15` | `cooltrainer_m` | 2 |
| `route_15` | `beauty` | 2 |
| `route_15` | `biker` | 2 |
| `route_19` | `cooltrainer_m` | 2 |
| `route_22` | `blue` | 2 |
| `route_23` | `swimmer` | 2 |
| `route_24` | `cooltrainer_f` | 2 |
| `route_24` | `youngster` | 2 |
| `route_25` | `cooltrainer_f` | 2 |
| `route_4` | `cooltrainer_f` | 2 |
| `route_6` | `cooltrainer_m` | 2 |
| `route_6` | `cooltrainer_f` | 2 |
| `route_6` | `youngster` | 2 |
| `route_8` | `gambler` | 2 |
| `route_9` | `cooltrainer_f` | 2 |
| `route_9` | `cooltrainer_m` | 2 |
| `route_9` | `youngster` | 2 |
| `safari_zone_gate` | `safari_zone_worker` | 2 |
| `seafoam_islands_1f` | `boulder` | 2 |
| `seafoam_islands_b1f` | `boulder` | 2 |
| `seafoam_islands_b2f` | `boulder` | 2 |
| `seafoam_islands_b4f` | `boulder` | 2 |
| `silph_co_11f` | `rocket` | 2 |
| `silph_co_2f` | `scientist` | 2 |
| `silph_co_2f` | `rocket` | 2 |
| `silph_co_4f` | `rocket` | 2 |
| `silph_co_5f` | `rocket` | 2 |
| `silph_co_6f` | `silph_worker_f` | 2 |
| `silph_co_6f` | `rocket` | 2 |
| `silph_co_8f` | `rocket` | 2 |
| `silph_co_9f` | `rocket` | 2 |
| `ss_anne_1f_rooms` | `girl` | 2 |
| `vermilion_city` | `gambler` | 2 |
| `vermilion_city` | `sailor` | 2 |
| `victory_road_3f` | `cooltrainer_m` | 2 |
| `victory_road_3f` | `cooltrainer_f` | 2 |
| `viridian_city` | `youngster` | 2 |
| `viridian_city` | `gambler` | 2 |
| `viridian_gym` | `rocker` | 2 |

Repetições encontradas: **140** (em 86 mapas).

Resultado: **OK**.
