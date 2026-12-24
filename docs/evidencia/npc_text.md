# Falas de NPCs e placas (hotfix)

Gerado por `python3 tools/audit_npc_text.py`.

- Mapas auditados: **222**.
- NPCs: **814** (433 com falas próprias, 381 sem texto justificados por handler/script).
- Placas: **201** (196 com texto, 5 resolvidas por handler/script).
- Interações sem fala e sem justificativa: **0**.

## Justificativas para NPCs sem texto no mapa

| Mapa | TextId / objeto | Role | Justificativa |
|---|---|---|---|
| `agathas_room` | `TEXT_AGATHASROOM_AGATHA` | trainer | batalha de treinador (fallback) |
| `brunos_room` | `TEXT_BRUNOSROOM_BRUNO` | trainer | batalha de treinador (fallback) |
| `celadon_gym` | `TEXT_CELADONGYM_ERIKA` | trainer | script vinculado ao textId |
| `celadon_gym` | `TEXT_CELADONGYM_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `celadon_gym` | `TEXT_CELADONGYM_BEAUTY1` | trainer | batalha de treinador (fallback) |
| `celadon_gym` | `TEXT_CELADONGYM_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `celadon_gym` | `TEXT_CELADONGYM_BEAUTY2` | trainer | batalha de treinador (fallback) |
| `celadon_gym` | `TEXT_CELADONGYM_COOLTRAINER_F3` | trainer | batalha de treinador (fallback) |
| `celadon_gym` | `TEXT_CELADONGYM_BEAUTY3` | trainer | batalha de treinador (fallback) |
| `celadon_gym` | `TEXT_CELADONGYM_COOLTRAINER_F4` | trainer | batalha de treinador (fallback) |
| `celadon_mansion_roof_house` | `TEXT_CELADONMANSION_ROOF_HOUSE_EEVEE_POKEBALL` | pokeball | script vinculado ao textId |
| `celadon_mart_2f` | `TEXT_CELADONMART2F_CLERK1` | shop | role shop |
| `celadon_mart_2f` | `TEXT_CELADONMART2F_CLERK2` | shop | role shop |
| `celadon_mart_4f` | `TEXT_CELADONMART4F_CLERK` | shop | role shop |
| `celadon_mart_5f` | `TEXT_CELADONMART5F_CLERK1` | shop | role shop |
| `celadon_mart_5f` | `TEXT_CELADONMART5F_CLERK2` | shop | role shop |
| `cerulean_cave_b1f` | `TEXT_CERULEANCAVEB1F_MEWTWO` | talk | encontro estático |
| `cerulean_city` | `TEXT_CERULEANCITY_ROCKET` | trainer | script vinculado ao textId |
| `cerulean_gym` | `TEXT_CERULEANGYM_MISTY` | trainer | script vinculado ao textId |
| `cerulean_gym` | `TEXT_CERULEANGYM_COOLTRAINER_F` | trainer | batalha de treinador (fallback) |
| `cerulean_gym` | `TEXT_CERULEANGYM_SWIMMER` | trainer | batalha de treinador (fallback) |
| `cerulean_mart` | `TEXT_CERULEANMART_CLERK` | shop | role shop |
| `cerulean_trade_house` | `TEXT_CERULEANTRADEHOUSE_GAMBLER` | talk | troca in-game |
| `cinnabar_gym` | `TEXT_CINNABARGYM_BLAINE` | trainer | script vinculado ao textId |
| `cinnabar_gym` | `TEXT_CINNABARGYM_SUPER_NERD1` | trainer | script vinculado ao textId |
| `cinnabar_gym` | `TEXT_CINNABARGYM_SUPER_NERD2` | trainer | script vinculado ao textId |
| `cinnabar_gym` | `TEXT_CINNABARGYM_SUPER_NERD3` | trainer | script vinculado ao textId |
| `cinnabar_gym` | `TEXT_CINNABARGYM_SUPER_NERD4` | trainer | script vinculado ao textId |
| `cinnabar_gym` | `TEXT_CINNABARGYM_SUPER_NERD5` | trainer | script vinculado ao textId |
| `cinnabar_gym` | `TEXT_CINNABARGYM_SUPER_NERD6` | trainer | script vinculado ao textId |
| `cinnabar_gym` | `TEXT_CINNABARGYM_SUPER_NERD7` | trainer | script vinculado ao textId |
| `cinnabar_lab_fossil_room` | `TEXT_CINNABARLABFOSSILROOM_SCIENTIST2` | talk | troca in-game |
| `cinnabar_lab_trade_room` | `TEXT_CINNABARLABTRADEROOM_GRAMPS` | talk | troca in-game |
| `cinnabar_lab_trade_room` | `TEXT_CINNABARLABTRADEROOM_BEAUTY` | talk | troca in-game |
| `cinnabar_mart` | `TEXT_CINNABARMART_CLERK` | shop | role shop |
| `cinnabar_pokecenter` | `TEXT_CINNABARPOKECENTER_LINK_RECEPTIONIST` | talk | handler de runtime |
| `fighting_dojo` | `TEXT_FIGHTINGDOJO_KARATE_MASTER` | trainer | script vinculado ao textId |
| `fighting_dojo` | `TEXT_FIGHTINGDOJO_BLACKBELT1` | trainer | batalha de treinador (fallback) |
| `fighting_dojo` | `TEXT_FIGHTINGDOJO_BLACKBELT2` | trainer | batalha de treinador (fallback) |
| `fighting_dojo` | `TEXT_FIGHTINGDOJO_BLACKBELT3` | trainer | batalha de treinador (fallback) |
| `fighting_dojo` | `TEXT_FIGHTINGDOJO_BLACKBELT4` | trainer | batalha de treinador (fallback) |
| `fuchsia_gym` | `TEXT_FUCHSIAGYM_KOGA` | trainer | script vinculado ao textId |
| `fuchsia_gym` | `TEXT_FUCHSIAGYM_ROCKER1` | trainer | batalha de treinador (fallback) |
| `fuchsia_gym` | `TEXT_FUCHSIAGYM_ROCKER2` | trainer | batalha de treinador (fallback) |
| `fuchsia_gym` | `TEXT_FUCHSIAGYM_ROCKER3` | trainer | batalha de treinador (fallback) |
| `fuchsia_gym` | `TEXT_FUCHSIAGYM_ROCKER4` | trainer | batalha de treinador (fallback) |
| `fuchsia_gym` | `TEXT_FUCHSIAGYM_ROCKER5` | trainer | batalha de treinador (fallback) |
| `fuchsia_gym` | `TEXT_FUCHSIAGYM_ROCKER6` | trainer | batalha de treinador (fallback) |
| `fuchsia_mart` | `TEXT_FUCHSIAMART_CLERK` | shop | role shop |
| `fuchsia_pokecenter` | `TEXT_FUCHSIAPOKECENTER_LINK_RECEPTIONIST` | talk | handler de runtime |
| `game_corner` | `TEXT_GAMECORNER_ROCKET` | trainer | script vinculado ao textId |
| `indigo_plateau_lobby` | `TEXT_INDIGOPLATEAULOBBY_CLERK` | shop | role shop |
| `indigo_plateau_lobby` | `TEXT_INDIGOPLATEAULOBBY_LINK_RECEPTIONIST` | talk | handler de runtime |
| `lances_room` | `TEXT_LANCESROOM_LANCE` | trainer | batalha de treinador (fallback) |
| `lavender_mart` | `TEXT_LAVENDERMART_CLERK` | shop | role shop |
| `loreleis_room` | `TEXT_LORELEISROOM_LORELEI` | trainer | batalha de treinador (fallback) |
| `mt_moon_1f` | `TEXT_MTMOON1F_HIKER` | trainer | batalha de treinador (fallback) |
| `mt_moon_1f` | `TEXT_MTMOON1F_YOUNGSTER1` | trainer | batalha de treinador (fallback) |
| `mt_moon_1f` | `TEXT_MTMOON1F_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `mt_moon_1f` | `TEXT_MTMOON1F_SUPER_NERD` | trainer | batalha de treinador (fallback) |
| `mt_moon_1f` | `TEXT_MTMOON1F_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `mt_moon_1f` | `TEXT_MTMOON1F_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `mt_moon_1f` | `TEXT_MTMOON1F_YOUNGSTER3` | trainer | batalha de treinador (fallback) |
| `mt_moon_b2f` | `TEXT_MTMOONB2F_SUPER_NERD` | trainer | script vinculado ao textId |
| `mt_moon_b2f` | `TEXT_MTMOONB2F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `mt_moon_b2f` | `TEXT_MTMOONB2F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `mt_moon_b2f` | `TEXT_MTMOONB2F_ROCKET3` | trainer | batalha de treinador (fallback) |
| `mt_moon_b2f` | `TEXT_MTMOONB2F_ROCKET4` | trainer | batalha de treinador (fallback) |
| `mt_moon_pokecenter` | `TEXT_MTMOONPOKECENTER_CLIPBOARD` | talk | handler de runtime |
| `mt_moon_pokecenter` | `TEXT_MTMOONPOKECENTER_LINK_RECEPTIONIST` | talk | handler de runtime |
| `oaks_lab` | `TEXT_OAKSLAB_RIVAL` | trainer | script vinculado ao textId |
| `pewter_gym` | `TEXT_PEWTERGYM_BROCK` | trainer | script vinculado ao textId |
| `pewter_gym` | `TEXT_PEWTERGYM_COOLTRAINER_M` | trainer | batalha de treinador (fallback) |
| `pewter_mart` | `TEXT_PEWTERMART_CLERK` | shop | role shop |
| `pewter_pokecenter` | `TEXT_PEWTERPOKECENTER_LINK_RECEPTIONIST` | talk | handler de runtime |
| `pokemon_mansion_1f` | `TEXT_POKEMONMANSION1F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `pokemon_mansion_2f` | `TEXT_POKEMONMANSION2F_SUPER_NERD` | trainer | batalha de treinador (fallback) |
| `pokemon_mansion_3f` | `TEXT_POKEMONMANSION3F_SUPER_NERD` | trainer | batalha de treinador (fallback) |
| `pokemon_mansion_3f` | `TEXT_POKEMONMANSION3F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `pokemon_mansion_b1f` | `TEXT_POKEMONMANSIONB1F_BURGLAR` | trainer | batalha de treinador (fallback) |
| `pokemon_mansion_b1f` | `TEXT_POKEMONMANSIONB1F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_3f` | `TEXT_POKEMONTOWER3F_CHANNELER1` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_3f` | `TEXT_POKEMONTOWER3F_CHANNELER2` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_3f` | `TEXT_POKEMONTOWER3F_CHANNELER3` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_4f` | `TEXT_POKEMONTOWER4F_CHANNELER1` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_4f` | `TEXT_POKEMONTOWER4F_CHANNELER2` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_4f` | `TEXT_POKEMONTOWER4F_CHANNELER3` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_5f` | `TEXT_POKEMONTOWER5F_CHANNELER2` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_5f` | `TEXT_POKEMONTOWER5F_CHANNELER3` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_5f` | `TEXT_POKEMONTOWER5F_CHANNELER4` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_5f` | `TEXT_POKEMONTOWER5F_CHANNELER5` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_6f` | `TEXT_POKEMONTOWER6F_CHANNELER1` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_6f` | `TEXT_POKEMONTOWER6F_CHANNELER2` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_6f` | `TEXT_POKEMONTOWER6F_CHANNELER3` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_7f` | `TEXT_POKEMONTOWER7F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_7f` | `TEXT_POKEMONTOWER7F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_7f` | `TEXT_POKEMONTOWER7F_ROCKET3` | trainer | batalha de treinador (fallback) |
| `pokemon_tower_7f` | `TEXT_POKEMONTOWER7F_GHOST` | talk | handler de runtime |
| `power_plant` | `TEXT_POWERPLANT_VOLTORB1` | talk | handler de runtime |
| `power_plant` | `TEXT_POWERPLANT_VOLTORB2` | talk | handler de runtime |
| `power_plant` | `TEXT_POWERPLANT_VOLTORB3` | talk | encontro estático |
| `power_plant` | `TEXT_POWERPLANT_ELECTRODE1` | talk | encontro estático |
| `power_plant` | `TEXT_POWERPLANT_VOLTORB4` | talk | encontro estático |
| `power_plant` | `TEXT_POWERPLANT_VOLTORB5` | talk | encontro estático |
| `power_plant` | `TEXT_POWERPLANT_ELECTRODE2` | talk | encontro estático |
| `power_plant` | `TEXT_POWERPLANT_VOLTORB6` | talk | encontro estático |
| `power_plant` | `TEXT_POWERPLANT_ZAPDOS` | talk | encontro estático |
| `rock_tunnel_1f` | `TEXT_ROCKTUNNEL1F_HIKER1` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_1f` | `TEXT_ROCKTUNNEL1F_HIKER2` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_1f` | `TEXT_ROCKTUNNEL1F_HIKER3` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_1f` | `TEXT_ROCKTUNNEL1F_SUPER_NERD` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_1f` | `TEXT_ROCKTUNNEL1F_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_1f` | `TEXT_ROCKTUNNEL1F_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_1f` | `TEXT_ROCKTUNNEL1F_COOLTRAINER_F3` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_b1f` | `TEXT_ROCKTUNNELB1F_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_b1f` | `TEXT_ROCKTUNNELB1F_HIKER1` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_b1f` | `TEXT_ROCKTUNNELB1F_SUPER_NERD1` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_b1f` | `TEXT_ROCKTUNNELB1F_SUPER_NERD2` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_b1f` | `TEXT_ROCKTUNNELB1F_HIKER2` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_b1f` | `TEXT_ROCKTUNNELB1F_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_b1f` | `TEXT_ROCKTUNNELB1F_HIKER3` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_b1f` | `TEXT_ROCKTUNNELB1F_SUPER_NERD3` | trainer | batalha de treinador (fallback) |
| `rock_tunnel_pokecenter` | `TEXT_ROCKTUNNELPOKECENTER_LINK_RECEPTIONIST` | talk | handler de runtime |
| `rocket_hideout_b1f` | `TEXT_ROCKETHIDEOUTB1F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b1f` | `TEXT_ROCKETHIDEOUTB1F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b1f` | `TEXT_ROCKETHIDEOUTB1F_ROCKET3` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b1f` | `TEXT_ROCKETHIDEOUTB1F_ROCKET4` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b1f` | `TEXT_ROCKETHIDEOUTB1F_ROCKET5` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b2f` | `TEXT_ROCKETHIDEOUTB2F_ROCKET` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b3f` | `TEXT_ROCKETHIDEOUTB3F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b3f` | `TEXT_ROCKETHIDEOUTB3F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b4f` | `TEXT_ROCKETHIDEOUTB4F_GIOVANNI` | trainer | script vinculado ao textId |
| `rocket_hideout_b4f` | `TEXT_ROCKETHIDEOUTB4F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b4f` | `TEXT_ROCKETHIDEOUTB4F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `rocket_hideout_b4f` | `TEXT_ROCKETHIDEOUTB4F_ROCKET3` | trainer | script vinculado ao textId |
| `route_10` | `TEXT_ROUTE10_SUPER_NERD1` | trainer | batalha de treinador (fallback) |
| `route_10` | `TEXT_ROUTE10_HIKER1` | trainer | batalha de treinador (fallback) |
| `route_10` | `TEXT_ROUTE10_SUPER_NERD2` | trainer | batalha de treinador (fallback) |
| `route_10` | `TEXT_ROUTE10_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_10` | `TEXT_ROUTE10_HIKER2` | trainer | batalha de treinador (fallback) |
| `route_10` | `TEXT_ROUTE10_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_GAMBLER1` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_GAMBLER2` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_YOUNGSTER1` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_SUPER_NERD1` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_GAMBLER3` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_GAMBLER4` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_YOUNGSTER3` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_SUPER_NERD2` | trainer | batalha de treinador (fallback) |
| `route_11` | `TEXT_ROUTE11_YOUNGSTER4` | trainer | batalha de treinador (fallback) |
| `route_12` | `TEXT_ROUTE12_FISHER1` | trainer | batalha de treinador (fallback) |
| `route_12` | `TEXT_ROUTE12_FISHER2` | trainer | batalha de treinador (fallback) |
| `route_12` | `TEXT_ROUTE12_COOLTRAINER_M` | trainer | batalha de treinador (fallback) |
| `route_12` | `TEXT_ROUTE12_SUPER_NERD` | trainer | batalha de treinador (fallback) |
| `route_12` | `TEXT_ROUTE12_FISHER3` | trainer | batalha de treinador (fallback) |
| `route_12` | `TEXT_ROUTE12_FISHER4` | trainer | batalha de treinador (fallback) |
| `route_12` | `TEXT_ROUTE12_FISHER5` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_COOLTRAINER_F3` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_COOLTRAINER_F4` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_BEAUTY1` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_BEAUTY2` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_BIKER` | trainer | batalha de treinador (fallback) |
| `route_13` | `TEXT_ROUTE13_COOLTRAINER_M3` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_COOLTRAINER_M3` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_COOLTRAINER_M4` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_COOLTRAINER_M5` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_COOLTRAINER_M6` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_BIKER1` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_BIKER2` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_BIKER3` | trainer | batalha de treinador (fallback) |
| `route_14` | `TEXT_ROUTE14_BIKER4` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_BEAUTY1` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_BEAUTY2` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_BIKER1` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_BIKER2` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_COOLTRAINER_F3` | trainer | batalha de treinador (fallback) |
| `route_15` | `TEXT_ROUTE15_COOLTRAINER_F4` | trainer | batalha de treinador (fallback) |
| `route_16` | `TEXT_ROUTE16_BIKER1` | trainer | batalha de treinador (fallback) |
| `route_16` | `TEXT_ROUTE16_BIKER2` | trainer | batalha de treinador (fallback) |
| `route_16` | `TEXT_ROUTE16_BIKER3` | trainer | batalha de treinador (fallback) |
| `route_16` | `TEXT_ROUTE16_BIKER4` | trainer | batalha de treinador (fallback) |
| `route_16` | `TEXT_ROUTE16_BIKER5` | trainer | batalha de treinador (fallback) |
| `route_16` | `TEXT_ROUTE16_BIKER6` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER1` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER2` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER3` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER4` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER5` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER6` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER7` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER8` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER9` | trainer | batalha de treinador (fallback) |
| `route_17` | `TEXT_ROUTE17_BIKER10` | trainer | batalha de treinador (fallback) |
| `route_18` | `TEXT_ROUTE18_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `route_18` | `TEXT_ROUTE18_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `route_18` | `TEXT_ROUTE18_COOLTRAINER_M3` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_SWIMMER1` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_SWIMMER2` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_SWIMMER3` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_SWIMMER4` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_SWIMMER5` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_SWIMMER6` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_SWIMMER7` | trainer | batalha de treinador (fallback) |
| `route_19` | `TEXT_ROUTE19_SWIMMER8` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER1` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER2` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER3` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER4` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER5` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER6` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_COOLTRAINER_M` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER7` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER8` | trainer | batalha de treinador (fallback) |
| `route_20` | `TEXT_ROUTE20_SWIMMER9` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_FISHER1` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_FISHER2` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_SWIMMER1` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_SWIMMER2` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_SWIMMER3` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_SWIMMER4` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_SWIMMER5` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_FISHER3` | trainer | batalha de treinador (fallback) |
| `route_21` | `TEXT_ROUTE21_FISHER4` | trainer | batalha de treinador (fallback) |
| `route_23` | `TEXT_ROUTE23_GUARD1` | talk | handler de runtime |
| `route_23` | `TEXT_ROUTE23_GUARD2` | talk | handler de runtime |
| `route_24` | `TEXT_ROUTE24_COOLTRAINER_M1` | trainer | script vinculado ao textId |
| `route_24` | `TEXT_ROUTE24_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `route_24` | `TEXT_ROUTE24_COOLTRAINER_M3` | trainer | batalha de treinador (fallback) |
| `route_24` | `TEXT_ROUTE24_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_24` | `TEXT_ROUTE24_YOUNGSTER1` | trainer | batalha de treinador (fallback) |
| `route_24` | `TEXT_ROUTE24_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_24` | `TEXT_ROUTE24_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_YOUNGSTER1` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_COOLTRAINER_M` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_YOUNGSTER3` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_HIKER1` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_HIKER2` | trainer | batalha de treinador (fallback) |
| `route_25` | `TEXT_ROUTE25_HIKER3` | trainer | batalha de treinador (fallback) |
| `route_2_trade_house` | `TEXT_ROUTE2TRADEHOUSE_GAMEBOY_KID` | talk | troca in-game |
| `route_3` | `TEXT_ROUTE3_YOUNGSTER1` | trainer | batalha de treinador (fallback) |
| `route_3` | `TEXT_ROUTE3_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `route_3` | `TEXT_ROUTE3_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_3` | `TEXT_ROUTE3_YOUNGSTER3` | trainer | batalha de treinador (fallback) |
| `route_3` | `TEXT_ROUTE3_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_3` | `TEXT_ROUTE3_YOUNGSTER4` | trainer | batalha de treinador (fallback) |
| `route_3` | `TEXT_ROUTE3_YOUNGSTER5` | trainer | batalha de treinador (fallback) |
| `route_3` | `TEXT_ROUTE3_COOLTRAINER_F3` | trainer | batalha de treinador (fallback) |
| `route_4` | `TEXT_ROUTE4_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_6` | `TEXT_ROUTE6_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `route_6` | `TEXT_ROUTE6_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_6` | `TEXT_ROUTE6_YOUNGSTER1` | trainer | batalha de treinador (fallback) |
| `route_6` | `TEXT_ROUTE6_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `route_6` | `TEXT_ROUTE6_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_6` | `TEXT_ROUTE6_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_SUPER_NERD1` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_GAMBLER1` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_SUPER_NERD2` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_SUPER_NERD3` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_COOLTRAINER_F3` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_GAMBLER2` | trainer | batalha de treinador (fallback) |
| `route_8` | `TEXT_ROUTE8_COOLTRAINER_F4` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_HIKER1` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_HIKER2` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_YOUNGSTER1` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_HIKER3` | trainer | batalha de treinador (fallback) |
| `route_9` | `TEXT_ROUTE9_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `saffron_gym` | `TEXT_SAFFRONGYM_SABRINA` | trainer | script vinculado ao textId |
| `saffron_gym` | `TEXT_SAFFRONGYM_CHANNELER1` | trainer | batalha de treinador (fallback) |
| `saffron_gym` | `TEXT_SAFFRONGYM_YOUNGSTER1` | trainer | batalha de treinador (fallback) |
| `saffron_gym` | `TEXT_SAFFRONGYM_CHANNELER2` | trainer | batalha de treinador (fallback) |
| `saffron_gym` | `TEXT_SAFFRONGYM_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `saffron_gym` | `TEXT_SAFFRONGYM_CHANNELER3` | trainer | batalha de treinador (fallback) |
| `saffron_gym` | `TEXT_SAFFRONGYM_YOUNGSTER3` | trainer | batalha de treinador (fallback) |
| `saffron_gym` | `TEXT_SAFFRONGYM_YOUNGSTER4` | trainer | batalha de treinador (fallback) |
| `saffron_mart` | `TEXT_SAFFRONMART_CLERK` | shop | role shop |
| `saffron_pokecenter` | `TEXT_SAFFRONPOKECENTER_LINK_RECEPTIONIST` | talk | handler de runtime |
| `seafoam_islands_b4f` | `TEXT_SEAFOAMISLANDSB4F_ARTICUNO` | talk | encontro estático |
| `silph_co_10f` | `TEXT_SILPHCO10F_ROCKET` | trainer | batalha de treinador (fallback) |
| `silph_co_10f` | `TEXT_SILPHCO10F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `silph_co_11f` | `TEXT_SILPHCO11F_GIOVANNI` | trainer | script vinculado ao textId |
| `silph_co_11f` | `TEXT_SILPHCO11F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `silph_co_11f` | `TEXT_SILPHCO11F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `silph_co_2f` | `TEXT_SILPHCO2F_SCIENTIST1` | trainer | batalha de treinador (fallback) |
| `silph_co_2f` | `TEXT_SILPHCO2F_SCIENTIST2` | trainer | batalha de treinador (fallback) |
| `silph_co_2f` | `TEXT_SILPHCO2F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `silph_co_2f` | `TEXT_SILPHCO2F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `silph_co_3f` | `TEXT_SILPHCO3F_ROCKET` | trainer | batalha de treinador (fallback) |
| `silph_co_3f` | `TEXT_SILPHCO3F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `silph_co_4f` | `TEXT_SILPHCO4F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `silph_co_4f` | `TEXT_SILPHCO4F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `silph_co_4f` | `TEXT_SILPHCO4F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `silph_co_5f` | `TEXT_SILPHCO5F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `silph_co_5f` | `TEXT_SILPHCO5F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `silph_co_5f` | `TEXT_SILPHCO5F_ROCKER` | trainer | batalha de treinador (fallback) |
| `silph_co_5f` | `TEXT_SILPHCO5F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `silph_co_6f` | `TEXT_SILPHCO6F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `silph_co_6f` | `TEXT_SILPHCO6F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `silph_co_6f` | `TEXT_SILPHCO6F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `silph_co_7f` | `TEXT_SILPHCO7F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `silph_co_7f` | `TEXT_SILPHCO7F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `silph_co_7f` | `TEXT_SILPHCO7F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `silph_co_7f` | `TEXT_SILPHCO7F_ROCKET3` | trainer | batalha de treinador (fallback) |
| `silph_co_8f` | `TEXT_SILPHCO8F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `silph_co_8f` | `TEXT_SILPHCO8F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `silph_co_8f` | `TEXT_SILPHCO8F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `silph_co_9f` | `TEXT_SILPHCO9F_ROCKET1` | trainer | batalha de treinador (fallback) |
| `silph_co_9f` | `TEXT_SILPHCO9F_SCIENTIST` | trainer | batalha de treinador (fallback) |
| `silph_co_9f` | `TEXT_SILPHCO9F_ROCKET2` | trainer | batalha de treinador (fallback) |
| `ss_anne_1f_rooms` | `TEXT_SSANNE1FROOMS_GENTLEMAN1` | trainer | batalha de treinador (fallback) |
| `ss_anne_1f_rooms` | `TEXT_SSANNE1FROOMS_GENTLEMAN2` | trainer | batalha de treinador (fallback) |
| `ss_anne_1f_rooms` | `TEXT_SSANNE1FROOMS_YOUNGSTER` | trainer | batalha de treinador (fallback) |
| `ss_anne_1f_rooms` | `TEXT_SSANNE1FROOMS_COOLTRAINER_F` | trainer | batalha de treinador (fallback) |
| `ss_anne_2f` | `TEXT_SSANNE2F_RIVAL` | trainer | script vinculado ao textId |
| `ss_anne_2f_rooms` | `TEXT_SSANNE2FROOMS_GENTLEMAN1` | trainer | batalha de treinador (fallback) |
| `ss_anne_2f_rooms` | `TEXT_SSANNE2FROOMS_FISHER` | trainer | batalha de treinador (fallback) |
| `ss_anne_2f_rooms` | `TEXT_SSANNE2FROOMS_GENTLEMAN2` | trainer | batalha de treinador (fallback) |
| `ss_anne_2f_rooms` | `TEXT_SSANNE2FROOMS_COOLTRAINER_F` | trainer | batalha de treinador (fallback) |
| `ss_anne_b1f_rooms` | `TEXT_SSANNEB1FROOMS_SAILOR1` | trainer | batalha de treinador (fallback) |
| `ss_anne_b1f_rooms` | `TEXT_SSANNEB1FROOMS_SAILOR2` | trainer | batalha de treinador (fallback) |
| `ss_anne_b1f_rooms` | `TEXT_SSANNEB1FROOMS_SAILOR3` | trainer | batalha de treinador (fallback) |
| `ss_anne_b1f_rooms` | `TEXT_SSANNEB1FROOMS_SAILOR4` | trainer | batalha de treinador (fallback) |
| `ss_anne_b1f_rooms` | `TEXT_SSANNEB1FROOMS_SAILOR5` | trainer | batalha de treinador (fallback) |
| `ss_anne_b1f_rooms` | `TEXT_SSANNEB1FROOMS_FISHER` | trainer | batalha de treinador (fallback) |
| `ss_anne_bow` | `TEXT_SSANNEBOW_SAILOR2` | trainer | batalha de treinador (fallback) |
| `ss_anne_bow` | `TEXT_SSANNEBOW_SAILOR3` | trainer | batalha de treinador (fallback) |
| `underground_path_route_5` | `TEXT_UNDERGROUNDPATHROUTE5_LITTLE_GIRL` | talk | troca in-game |
| `vermilion_gym` | `TEXT_VERMILIONGYM_LT_SURGE` | trainer | script vinculado ao textId |
| `vermilion_gym` | `TEXT_VERMILIONGYM_GENTLEMAN` | trainer | batalha de treinador (fallback) |
| `vermilion_gym` | `TEXT_VERMILIONGYM_SUPER_NERD` | trainer | batalha de treinador (fallback) |
| `vermilion_gym` | `TEXT_VERMILIONGYM_SAILOR` | trainer | batalha de treinador (fallback) |
| `vermilion_mart` | `TEXT_VERMILIONMART_CLERK` | shop | role shop |
| `vermilion_pokecenter` | `TEXT_VERMILIONPOKECENTER_LINK_RECEPTIONIST` | talk | handler de runtime |
| `vermilion_trade_house` | `TEXT_VERMILIONTRADEHOUSE_LITTLE_GIRL` | talk | troca in-game |
| `victory_road_1f` | `TEXT_VICTORYROAD1F_COOLTRAINER_F` | trainer | batalha de treinador (fallback) |
| `victory_road_1f` | `TEXT_VICTORYROAD1F_COOLTRAINER_M` | trainer | batalha de treinador (fallback) |
| `victory_road_2f` | `TEXT_VICTORYROAD2F_HIKER` | trainer | batalha de treinador (fallback) |
| `victory_road_2f` | `TEXT_VICTORYROAD2F_SUPER_NERD1` | trainer | batalha de treinador (fallback) |
| `victory_road_2f` | `TEXT_VICTORYROAD2F_COOLTRAINER_M` | trainer | batalha de treinador (fallback) |
| `victory_road_2f` | `TEXT_VICTORYROAD2F_SUPER_NERD2` | trainer | batalha de treinador (fallback) |
| `victory_road_2f` | `TEXT_VICTORYROAD2F_SUPER_NERD3` | trainer | batalha de treinador (fallback) |
| `victory_road_2f` | `TEXT_VICTORYROAD2F_MOLTRES` | talk | encontro estático |
| `victory_road_3f` | `TEXT_VICTORYROAD3F_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `victory_road_3f` | `TEXT_VICTORYROAD3F_COOLTRAINER_F1` | trainer | batalha de treinador (fallback) |
| `victory_road_3f` | `TEXT_VICTORYROAD3F_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `victory_road_3f` | `TEXT_VICTORYROAD3F_COOLTRAINER_F2` | trainer | batalha de treinador (fallback) |
| `viridian_forest` | `TEXT_VIRIDIANFOREST_YOUNGSTER2` | trainer | batalha de treinador (fallback) |
| `viridian_forest` | `TEXT_VIRIDIANFOREST_YOUNGSTER3` | trainer | batalha de treinador (fallback) |
| `viridian_forest` | `TEXT_VIRIDIANFOREST_YOUNGSTER4` | trainer | batalha de treinador (fallback) |
| `viridian_gym` | `TEXT_VIRIDIANGYM_GIOVANNI` | trainer | script vinculado ao textId |
| `viridian_gym` | `TEXT_VIRIDIANGYM_COOLTRAINER_M1` | trainer | batalha de treinador (fallback) |
| `viridian_gym` | `TEXT_VIRIDIANGYM_HIKER1` | trainer | batalha de treinador (fallback) |
| `viridian_gym` | `TEXT_VIRIDIANGYM_ROCKER1` | trainer | batalha de treinador (fallback) |
| `viridian_gym` | `TEXT_VIRIDIANGYM_HIKER2` | trainer | batalha de treinador (fallback) |
| `viridian_gym` | `TEXT_VIRIDIANGYM_COOLTRAINER_M2` | trainer | batalha de treinador (fallback) |
| `viridian_gym` | `TEXT_VIRIDIANGYM_HIKER3` | trainer | batalha de treinador (fallback) |
| `viridian_gym` | `TEXT_VIRIDIANGYM_ROCKER2` | trainer | batalha de treinador (fallback) |
| `viridian_gym` | `TEXT_VIRIDIANGYM_COOLTRAINER_M3` | trainer | batalha de treinador (fallback) |
| `viridian_mart` | `TEXT_VIRIDIANMART_CLERK` | shop | script vinculado ao textId |
| `viridian_pokecenter` | `TEXT_VIRIDIANPOKECENTER_LINK_RECEPTIONIST` | talk | handler de runtime |

## Resumo das justificativas

| Motivo | Total |
|---|---:|
| batalha de treinador (fallback) | 309 |
| script vinculado ao textId | 27 |
| handler de runtime | 15 |
| role shop | 13 |
| encontro estático | 10 |
| troca in-game | 7 |
