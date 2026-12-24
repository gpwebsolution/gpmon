# Cobertura dos scripts de texto do Red

Gerado por `python3 tools/audit_script_coverage.py --pokered /tmp/pokered`.

- Entradas `dw_const`: **1210**.
- TextIds únicos: **1210**.
- Rótulos únicos: **1029**.
- Entradas com objeto de mapa: **1118**; auxiliares sem objeto: **92**.
- TextIds de mapa sem rotina no pokered: **1**.
- Corpos não resolvidos: **0**.
- Rotinas ausentes: **0** (0 justificadas, 0 sem justificativa).
- Divergências: **0**.

## Cobertura por categoria

| Categoria | Total |
|---|---:|
| `generico_texto_simples` | 524 |
| `generico_treinador` | 306 |
| `ligado_script` | 145 |
| `generico_item` | 105 |
| `ligado_runtime` | 68 |
| `generico_loja` | 13 |
| `generico_enfermeira` | 12 |
| `generico_estatico` | 12 |
| `nao_aplicavel_cabo` | 12 |
| `generico_trade` | 9 |
| `ligado_premio` | 3 |
| `generico_pc` | 1 |

## Critério de classificação

- `ligado_script`: textId com vínculo em `script_bindings.json`.
- `ligado_runtime`: textId referenciado no runtime Dart ou atendido por handler de mapa/sprite (Safari, Mansão, fantasma).
- `ligado_premio`: vendedor de prêmios do Cassino.
- `generico_treinador`: rotina que chama o helper `TalkToTrainer` (batalha e falas vêm de `trainer_instances.json`).
- `generico_item`: rotina `PickUpItemText` (itens de mapa).
- `generico_loja`: macro `script_mart`.
- `generico_enfermeira`: macro `script_pokecenter_nurse`.
- `nao_aplicavel_cabo`: macro `script_cable_club_receptionist` (link/cabo não existe no single-player).
- `generico_trade`: troca in-game de `trades.json`.
- `generico_estatico`: objeto com `staticSpecies` no mapa.
- `generico_pc`: macro `script_bills_pc`.
- `generico_texto_simples`: rotina sem efeitos colaterais além de exibir texto; usa as `lines` do mapa.
- `ausente`: rotina com lógica não coberta; só passa com justificativa em `docs/DECISOES.md` ou `docs/BUGS_ORIGINAIS.md`.

## TextIds de mapa sem rotina no pokered

| TextId | Situação | Classificação |
|---|---|---|
| `TEXT_POKEMONTOWER7F_GHOST` | handler por mapa/sprite no runtime | sem rotina |

## Inventário em ordem de jogo

| # | Origem | TextId | Rótulo | Categoria | Notas |
|---:|---|---|---|---|---|
| 1 | pallet_town@13,13 | `TEXT_PALLETTOWN_OAKSLAB_SIGN` | `PalletTownOaksLabSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 2 | pallet_town@7,9 | `TEXT_PALLETTOWN_SIGN` | `PalletTownSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 3 | pallet_town@3,5 | `TEXT_PALLETTOWN_PLAYERSHOUSE_SIGN` | `PalletTownPlayersHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 4 | pallet_town@11,5 | `TEXT_PALLETTOWN_RIVALSHOUSE_SIGN` | `PalletTownRivalsHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 5 | pallet_town@8,5 | `TEXT_PALLETTOWN_OAK` | `PalletTownOakText` | `ligado_script` | script `gen1_pallettownoak` |
| 6 | pallet_town@3,8 | `TEXT_PALLETTOWN_GIRL` | `PalletTownGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 7 | pallet_town@11,14 | `TEXT_PALLETTOWN_FISHER` | `PalletTownFisherText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 8 | viridian_city@17,17 | `TEXT_VIRIDIANCITY_SIGN` | `ViridianCitySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 9 | viridian_city@19,1 | `TEXT_VIRIDIANCITY_TRAINER_TIPS1` | `ViridianCityTrainerTips1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 10 | viridian_city@21,29 | `TEXT_VIRIDIANCITY_TRAINER_TIPS2` | `ViridianCityTrainerTips2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 11 | viridian_city@30,19 | `TEXT_VIRIDIANCITY_MART_SIGN` | `MartSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 12 | viridian_city@24,25 | `TEXT_VIRIDIANCITY_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 13 | viridian_city@27,7 | `TEXT_VIRIDIANCITY_GYM_SIGN` | `ViridianCityGymSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 14 | viridian_city@13,20 | `TEXT_VIRIDIANCITY_YOUNGSTER1` | `ViridianCityYoungster1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 15 | viridian_city@30,8 | `TEXT_VIRIDIANCITY_GAMBLER1` | `ViridianCityGambler1Text` | `ligado_runtime` | referência literal no runtime |
| 16 | viridian_city@30,25 | `TEXT_VIRIDIANCITY_YOUNGSTER2` | `ViridianCityYoungster2Text` | `ligado_runtime` | referência literal no runtime |
| 17 | viridian_city@17,9 | `TEXT_VIRIDIANCITY_GIRL` | `ViridianCityGirlText` | `ligado_runtime` | referência literal no runtime |
| 18 | viridian_city@18,9 | `TEXT_VIRIDIANCITY_OLD_MAN_SLEEPY` | `ViridianCityOldManSleepyText` | `ligado_runtime` | referência literal no runtime |
| 19 | viridian_city@6,23 | `TEXT_VIRIDIANCITY_FISHER` | `ViridianCityFisherText` | `ligado_script` | script `gen1_viridiancityfishertext` |
| 20 | viridian_city@17,5 | `TEXT_VIRIDIANCITY_OLD_MAN` | `ViridianCityOldManText` | `ligado_runtime` | referência literal no runtime |
| 21 | aux:ViridianCity.asm | `TEXT_VIRIDIANCITY_GYM_LOCKED` | `ViridianCityGymLockedText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 22 | aux:ViridianCity.asm | `TEXT_VIRIDIANCITY_OLD_MAN_YOU_NEED_TO_WEAKEN_THE_TARGET` | `ViridianCityOldManYouNeedToWeakenTheTargetText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 23 | pewter_city@19,29 | `TEXT_PEWTERCITY_TRAINER_TIPS` | `PewterCityTrainerTipsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 24 | pewter_city@33,19 | `TEXT_PEWTERCITY_POLICE_NOTICE_SIGN` | `PewterCityPoliceNoticeSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 25 | pewter_city@24,17 | `TEXT_PEWTERCITY_MART_SIGN` | `MartSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 26 | pewter_city@14,25 | `TEXT_PEWTERCITY_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 27 | pewter_city@15,9 | `TEXT_PEWTERCITY_MUSEUM_SIGN` | `PewterCityMuseumSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 28 | pewter_city@11,17 | `TEXT_PEWTERCITY_GYM_SIGN` | `PewterCityGymSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 29 | pewter_city@25,23 | `TEXT_PEWTERCITY_SIGN` | `PewterCitySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 30 | pewter_city@8,15 | `TEXT_PEWTERCITY_COOLTRAINER_F` | `PewterCityCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 31 | pewter_city@17,25 | `TEXT_PEWTERCITY_COOLTRAINER_M` | `PewterCityCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 32 | pewter_city@27,17 | `TEXT_PEWTERCITY_SUPER_NERD1` | `PewterCitySuperNerd1Text` | `ligado_runtime` | referência literal no runtime |
| 33 | pewter_city@26,25 | `TEXT_PEWTERCITY_SUPER_NERD2` | `PewterCitySuperNerd2Text` | `ligado_runtime` | referência literal no runtime |
| 34 | pewter_city@35,16 | `TEXT_PEWTERCITY_YOUNGSTER` | `PewterCityYoungsterText` | `ligado_runtime` | referência literal no runtime |
| 35 | aux:PewterCity.asm | `TEXT_PEWTERCITY_SUPER_NERD1_ITS_RIGHT_HERE` | `PewterCitySuperNerd1ItsRightHereText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 36 | aux:PewterCity.asm | `TEXT_PEWTERCITY_YOUNGSTER_GO_TAKE_ON_BROCK` | `PewterCityYoungsterGoTakeOnBrockText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 37 | cerulean_city@23,19 | `TEXT_CERULEANCITY_SIGN` | `CeruleanCitySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 38 | cerulean_city@17,29 | `TEXT_CERULEANCITY_TRAINER_TIPS` | `CeruleanCityTrainerTipsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 39 | cerulean_city@26,25 | `TEXT_CERULEANCITY_MART_SIGN` | `MartSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 40 | cerulean_city@20,17 | `TEXT_CERULEANCITY_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 41 | cerulean_city@11,25 | `TEXT_CERULEANCITY_BIKESHOP_SIGN` | `CeruleanCityBikeShopSign` | `generico_texto_simples` | texto sem efeitos colaterais |
| 42 | cerulean_city@27,21 | `TEXT_CERULEANCITY_GYM_SIGN` | `CeruleanCityGymSign` | `generico_texto_simples` | texto sem efeitos colaterais |
| 43 | cerulean_city@20,2 | `TEXT_CERULEANCITY_RIVAL` | `CeruleanCityRivalText` | `ligado_script` | script `gen1_ceruleancityrival` |
| 44 | cerulean_city@30,8 | `TEXT_CERULEANCITY_ROCKET` | `CeruleanCityRocketText` | `ligado_script` | script `gen1_ceruleancityrockettext` |
| 45 | cerulean_city@31,20 | `TEXT_CERULEANCITY_COOLTRAINER_M` | `CeruleanCityCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 46 | cerulean_city@15,18 | `TEXT_CERULEANCITY_SUPER_NERD1` | `CeruleanCitySuperNerd1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 47 | cerulean_city@9,21 | `TEXT_CERULEANCITY_SUPER_NERD2` | `CeruleanCitySuperNerd2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 48 | cerulean_city@28,12 | `TEXT_CERULEANCITY_GUARD1` | `CeruleanCityGuardText` | `ligado_runtime` | referência literal no runtime |
| 49 | cerulean_city@29,26 | `TEXT_CERULEANCITY_COOLTRAINER_F1` | `CeruleanCityCooltrainerF1Text` | `ligado_script` | script `gen1_ceruleancitycooltrainerf1text` |
| 50 | cerulean_city@28,26 | `TEXT_CERULEANCITY_SLOWBRO` | `CeruleanCitySlowbroText` | `ligado_script` | script `gen1_ceruleancityslowbrotext` |
| 51 | cerulean_city@9,27 | `TEXT_CERULEANCITY_COOLTRAINER_F2` | `CeruleanCityCooltrainerF2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 52 | cerulean_city@4,12 | `TEXT_CERULEANCITY_SUPER_NERD3` | `CeruleanCitySuperNerd3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 53 | cerulean_city@27,12 | `TEXT_CERULEANCITY_GUARD2` | `CeruleanCityGuardText` | `ligado_runtime` | referência literal no runtime |
| 54 | lavender_town@11,9 | `TEXT_LAVENDERTOWN_SIGN` | `LavenderTownSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 55 | lavender_town@9,3 | `TEXT_LAVENDERTOWN_SILPH_SCOPE_SIGN` | `LavenderTownSilphScopeSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 56 | lavender_town@16,13 | `TEXT_LAVENDERTOWN_MART_SIGN` | `MartSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 57 | lavender_town@4,5 | `TEXT_LAVENDERTOWN_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 58 | lavender_town@5,9 | `TEXT_LAVENDERTOWN_POKEMON_HOUSE_SIGN` | `LavenderTownPokemonHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 59 | lavender_town@17,7 | `TEXT_LAVENDERTOWN_POKEMON_TOWER_SIGN` | `LavenderTownPokemonTowerSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 60 | lavender_town@15,9 | `TEXT_LAVENDERTOWN_LITTLE_GIRL` | `LavenderTownLittleGirlText` | `ligado_runtime` | referência literal no runtime |
| 61 | lavender_town@9,10 | `TEXT_LAVENDERTOWN_COOLTRAINER_M` | `LavenderTownCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 62 | lavender_town@8,7 | `TEXT_LAVENDERTOWN_SUPER_NERD` | `LavenderTownSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 63 | vermilion_city@27,3 | `TEXT_VERMILIONCITY_SIGN` | `VermilionCitySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 64 | vermilion_city@37,13 | `TEXT_VERMILIONCITY_NOTICE_SIGN` | `VermilionCityNoticeSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 65 | vermilion_city@24,13 | `TEXT_VERMILIONCITY_MART_SIGN` | `MartSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 66 | vermilion_city@12,3 | `TEXT_VERMILIONCITY_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 67 | vermilion_city@7,13 | `TEXT_VERMILIONCITY_POKEMON_FAN_CLUB_SIGN` | `VermilionCityPokemonFanClubSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 68 | vermilion_city@7,19 | `TEXT_VERMILIONCITY_GYM_SIGN` | `VermilionCityGymSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 69 | vermilion_city@29,15 | `TEXT_VERMILIONCITY_HARBOR_SIGN` | `VermilionCityHarborSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 70 | vermilion_city@19,7 | `TEXT_VERMILIONCITY_BEAUTY` | `VermilionCityBeautyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 71 | vermilion_city@14,6 | `TEXT_VERMILIONCITY_GAMBLER1` | `VermilionCityGambler1Text` | `ligado_runtime` | referência literal no runtime |
| 72 | vermilion_city@19,30 | `TEXT_VERMILIONCITY_SAILOR1` | `VermilionCitySailor1Text` | `ligado_runtime` | referência literal no runtime |
| 73 | vermilion_city@30,7 | `TEXT_VERMILIONCITY_GAMBLER2` | `VermilionCityGambler2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 74 | vermilion_city@29,9 | `TEXT_VERMILIONCITY_MACHOP` | `VermilionCityMachopText` | `ligado_script` | script `gen1_vermilioncitymachoptext` |
| 75 | vermilion_city@25,27 | `TEXT_VERMILIONCITY_SAILOR2` | `VermilionCitySailor2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 76 | celadon_city@27,15 | `TEXT_CELADONCITY_TRAINER_TIPS1` | `CeladonCityTrainerTips1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 77 | celadon_city@19,15 | `TEXT_CELADONCITY_SIGN` | `CeladonCitySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 78 | celadon_city@42,9 | `TEXT_CELADONCITY_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 79 | celadon_city@13,29 | `TEXT_CELADONCITY_GYM_SIGN` | `CeladonCityGymSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 80 | celadon_city@21,9 | `TEXT_CELADONCITY_MANSION_SIGN` | `CeladonCityMansionSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 81 | celadon_city@12,13 | `TEXT_CELADONCITY_DEPTSTORE_SIGN` | `CeladonCityDeptStoreSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 82 | celadon_city@39,21 | `TEXT_CELADONCITY_TRAINER_TIPS2` | `CeladonCityTrainerTips2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 83 | celadon_city@33,21 | `TEXT_CELADONCITY_PRIZEEXCHANGE_SIGN` | `CeladonCityPrizeExchangeSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 84 | celadon_city@27,21 | `TEXT_CELADONCITY_GAMECORNER_SIGN` | `CeladonCityGameCornerSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 85 | celadon_city@8,17 | `TEXT_CELADONCITY_LITTLE_GIRL` | `CeladonCityLittleGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 86 | celadon_city@11,28 | `TEXT_CELADONCITY_GRAMPS1` | `CeladonCityGramps1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 87 | celadon_city@14,19 | `TEXT_CELADONCITY_GIRL` | `CeladonCityGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 88 | celadon_city@25,22 | `TEXT_CELADONCITY_GRAMPS2` | `CeladonCityGramps2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 89 | celadon_city@22,16 | `TEXT_CELADONCITY_GRAMPS3` | `CeladonCityGramps3Text` | `ligado_script` | script `gen1_celadoncitygramps3text` |
| 90 | celadon_city@32,12 | `TEXT_CELADONCITY_FISHER` | `CeladonCityFisherText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 91 | celadon_city@30,12 | `TEXT_CELADONCITY_POLIWRATH` | `CeladonCityPoliwrathText` | `ligado_script` | script `gen1_celadoncitypoliwrathtext` |
| 92 | celadon_city@32,29 | `TEXT_CELADONCITY_ROCKET1` | `CeladonCityRocket1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 93 | celadon_city@42,14 | `TEXT_CELADONCITY_ROCKET2` | `CeladonCityRocket2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 94 | fuchsia_city@15,23 | `TEXT_FUCHSIACITY_SIGN1` | `FuchsiaCitySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 95 | fuchsia_city@25,15 | `TEXT_FUCHSIACITY_SIGN2` | `FuchsiaCitySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 96 | fuchsia_city@17,5 | `TEXT_FUCHSIACITY_SAFARI_GAME_SIGN` | `FuchsiaCitySafariGameSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 97 | fuchsia_city@6,13 | `TEXT_FUCHSIACITY_MART_SIGN` | `MartSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 98 | fuchsia_city@20,27 | `TEXT_FUCHSIACITY_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 99 | fuchsia_city@27,29 | `TEXT_FUCHSIACITY_WARDENS_HOME_SIGN` | `FuchsiaCityWardensHomeSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 100 | fuchsia_city@21,15 | `TEXT_FUCHSIACITY_SAFARI_ZONE_SIGN` | `FuchsiaCitySafariZoneSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 101 | fuchsia_city@5,29 | `TEXT_FUCHSIACITY_GYM_SIGN` | `FuchsiaCityGymSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 102 | fuchsia_city@33,7 | `TEXT_FUCHSIACITY_CHANSEY_SIGN` | `FuchsiaCityChanseySignText` | `ligado_script` | script `gen1_fuchsiacitychanseysigntext` |
| 103 | fuchsia_city@27,7 | `TEXT_FUCHSIACITY_VOLTORB_SIGN` | `FuchsiaCityVoltorbSignText` | `ligado_script` | script `gen1_fuchsiacityvoltorbsigntext` |
| 104 | fuchsia_city@13,7 | `TEXT_FUCHSIACITY_KANGASKHAN_SIGN` | `FuchsiaCityKangaskhanSignText` | `ligado_script` | script `gen1_fuchsiacitykangaskhansigntext` |
| 105 | fuchsia_city@31,13 | `TEXT_FUCHSIACITY_SLOWPOKE_SIGN` | `FuchsiaCitySlowpokeSignText` | `ligado_script` | script `gen1_fuchsiacityslowpokesigntext` |
| 106 | fuchsia_city@13,15 | `TEXT_FUCHSIACITY_LAPRAS_SIGN` | `FuchsiaCityLaprasSignText` | `ligado_script` | script `gen1_fuchsiacitylaprassigntext` |
| 107 | fuchsia_city@7,7 | `TEXT_FUCHSIACITY_FOSSIL_SIGN` | `FuchsiaCityFossilSignText` | `ligado_script` | script `gen1_fuchsiacityfossilsigntext` |
| 108 | fuchsia_city@10,12 | `TEXT_FUCHSIACITY_YOUNGSTER1` | `FuchsiaCityYoungster1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 109 | fuchsia_city@28,17 | `TEXT_FUCHSIACITY_GAMBLER` | `FuchsiaCityGamblerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 110 | fuchsia_city@30,14 | `TEXT_FUCHSIACITY_ERIK` | `FuchsiaCityErikText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 111 | fuchsia_city@24,8 | `TEXT_FUCHSIACITY_YOUNGSTER2` | `FuchsiaCityYoungster2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 112 | fuchsia_city@31,5 | `TEXT_FUCHSIACITY_CHANSEY` | `FuchsiaCityPokemonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 113 | fuchsia_city@25,6 | `TEXT_FUCHSIACITY_VOLTORB` | `FuchsiaCityPokemonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 114 | fuchsia_city@12,6 | `TEXT_FUCHSIACITY_KANGASKHAN` | `FuchsiaCityPokemonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 115 | fuchsia_city@30,12 | `TEXT_FUCHSIACITY_SLOWPOKE` | `FuchsiaCityPokemonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 116 | fuchsia_city@8,17 | `TEXT_FUCHSIACITY_LAPRAS` | `FuchsiaCityPokemonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 117 | fuchsia_city@6,5 | `TEXT_FUCHSIACITY_FOSSIL` | `FuchsiaCityPokemonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 118 | cinnabar_island@9,5 | `TEXT_CINNABARISLAND_SIGN` | `CinnabarIslandSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 119 | cinnabar_island@16,11 | `TEXT_CINNABARISLAND_MART_SIGN` | `MartSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 120 | cinnabar_island@12,11 | `TEXT_CINNABARISLAND_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 121 | cinnabar_island@9,11 | `TEXT_CINNABARISLAND_POKEMONLAB_SIGN` | `CinnabarIslandPokemonLabSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 122 | cinnabar_island@13,3 | `TEXT_CINNABARISLAND_GYM_SIGN` | `CinnabarIslandGymSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 123 | cinnabar_island@12,5 | `TEXT_CINNABARISLAND_GIRL` | `CinnabarIslandGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 124 | cinnabar_island@14,6 | `TEXT_CINNABARISLAND_GAMBLER` | `CinnabarIslandGamblerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 125 | aux:CinnabarIsland.asm | `TEXT_CINNABARISLAND_DOOR_IS_LOCKED` | `CinnabarIslandDoorIsLockedText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 126 | saffron_city@17,5 | `TEXT_SAFFRONCITY_SIGN` | `SaffronCitySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 127 | saffron_city@27,5 | `TEXT_SAFFRONCITY_FIGHTING_DOJO_SIGN` | `SaffronCityFightingDojoSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 128 | saffron_city@35,5 | `TEXT_SAFFRONCITY_GYM_SIGN` | `SaffronCityGymSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 129 | saffron_city@26,11 | `TEXT_SAFFRONCITY_MART_SIGN` | `MartSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 130 | saffron_city@39,19 | `TEXT_SAFFRONCITY_TRAINER_TIPS1` | `SaffronCityTrainerTips1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 131 | saffron_city@5,21 | `TEXT_SAFFRONCITY_TRAINER_TIPS2` | `SaffronCityTrainerTips2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 132 | saffron_city@15,21 | `TEXT_SAFFRONCITY_SILPH_CO_SIGN` | `SaffronCitySilphCoSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 133 | saffron_city@10,29 | `TEXT_SAFFRONCITY_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 134 | saffron_city@27,29 | `TEXT_SAFFRONCITY_MR_PSYCHICS_HOUSE_SIGN` | `SaffronCityMrPsychicsHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 135 | saffron_city@1,19 | `TEXT_SAFFRONCITY_SILPH_CO_LATEST_PRODUCT_SIGN` | `SaffronCitySilphCoLatestProductSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 136 | saffron_city@7,6 | `TEXT_SAFFRONCITY_ROCKET1` | `SaffronCityRocket1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 137 | saffron_city@20,8 | `TEXT_SAFFRONCITY_ROCKET2` | `SaffronCityRocket2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 138 | saffron_city@34,4 | `TEXT_SAFFRONCITY_ROCKET3` | `SaffronCityRocket3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 139 | saffron_city@13,12 | `TEXT_SAFFRONCITY_ROCKET4` | `SaffronCityRocket4Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 140 | saffron_city@11,25 | `TEXT_SAFFRONCITY_ROCKET5` | `SaffronCityRocket5Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 141 | saffron_city@32,13 | `TEXT_SAFFRONCITY_ROCKET6` | `SaffronCityRocket6Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 142 | saffron_city@18,30 | `TEXT_SAFFRONCITY_ROCKET7` | `SaffronCityRocket7Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 143 | saffron_city@8,14 | `TEXT_SAFFRONCITY_SCIENTIST` | `SaffronCityScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 144 | saffron_city@23,23 | `TEXT_SAFFRONCITY_SILPH_WORKER_M` | `SaffronCitySilphWorkerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 145 | saffron_city@17,30 | `TEXT_SAFFRONCITY_SILPH_WORKER_F` | `SaffronCitySilphWorkerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 146 | saffron_city@30,12 | `TEXT_SAFFRONCITY_GENTLEMAN` | `SaffronCityGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 147 | saffron_city@31,12 | `TEXT_SAFFRONCITY_PIDGEOT` | `SaffronCityPidgeotText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 148 | saffron_city@18,8 | `TEXT_SAFFRONCITY_ROCKER` | `SaffronCityRockerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 149 | saffron_city@18,22 | `TEXT_SAFFRONCITY_ROCKET8` | `SaffronCityRocket8Text` | `ligado_runtime` | referência literal no runtime |
| 150 | saffron_city@19,22 | `TEXT_SAFFRONCITY_ROCKET9` | `SaffronCityRocket9Text` | `ligado_runtime` | referência literal no runtime |
| 151 | route_1@9,27 | `TEXT_ROUTE1_SIGN` | `Route1SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 152 | route_1@5,24 | `TEXT_ROUTE1_YOUNGSTER1` | `Route1Youngster1Text` | `ligado_script` | script `gen1_route1youngster1text` |
| 153 | route_1@15,13 | `TEXT_ROUTE1_YOUNGSTER2` | `Route1Youngster2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 154 | route_2@5,65 | `TEXT_ROUTE2_SIGN` | `Route2SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 155 | route_2@11,11 | `TEXT_ROUTE2_DIGLETTS_CAVE_SIGN` | `Route2DiglettsCaveSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 156 | route_2@13,54 | `TEXT_ROUTE2_MOON_STONE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 157 | route_2@13,45 | `TEXT_ROUTE2_HP_UP` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 158 | route_3@59,9 | `TEXT_ROUTE3_SIGN` | `Route3SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 159 | route_3@57,11 | `TEXT_ROUTE3_SUPER_NERD` | `Route3SuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 160 | route_3@10,6 | `TEXT_ROUTE3_YOUNGSTER1` | `Route3Youngster1Text` | `generico_treinador` | helper TalkToTrainer |
| 161 | route_3@14,4 | `TEXT_ROUTE3_YOUNGSTER2` | `Route3Youngster2Text` | `generico_treinador` | helper TalkToTrainer |
| 162 | route_3@16,9 | `TEXT_ROUTE3_COOLTRAINER_F1` | `Route3CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 163 | route_3@19,5 | `TEXT_ROUTE3_YOUNGSTER3` | `Route3Youngster3Text` | `generico_treinador` | helper TalkToTrainer |
| 164 | route_3@23,4 | `TEXT_ROUTE3_COOLTRAINER_F2` | `Route3CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 165 | route_3@22,9 | `TEXT_ROUTE3_YOUNGSTER4` | `Route3Youngster4Text` | `generico_treinador` | helper TalkToTrainer |
| 166 | route_3@24,6 | `TEXT_ROUTE3_YOUNGSTER5` | `Route3Youngster5Text` | `generico_treinador` | helper TalkToTrainer |
| 167 | route_3@33,10 | `TEXT_ROUTE3_COOLTRAINER_F3` | `Route3CooltrainerF3Text` | `generico_treinador` | helper TalkToTrainer |
| 168 | route_4@12,5 | `TEXT_ROUTE4_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 169 | route_4@17,7 | `TEXT_ROUTE4_MT_MOON_SIGN` | `Route4MtMoonSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 170 | route_4@27,7 | `TEXT_ROUTE4_SIGN` | `Route4SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 171 | route_4@9,8 | `TEXT_ROUTE4_COOLTRAINER_F1` | `Route4CooltrainerF1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 172 | route_4@63,3 | `TEXT_ROUTE4_COOLTRAINER_F2` | `Route4CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 173 | route_4@57,3 | `TEXT_ROUTE4_TM_WHIRLWIND` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 174 | route_5@17,29 | `TEXT_ROUTE5_UNDERGROUND_PATH_SIGN` | `Route5UndergroundPathSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 175 | route_6@19,15 | `TEXT_ROUTE6_UNDERGROUND_PATH_SIGN` | `Route6UndergroundPathSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 176 | route_6@10,21 | `TEXT_ROUTE6_COOLTRAINER_M1` | `Route6CooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 177 | route_6@11,21 | `TEXT_ROUTE6_COOLTRAINER_F1` | `Route6CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 178 | route_6@0,15 | `TEXT_ROUTE6_YOUNGSTER1` | `Route6Youngster1Text` | `generico_treinador` | helper TalkToTrainer |
| 179 | route_6@11,31 | `TEXT_ROUTE6_COOLTRAINER_M2` | `Route6CooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 180 | route_6@11,30 | `TEXT_ROUTE6_COOLTRAINER_F2` | `Route6CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 181 | route_6@19,26 | `TEXT_ROUTE6_YOUNGSTER2` | `Route6Youngster2Text` | `generico_treinador` | helper TalkToTrainer |
| 182 | route_7@3,13 | `TEXT_ROUTE7_UNDERGROUND_PATH_SIGN` | `Route7UndergroundPathSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 183 | route_8@17,3 | `TEXT_ROUTE8_UNDERGROUND_SIGN` | `Route8UndergroundSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 184 | route_8@8,5 | `TEXT_ROUTE8_SUPER_NERD1` | `Route8SuperNerd1Text` | `generico_treinador` | helper TalkToTrainer |
| 185 | route_8@13,9 | `TEXT_ROUTE8_GAMBLER1` | `Route8Gambler1Text` | `generico_treinador` | helper TalkToTrainer |
| 186 | route_8@42,6 | `TEXT_ROUTE8_SUPER_NERD2` | `Route8SuperNerd2Text` | `generico_treinador` | helper TalkToTrainer |
| 187 | route_8@26,3 | `TEXT_ROUTE8_COOLTRAINER_F1` | `Route8CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 188 | route_8@26,4 | `TEXT_ROUTE8_SUPER_NERD3` | `Route8SuperNerd3Text` | `generico_treinador` | helper TalkToTrainer |
| 189 | route_8@26,5 | `TEXT_ROUTE8_COOLTRAINER_F2` | `Route8CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 190 | route_8@26,6 | `TEXT_ROUTE8_COOLTRAINER_F3` | `Route8CooltrainerF3Text` | `generico_treinador` | helper TalkToTrainer |
| 191 | route_8@46,13 | `TEXT_ROUTE8_GAMBLER2` | `Route8Gambler2Text` | `generico_treinador` | helper TalkToTrainer |
| 192 | route_8@51,12 | `TEXT_ROUTE8_COOLTRAINER_F4` | `Route8CooltrainerF4Text` | `generico_treinador` | helper TalkToTrainer |
| 193 | route_9@25,7 | `TEXT_ROUTE9_SIGN` | `Route9SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 194 | route_9@13,10 | `TEXT_ROUTE9_COOLTRAINER_F1` | `Route9CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 195 | route_9@24,7 | `TEXT_ROUTE9_COOLTRAINER_M1` | `Route9CooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 196 | route_9@31,7 | `TEXT_ROUTE9_COOLTRAINER_M2` | `Route9CooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 197 | route_9@48,8 | `TEXT_ROUTE9_COOLTRAINER_F2` | `Route9CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 198 | route_9@16,15 | `TEXT_ROUTE9_HIKER1` | `Route9Hiker1Text` | `generico_treinador` | helper TalkToTrainer |
| 199 | route_9@43,3 | `TEXT_ROUTE9_HIKER2` | `Route9Hiker2Text` | `generico_treinador` | helper TalkToTrainer |
| 200 | route_9@22,2 | `TEXT_ROUTE9_YOUNGSTER1` | `Route9Youngster1Text` | `generico_treinador` | helper TalkToTrainer |
| 201 | route_9@45,15 | `TEXT_ROUTE9_HIKER3` | `Route9Hiker3Text` | `generico_treinador` | helper TalkToTrainer |
| 202 | route_9@40,8 | `TEXT_ROUTE9_YOUNGSTER2` | `Route9Youngster2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 203 | route_9@10,15 | `TEXT_ROUTE9_TM_TELEPORT` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 204 | route_10@7,19 | `TEXT_ROUTE10_ROCKTUNNEL_NORTH_SIGN` | `Route10RockTunnelSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 205 | route_10@12,19 | `TEXT_ROUTE10_POKECENTER_SIGN` | `PokeCenterSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 206 | route_10@9,55 | `TEXT_ROUTE10_ROCKTUNNEL_SOUTH_SIGN` | `Route10RockTunnelSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 207 | route_10@5,41 | `TEXT_ROUTE10_POWERPLANT_SIGN` | `Route10PowerPlantSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 208 | route_10@10,44 | `TEXT_ROUTE10_SUPER_NERD1` | `Route10SuperNerd1Text` | `generico_treinador` | helper TalkToTrainer |
| 209 | route_10@3,57 | `TEXT_ROUTE10_HIKER1` | `Route10Hiker1Text` | `generico_treinador` | helper TalkToTrainer |
| 210 | route_10@14,64 | `TEXT_ROUTE10_SUPER_NERD2` | `Route10SuperNerd2Text` | `generico_treinador` | helper TalkToTrainer |
| 211 | route_10@7,25 | `TEXT_ROUTE10_COOLTRAINER_F1` | `Route10CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 212 | route_10@3,61 | `TEXT_ROUTE10_HIKER2` | `Route10Hiker2Text` | `generico_treinador` | helper TalkToTrainer |
| 213 | route_10@7,54 | `TEXT_ROUTE10_COOLTRAINER_F2` | `Route10CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 214 | route_11@1,5 | `TEXT_ROUTE11_DIGLETTSCAVE_SIGN` | `Route11DiglettsCaveSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 215 | route_11@10,14 | `TEXT_ROUTE11_GAMBLER1` | `Route11Gambler1Text` | `generico_treinador` | helper TalkToTrainer |
| 216 | route_11@26,9 | `TEXT_ROUTE11_GAMBLER2` | `Route11Gambler2Text` | `generico_treinador` | helper TalkToTrainer |
| 217 | route_11@13,5 | `TEXT_ROUTE11_YOUNGSTER1` | `Route11Youngster1Text` | `generico_treinador` | helper TalkToTrainer |
| 218 | route_11@36,11 | `TEXT_ROUTE11_SUPER_NERD1` | `Route11SuperNerd1Text` | `generico_treinador` | helper TalkToTrainer |
| 219 | route_11@22,4 | `TEXT_ROUTE11_YOUNGSTER2` | `Route11Youngster2Text` | `generico_treinador` | helper TalkToTrainer |
| 220 | route_11@45,7 | `TEXT_ROUTE11_GAMBLER3` | `Route11Gambler3Text` | `generico_treinador` | helper TalkToTrainer |
| 221 | route_11@33,3 | `TEXT_ROUTE11_GAMBLER4` | `Route11Gambler4Text` | `generico_treinador` | helper TalkToTrainer |
| 222 | route_11@43,5 | `TEXT_ROUTE11_YOUNGSTER3` | `Route11Youngster3Text` | `generico_treinador` | helper TalkToTrainer |
| 223 | route_11@45,16 | `TEXT_ROUTE11_SUPER_NERD2` | `Route11SuperNerd2Text` | `generico_treinador` | helper TalkToTrainer |
| 224 | route_11@22,12 | `TEXT_ROUTE11_YOUNGSTER4` | `Route11Youngster4Text` | `generico_treinador` | helper TalkToTrainer |
| 225 | route_12@13,13 | `TEXT_ROUTE12_SIGN` | `Route12SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 226 | route_12@11,63 | `TEXT_ROUTE12_SPORT_FISHING_SIGN` | `Route12SportFishingSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 227 | route_12@10,62 | `TEXT_ROUTE12_SNORLAX` | `Route12SnorlaxText` | `ligado_runtime` | referência literal no runtime |
| 228 | route_12@14,31 | `TEXT_ROUTE12_FISHER1` | `Route12Fisher1Text` | `generico_treinador` | helper TalkToTrainer |
| 229 | route_12@5,39 | `TEXT_ROUTE12_FISHER2` | `Route12Fisher2Text` | `generico_treinador` | helper TalkToTrainer |
| 230 | route_12@11,92 | `TEXT_ROUTE12_COOLTRAINER_M` | `Route12CooltrainerMText` | `generico_treinador` | helper TalkToTrainer |
| 231 | route_12@14,76 | `TEXT_ROUTE12_SUPER_NERD` | `Route12SuperNerdText` | `generico_treinador` | helper TalkToTrainer |
| 232 | route_12@12,40 | `TEXT_ROUTE12_FISHER3` | `Route12Fisher3Text` | `generico_treinador` | helper TalkToTrainer |
| 233 | route_12@9,52 | `TEXT_ROUTE12_FISHER4` | `Route12Fisher4Text` | `generico_treinador` | helper TalkToTrainer |
| 234 | route_12@6,87 | `TEXT_ROUTE12_FISHER5` | `Route12Fisher5Text` | `generico_treinador` | helper TalkToTrainer |
| 235 | route_12@14,35 | `TEXT_ROUTE12_TM_PAY_DAY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 236 | route_12@5,89 | `TEXT_ROUTE12_IRON` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 237 | aux:Route12.asm | `TEXT_ROUTE12_SNORLAX_CALMED_DOWN` | `Route12SnorlaxCalmedDownText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 238 | aux:Route12.asm | `TEXT_ROUTE12_SNORLAX_WOKE_UP` | `Route12SnorlaxWokeUpText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 239 | route_13@15,13 | `TEXT_ROUTE13_TRAINER_TIPS1` | `Route13TrainerTips1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 240 | route_13@33,5 | `TEXT_ROUTE13_TRAINER_TIPS2` | `Route13TrainerTips2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 241 | route_13@31,11 | `TEXT_ROUTE13_SIGN` | `Route13SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 242 | route_13@49,10 | `TEXT_ROUTE13_COOLTRAINER_M1` | `Route13CooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 243 | route_13@48,10 | `TEXT_ROUTE13_COOLTRAINER_F1` | `Route13CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 244 | route_13@27,9 | `TEXT_ROUTE13_COOLTRAINER_F2` | `Route13CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 245 | route_13@23,10 | `TEXT_ROUTE13_COOLTRAINER_F3` | `Route13CooltrainerF3Text` | `generico_treinador` | helper TalkToTrainer |
| 246 | route_13@50,5 | `TEXT_ROUTE13_COOLTRAINER_F4` | `Route13CooltrainerF4Text` | `generico_treinador` | helper TalkToTrainer |
| 247 | route_13@12,4 | `TEXT_ROUTE13_COOLTRAINER_M2` | `Route13CooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 248 | route_13@33,6 | `TEXT_ROUTE13_BEAUTY1` | `Route13Beauty1Text` | `generico_treinador` | helper TalkToTrainer |
| 249 | route_13@32,6 | `TEXT_ROUTE13_BEAUTY2` | `Route13Beauty2Text` | `generico_treinador` | helper TalkToTrainer |
| 250 | route_13@10,7 | `TEXT_ROUTE13_BIKER` | `Route13BikerText` | `generico_treinador` | helper TalkToTrainer |
| 251 | route_13@7,13 | `TEXT_ROUTE13_COOLTRAINER_M3` | `Route13CooltrainerM3Text` | `generico_treinador` | helper TalkToTrainer |
| 252 | route_14@17,13 | `TEXT_ROUTE14_SIGN` | `Route14SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 253 | route_14@4,4 | `TEXT_ROUTE14_COOLTRAINER_M1` | `Route14CooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 254 | route_14@15,6 | `TEXT_ROUTE14_COOLTRAINER_M2` | `Route14CooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 255 | route_14@12,11 | `TEXT_ROUTE14_COOLTRAINER_M3` | `Route14CooltrainerM3Text` | `generico_treinador` | helper TalkToTrainer |
| 256 | route_14@14,15 | `TEXT_ROUTE14_COOLTRAINER_M4` | `Route14CooltrainerM4Text` | `generico_treinador` | helper TalkToTrainer |
| 257 | route_14@15,31 | `TEXT_ROUTE14_COOLTRAINER_M5` | `Route14CooltrainerM5Text` | `generico_treinador` | helper TalkToTrainer |
| 258 | route_14@6,49 | `TEXT_ROUTE14_COOLTRAINER_M6` | `Route14CooltrainerM6Text` | `generico_treinador` | helper TalkToTrainer |
| 259 | route_14@5,39 | `TEXT_ROUTE14_BIKER1` | `Route14Biker1Text` | `generico_treinador` | helper TalkToTrainer |
| 260 | route_14@4,30 | `TEXT_ROUTE14_BIKER2` | `Route14Biker2Text` | `generico_treinador` | helper TalkToTrainer |
| 261 | route_14@15,30 | `TEXT_ROUTE14_BIKER3` | `Route14Biker3Text` | `generico_treinador` | helper TalkToTrainer |
| 262 | route_14@4,31 | `TEXT_ROUTE14_BIKER4` | `Route14Biker4Text` | `generico_treinador` | helper TalkToTrainer |
| 263 | route_15@39,9 | `TEXT_ROUTE15_SIGN` | `Route15SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 264 | route_15@41,11 | `TEXT_ROUTE15_COOLTRAINER_F1` | `Route15CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 265 | route_15@53,10 | `TEXT_ROUTE15_COOLTRAINER_F2` | `Route15CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 266 | route_15@31,13 | `TEXT_ROUTE15_COOLTRAINER_M1` | `Route15CooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 267 | route_15@35,13 | `TEXT_ROUTE15_COOLTRAINER_M2` | `Route15CooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 268 | route_15@53,11 | `TEXT_ROUTE15_BEAUTY1` | `Route15Beauty1Text` | `generico_treinador` | helper TalkToTrainer |
| 269 | route_15@41,10 | `TEXT_ROUTE15_BEAUTY2` | `Route15Beauty2Text` | `generico_treinador` | helper TalkToTrainer |
| 270 | route_15@48,10 | `TEXT_ROUTE15_BIKER1` | `Route15Biker1Text` | `generico_treinador` | helper TalkToTrainer |
| 271 | route_15@46,10 | `TEXT_ROUTE15_BIKER2` | `Route15Biker2Text` | `generico_treinador` | helper TalkToTrainer |
| 272 | route_15@37,5 | `TEXT_ROUTE15_COOLTRAINER_F3` | `Route15CooltrainerF3Text` | `generico_treinador` | helper TalkToTrainer |
| 273 | route_15@18,13 | `TEXT_ROUTE15_COOLTRAINER_F4` | `Route15CooltrainerF4Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 274 | route_15@18,5 | `TEXT_ROUTE15_TM_RAGE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 275 | route_16@27,11 | `TEXT_ROUTE16_CYCLING_ROAD_SIGN` | `Route16CyclingRoadSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 276 | route_16@5,17 | `TEXT_ROUTE16_SIGN` | `Route16SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 277 | route_16@17,12 | `TEXT_ROUTE16_BIKER1` | `Route16Biker1Text` | `generico_treinador` | helper TalkToTrainer |
| 278 | route_16@14,13 | `TEXT_ROUTE16_BIKER2` | `Route16Biker2Text` | `generico_treinador` | helper TalkToTrainer |
| 279 | route_16@11,12 | `TEXT_ROUTE16_BIKER3` | `Route16Biker3Text` | `generico_treinador` | helper TalkToTrainer |
| 280 | route_16@9,11 | `TEXT_ROUTE16_BIKER4` | `Route16Biker4Text` | `generico_treinador` | helper TalkToTrainer |
| 281 | route_16@6,10 | `TEXT_ROUTE16_BIKER5` | `Route16Biker5Text` | `generico_treinador` | helper TalkToTrainer |
| 282 | route_16@3,12 | `TEXT_ROUTE16_BIKER6` | `Route16Biker6Text` | `generico_treinador` | helper TalkToTrainer |
| 283 | route_16@26,10 | `TEXT_ROUTE16_SNORLAX` | `Route16SnorlaxText` | `ligado_runtime` | referência literal no runtime |
| 284 | aux:Route16.asm | `TEXT_ROUTE16_SNORLAX_RETURNED_TO_MOUNTAINS` | `Route16SnorlaxReturnedToMountainsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 285 | aux:Route16.asm | `TEXT_ROUTE16_SNORLAX_WOKE_UP` | `Route16SnorlaxWokeUpText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 286 | route_17@9,51 | `TEXT_ROUTE17_NOTICE_SIGN1` | `Route17NoticeSign1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 287 | route_17@9,63 | `TEXT_ROUTE17_TRAINER_TIPS1` | `Route17TrainerTips1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 288 | route_17@9,75 | `TEXT_ROUTE17_TRAINER_TIPS2` | `Route17TrainerTips2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 289 | route_17@9,87 | `TEXT_ROUTE17_SIGN` | `Route17SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 290 | route_17@9,111 | `TEXT_ROUTE17_NOTICE_SIGN2` | `Route17NoticeSign2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 291 | route_17@9,141 | `TEXT_ROUTE17_CYCLING_ROAD_ENDS_SIGN` | `Route17CyclingRoadEndsSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 292 | route_17@12,19 | `TEXT_ROUTE17_BIKER1` | `Route17Biker1Text` | `generico_treinador` | helper TalkToTrainer |
| 293 | route_17@11,16 | `TEXT_ROUTE17_BIKER2` | `Route17Biker2Text` | `generico_treinador` | helper TalkToTrainer |
| 294 | route_17@4,18 | `TEXT_ROUTE17_BIKER3` | `Route17Biker3Text` | `generico_treinador` | helper TalkToTrainer |
| 295 | route_17@7,32 | `TEXT_ROUTE17_BIKER4` | `Route17Biker4Text` | `generico_treinador` | helper TalkToTrainer |
| 296 | route_17@14,34 | `TEXT_ROUTE17_BIKER5` | `Route17Biker5Text` | `generico_treinador` | helper TalkToTrainer |
| 297 | route_17@17,58 | `TEXT_ROUTE17_BIKER6` | `Route17Biker6Text` | `generico_treinador` | helper TalkToTrainer |
| 298 | route_17@2,68 | `TEXT_ROUTE17_BIKER7` | `Route17Biker7Text` | `generico_treinador` | helper TalkToTrainer |
| 299 | route_17@14,98 | `TEXT_ROUTE17_BIKER8` | `Route17Biker8Text` | `generico_treinador` | helper TalkToTrainer |
| 300 | route_17@5,98 | `TEXT_ROUTE17_BIKER9` | `Route17Biker9Text` | `generico_treinador` | helper TalkToTrainer |
| 301 | route_17@10,118 | `TEXT_ROUTE17_BIKER10` | `Route17Biker10Text` | `generico_treinador` | helper TalkToTrainer |
| 302 | route_18@43,7 | `TEXT_ROUTE18_SIGN` | `Route18SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 303 | route_18@33,5 | `TEXT_ROUTE18_CYCLING_ROAD_SIGN` | `Route18CyclingRoadSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 304 | route_18@36,11 | `TEXT_ROUTE18_COOLTRAINER_M1` | `Route18CooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 305 | route_18@40,15 | `TEXT_ROUTE18_COOLTRAINER_M2` | `Route18CooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 306 | route_18@42,13 | `TEXT_ROUTE18_COOLTRAINER_M3` | `Route18CooltrainerM3Text` | `generico_treinador` | helper TalkToTrainer |
| 307 | route_19@11,9 | `TEXT_ROUTE19_SIGN` | `Route19SignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 308 | route_19@8,7 | `TEXT_ROUTE19_COOLTRAINER_M1` | `Route19CooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 309 | route_19@13,7 | `TEXT_ROUTE19_COOLTRAINER_M2` | `Route19CooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 310 | route_19@13,25 | `TEXT_ROUTE19_SWIMMER1` | `Route19Swimmer1Text` | `generico_treinador` | helper TalkToTrainer |
| 311 | route_19@4,27 | `TEXT_ROUTE19_SWIMMER2` | `Route19Swimmer2Text` | `generico_treinador` | helper TalkToTrainer |
| 312 | route_19@16,31 | `TEXT_ROUTE19_SWIMMER3` | `Route19Swimmer3Text` | `generico_treinador` | helper TalkToTrainer |
| 313 | route_19@9,11 | `TEXT_ROUTE19_SWIMMER4` | `Route19Swimmer4Text` | `generico_treinador` | helper TalkToTrainer |
| 314 | route_19@8,43 | `TEXT_ROUTE19_SWIMMER5` | `Route19Swimmer5Text` | `generico_treinador` | helper TalkToTrainer |
| 315 | route_19@11,43 | `TEXT_ROUTE19_SWIMMER6` | `Route19Swimmer6Text` | `generico_treinador` | helper TalkToTrainer |
| 316 | route_19@9,42 | `TEXT_ROUTE19_SWIMMER7` | `Route19Swimmer7Text` | `generico_treinador` | helper TalkToTrainer |
| 317 | route_19@10,44 | `TEXT_ROUTE19_SWIMMER8` | `Route19Swimmer8Text` | `generico_treinador` | helper TalkToTrainer |
| 318 | route_20@51,7 | `TEXT_ROUTE20_SEAFOAM_ISLANDS_WEST_SIGN` | `Route20SeafoamIslandsSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 319 | route_20@57,11 | `TEXT_ROUTE20_SEAFOAM_ISLANDS_EAST_SIGN` | `Route20SeafoamIslandsSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 320 | route_20@87,8 | `TEXT_ROUTE20_SWIMMER1` | `Route20Swimmer1Text` | `generico_treinador` | helper TalkToTrainer |
| 321 | route_20@68,11 | `TEXT_ROUTE20_SWIMMER2` | `Route20Swimmer2Text` | `generico_treinador` | helper TalkToTrainer |
| 322 | route_20@45,10 | `TEXT_ROUTE20_SWIMMER3` | `Route20Swimmer3Text` | `generico_treinador` | helper TalkToTrainer |
| 323 | route_20@55,14 | `TEXT_ROUTE20_SWIMMER4` | `Route20Swimmer4Text` | `generico_treinador` | helper TalkToTrainer |
| 324 | route_20@38,13 | `TEXT_ROUTE20_SWIMMER5` | `Route20Swimmer5Text` | `generico_treinador` | helper TalkToTrainer |
| 325 | route_20@87,13 | `TEXT_ROUTE20_SWIMMER6` | `Route20Swimmer6Text` | `generico_treinador` | helper TalkToTrainer |
| 326 | route_20@34,9 | `TEXT_ROUTE20_COOLTRAINER_M` | `Route20CooltrainerMText` | `generico_treinador` | helper TalkToTrainer |
| 327 | route_20@25,7 | `TEXT_ROUTE20_SWIMMER7` | `Route20Swimmer7Text` | `generico_treinador` | helper TalkToTrainer |
| 328 | route_20@24,12 | `TEXT_ROUTE20_SWIMMER8` | `Route20Swimmer8Text` | `generico_treinador` | helper TalkToTrainer |
| 329 | route_20@15,8 | `TEXT_ROUTE20_SWIMMER9` | `Route20Swimmer9Text` | `generico_treinador` | helper TalkToTrainer |
| 330 | route_21@4,24 | `TEXT_ROUTE21_FISHER1` | `Route21Fisher1Text` | `generico_treinador` | helper TalkToTrainer |
| 331 | route_21@6,25 | `TEXT_ROUTE21_FISHER2` | `Route21Fisher2Text` | `generico_treinador` | helper TalkToTrainer |
| 332 | route_21@10,31 | `TEXT_ROUTE21_SWIMMER1` | `Route21Swimmer1Text` | `generico_treinador` | helper TalkToTrainer |
| 333 | route_21@12,30 | `TEXT_ROUTE21_SWIMMER2` | `Route21Swimmer2Text` | `generico_treinador` | helper TalkToTrainer |
| 334 | route_21@16,63 | `TEXT_ROUTE21_SWIMMER3` | `Route21Swimmer3Text` | `generico_treinador` | helper TalkToTrainer |
| 335 | route_21@5,71 | `TEXT_ROUTE21_SWIMMER4` | `Route21Swimmer4Text` | `generico_treinador` | helper TalkToTrainer |
| 336 | route_21@15,71 | `TEXT_ROUTE21_SWIMMER5` | `Route21Swimmer5Text` | `generico_treinador` | helper TalkToTrainer |
| 337 | route_21@14,56 | `TEXT_ROUTE21_FISHER3` | `Route21Fisher3Text` | `generico_treinador` | helper TalkToTrainer |
| 338 | route_21@17,57 | `TEXT_ROUTE21_FISHER4` | `Route21Fisher4Text` | `generico_treinador` | helper TalkToTrainer |
| 339 | route_22@7,11 | `TEXT_ROUTE22_POKEMON_LEAGUE_SIGN` | `Route22PokemonLeagueSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 340 | route_22@25,5 | `TEXT_ROUTE22_RIVAL1` | `Route22Rival1Text` | `ligado_script` | script `gen1_route22rival1` |
| 341 | route_22@25,5 | `TEXT_ROUTE22_RIVAL2` | `Route22Rival2Text` | `ligado_script` | script `gen1_route22rival2` |
| 342 | route_23@3,33 | `TEXT_ROUTE23_VICTORY_ROAD_GATE_SIGN` | `Route23VictoryRoadGateSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 343 | route_23@4,35 | `TEXT_ROUTE23_GUARD1` | `Route23Guard1Text` | `ligado_runtime` | referência literal no runtime |
| 344 | route_23@10,56 | `TEXT_ROUTE23_GUARD2` | `Route23Guard2Text` | `ligado_runtime` | referência literal no runtime |
| 345 | route_23@8,85 | `TEXT_ROUTE23_SWIMMER1` | `Route23Swimmer1Text` | `ligado_runtime` | referência literal no runtime |
| 346 | route_23@11,96 | `TEXT_ROUTE23_SWIMMER2` | `Route23Swimmer2Text` | `ligado_runtime` | referência literal no runtime |
| 347 | route_23@12,105 | `TEXT_ROUTE23_GUARD3` | `Route23Guard3Text` | `ligado_runtime` | referência literal no runtime |
| 348 | route_23@8,119 | `TEXT_ROUTE23_GUARD4` | `Route23Guard4Text` | `ligado_runtime` | referência literal no runtime |
| 349 | route_23@8,136 | `TEXT_ROUTE23_GUARD5` | `Route23Guard5Text` | `ligado_runtime` | referência literal no runtime |
| 350 | route_24@11,15 | `TEXT_ROUTE24_COOLTRAINER_M1` | `Route24CooltrainerM1Text` | `ligado_script` | script `gen1_route24cooltrainerm1text` |
| 351 | route_24@5,20 | `TEXT_ROUTE24_COOLTRAINER_M2` | `Route24CooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 352 | route_24@11,19 | `TEXT_ROUTE24_COOLTRAINER_M3` | `Route24CooltrainerM3Text` | `generico_treinador` | helper TalkToTrainer |
| 353 | route_24@10,22 | `TEXT_ROUTE24_COOLTRAINER_F1` | `Route24CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 354 | route_24@11,25 | `TEXT_ROUTE24_YOUNGSTER1` | `Route24Youngster1Text` | `generico_treinador` | helper TalkToTrainer |
| 355 | route_24@10,28 | `TEXT_ROUTE24_COOLTRAINER_F2` | `Route24CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 356 | route_24@11,31 | `TEXT_ROUTE24_YOUNGSTER2` | `Route24Youngster2Text` | `generico_treinador` | helper TalkToTrainer |
| 357 | route_24@10,5 | `TEXT_ROUTE24_TM_THUNDER_WAVE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 358 | route_25@43,3 | `TEXT_ROUTE25_BILL_SIGN` | `Route25BillSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 359 | route_25@14,2 | `TEXT_ROUTE25_YOUNGSTER1` | `Route25Youngster1Text` | `generico_treinador` | helper TalkToTrainer |
| 360 | route_25@18,5 | `TEXT_ROUTE25_YOUNGSTER2` | `Route25Youngster2Text` | `generico_treinador` | helper TalkToTrainer |
| 361 | route_25@24,4 | `TEXT_ROUTE25_COOLTRAINER_M` | `Route25CooltrainerMText` | `generico_treinador` | helper TalkToTrainer |
| 362 | route_25@18,8 | `TEXT_ROUTE25_COOLTRAINER_F1` | `Route25CooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 363 | route_25@32,3 | `TEXT_ROUTE25_YOUNGSTER3` | `Route25Youngster3Text` | `generico_treinador` | helper TalkToTrainer |
| 364 | route_25@37,4 | `TEXT_ROUTE25_COOLTRAINER_F2` | `Route25CooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 365 | route_25@8,4 | `TEXT_ROUTE25_HIKER1` | `Route25Hiker1Text` | `generico_treinador` | helper TalkToTrainer |
| 366 | route_25@23,9 | `TEXT_ROUTE25_HIKER2` | `Route25Hiker2Text` | `generico_treinador` | helper TalkToTrainer |
| 367 | route_25@13,7 | `TEXT_ROUTE25_HIKER3` | `Route25Hiker3Text` | `generico_treinador` | helper TalkToTrainer |
| 368 | route_25@22,2 | `TEXT_ROUTE25_TM_SEISMIC_TOSS` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 369 | reds_house_1f@3,1 | `TEXT_REDSHOUSE1F_TV` | `RedsHouse1FTVText` | `ligado_script` | script `gen1_redshouse1ftvtext` |
| 370 | reds_house_1f@5,4 | `TEXT_REDSHOUSE1F_MOM` | `RedsHouse1FMomText` | `ligado_script` | script `gen1_redshouse1fmomtext` |
| 371 | blues_house@2,3 | `TEXT_BLUESHOUSE_DAISY_SITTING` | `BluesHouseDaisySittingText` | `ligado_script` | script `gen1_blueshousedaisysittingtext` |
| 372 | blues_house@6,4 | `TEXT_BLUESHOUSE_DAISY_WALKING` | `BluesHouseDaisyWalkingText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 373 | blues_house@3,3 | `TEXT_BLUESHOUSE_TOWN_MAP` | `BluesHouseTownMapText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 374 | oaks_lab@4,3 | `TEXT_OAKSLAB_RIVAL` | `OaksLabRivalText` | `ligado_script` | script `gen1_oakslabrival` |
| 375 | oaks_lab@6,3 | `TEXT_OAKSLAB_CHARMANDER_POKE_BALL` | `OaksLabCharmanderPokeBallText` | `ligado_script` | script `gen1_oakslabcharmanderpokeball` |
| 376 | oaks_lab@7,3 | `TEXT_OAKSLAB_SQUIRTLE_POKE_BALL` | `OaksLabSquirtlePokeBallText` | `ligado_script` | script `gen1_oakslabsquirtlepokeball` |
| 377 | oaks_lab@8,3 | `TEXT_OAKSLAB_BULBASAUR_POKE_BALL` | `OaksLabBulbasaurPokeBallText` | `ligado_script` | script `gen1_oakslabbulbasaurpokeball` |
| 378 | oaks_lab@5,2 | `TEXT_OAKSLAB_OAK1` | `OaksLabOak1Text` | `ligado_script` | script `gen1_oakslaboak1` |
| 379 | oaks_lab@2,1 | `TEXT_OAKSLAB_POKEDEX1` | `OaksLabPokedexText` | `ligado_runtime` | referência literal no runtime |
| 380 | oaks_lab@3,1 | `TEXT_OAKSLAB_POKEDEX2` | `OaksLabPokedexText` | `ligado_runtime` | referência literal no runtime |
| 381 | oaks_lab@5,10 | `TEXT_OAKSLAB_OAK2` | `OaksLabOak2Text` | `ligado_runtime` | referência literal no runtime |
| 382 | oaks_lab@1,9 | `TEXT_OAKSLAB_GIRL` | `OaksLabGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 383 | oaks_lab@2,10 | `TEXT_OAKSLAB_SCIENTIST1` | `OaksLabScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 384 | oaks_lab@8,10 | `TEXT_OAKSLAB_SCIENTIST2` | `OaksLabScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 385 | aux:OaksLab.asm | `TEXT_OAKSLAB_OAK_BE_PATIENT` | `OaksLabOakBePatientText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 386 | aux:OaksLab.asm | `TEXT_OAKSLAB_OAK_CHOOSE_MON` | `OaksLabOakChooseMonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 387 | aux:OaksLab.asm | `TEXT_OAKSLAB_OAK_DONT_GO_AWAY_YET` | `OaksLabOakDontGoAwayYetText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 388 | aux:OaksLab.asm | `TEXT_OAKSLAB_OAK_GOT_POKEDEX` | `OaksLabOakGotPokedexText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 389 | aux:OaksLab.asm | `TEXT_OAKSLAB_OAK_I_HAVE_A_REQUEST` | `OaksLabOakIHaveARequestText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 390 | aux:OaksLab.asm | `TEXT_OAKSLAB_OAK_MY_INVENTION_POKEDEX` | `OaksLabOakMyInventionPokedexText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 391 | aux:OaksLab.asm | `TEXT_OAKSLAB_OAK_THAT_WAS_MY_DREAM` | `OaksLabOakThatWasMyDreamText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 392 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_FED_UP_WITH_WAITING` | `OaksLabRivalFedUpWithWaitingText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 393 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_GRAMPS` | `OaksLabRivalGrampsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 394 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_ILL_TAKE_THIS_ONE` | `OaksLabRivalIllTakeThisOneText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 395 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_ILL_TAKE_YOU_ON` | `OaksLabRivalIllTakeYouOnText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 396 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_LEAVE_IT_ALL_TO_ME` | `OaksLabRivalLeaveItAllToMeText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 397 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_RECEIVED_MON` | `OaksLabRivalReceivedMonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 398 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_SMELL_YOU_LATER` | `OaksLabRivalSmellYouLaterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 399 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_WHAT_ABOUT_ME` | `OaksLabRivalWhatAboutMeText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 400 | aux:OaksLab.asm | `TEXT_OAKSLAB_RIVAL_WHAT_DID_YOU_CALL_ME_FOR` | `OaksLabRivalWhatDidYouCallMeForText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 401 | viridian_pokecenter@3,1 | `TEXT_VIRIDIANPOKECENTER_NURSE` | `ViridianPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 402 | viridian_pokecenter@10,5 | `TEXT_VIRIDIANPOKECENTER_GENTLEMAN` | `ViridianPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 403 | viridian_pokecenter@4,3 | `TEXT_VIRIDIANPOKECENTER_COOLTRAINER_M` | `ViridianPokecenterCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 404 | viridian_pokecenter@11,2 | `TEXT_VIRIDIANPOKECENTER_LINK_RECEPTIONIST` | `ViridianPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 405 | viridian_mart@0,5 | `TEXT_VIRIDIANMART_CLERK` | `ViridianMartClerkText` | `ligado_script` | script `gen1_viridianmartclerk` |
| 406 | viridian_mart@5,5 | `TEXT_VIRIDIANMART_YOUNGSTER` | `ViridianMartYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 407 | viridian_mart@3,3 | `TEXT_VIRIDIANMART_COOLTRAINER_M` | `ViridianMartCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 408 | aux:ViridianMart.asm | `TEXT_VIRIDIANMART_CLERK_PARCEL_QUEST` | `ViridianMartClerkParcelQuestText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 409 | aux:ViridianMart.asm | `TEXT_VIRIDIANMART_CLERK_YOU_CAME_FROM_PALLET_TOWN` | `ViridianMartClerkYouCameFromPalletTownText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 410 | viridian_school_house@3,5 | `TEXT_VIRIDIANSCHOOLHOUSE_BRUNETTE_GIRL` | `ViridianSchoolHouseBrunetteGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 411 | viridian_school_house@4,1 | `TEXT_VIRIDIANSCHOOLHOUSE_COOLTRAINER_F` | `ViridianSchoolHouseCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 412 | viridian_nickname_house@5,3 | `TEXT_VIRIDIANNICKNAMEHOUSE_BALDING_GUY` | `ViridianNicknameHouseBaldingGuyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 413 | viridian_nickname_house@1,4 | `TEXT_VIRIDIANNICKNAMEHOUSE_LITTLE_GIRL` | `ViridianNicknameHouseLittleGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 414 | viridian_nickname_house@5,5 | `TEXT_VIRIDIANNICKNAMEHOUSE_SPEAROW` | `ViridianNicknameHouseSpearowText` | `ligado_script` | script `gen1_viridiannicknamehousespearowtext` |
| 415 | viridian_nickname_house@4,0 | `TEXT_VIRIDIANNICKNAMEHOUSE_SPEARY_SIGN` | `ViridianNicknameHouseSpearySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 416 | viridian_gym@2,1 | `TEXT_VIRIDIANGYM_GIOVANNI` | `ViridianGymGiovanniText` | `ligado_script` | script `gen1_viridiangymgiovannitext` |
| 417 | viridian_gym@12,7 | `TEXT_VIRIDIANGYM_COOLTRAINER_M1` | `ViridianGymCooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 418 | viridian_gym@11,11 | `TEXT_VIRIDIANGYM_HIKER1` | `ViridianGymHiker1Text` | `generico_treinador` | helper TalkToTrainer |
| 419 | viridian_gym@10,7 | `TEXT_VIRIDIANGYM_ROCKER1` | `ViridianGymRocker1Text` | `generico_treinador` | helper TalkToTrainer |
| 420 | viridian_gym@3,7 | `TEXT_VIRIDIANGYM_HIKER2` | `ViridianGymHiker2Text` | `generico_treinador` | helper TalkToTrainer |
| 421 | viridian_gym@13,5 | `TEXT_VIRIDIANGYM_COOLTRAINER_M2` | `ViridianGymCooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 422 | viridian_gym@10,1 | `TEXT_VIRIDIANGYM_HIKER3` | `ViridianGymHiker3Text` | `generico_treinador` | helper TalkToTrainer |
| 423 | viridian_gym@2,16 | `TEXT_VIRIDIANGYM_ROCKER2` | `ViridianGymRocker2Text` | `generico_treinador` | helper TalkToTrainer |
| 424 | viridian_gym@6,5 | `TEXT_VIRIDIANGYM_COOLTRAINER_M3` | `ViridianGymCooltrainerM3Text` | `generico_treinador` | helper TalkToTrainer |
| 425 | viridian_gym@16,15 | `TEXT_VIRIDIANGYM_GYM_GUIDE` | `ViridianGymGymGuideText` | `ligado_script` | script `gen1_viridiangymgymguidetext` |
| 426 | viridian_gym@16,9 | `TEXT_VIRIDIANGYM_REVIVE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 427 | aux:ViridianGym.asm | `TEXT_VIRIDIANGYM_GIOVANNI_EARTH_BADGE_INFO` | `ViridianGymGiovanniEarthBadgeInfoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 428 | aux:ViridianGym.asm | `TEXT_VIRIDIANGYM_GIOVANNI_RECEIVED_TM27` | `ViridianGymGiovanniReceivedTM27Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 429 | aux:ViridianGym.asm | `TEXT_VIRIDIANGYM_GIOVANNI_TM27_NO_ROOM` | `ViridianGymGiovanniTM27NoRoomText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 430 | digletts_cave_route_2@3,3 | `TEXT_DIGLETTSCAVEROUTE2_FISHING_GURU` | `DiglettsCaveRoute2FishingGuruText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 431 | viridian_forest_north_gate@3,2 | `TEXT_VIRIDIANFORESTNORTHGATE_SUPER_NERD` | `ViridianForestNorthGateSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 432 | viridian_forest_north_gate@2,5 | `TEXT_VIRIDIANFORESTNORTHGATE_GRAMPS` | `ViridianForestNorthGateGrampsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 433 | route_2_trade_house@2,4 | `TEXT_ROUTE2TRADEHOUSE_SCIENTIST` | `Route2TradeHouseScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 434 | route_2_trade_house@4,1 | `TEXT_ROUTE2TRADEHOUSE_GAMEBOY_KID` | `Route2TradeHouseGameboyKidText` | `generico_trade` | troca in-game |
| 435 | route_2_gate@1,4 | `TEXT_ROUTE2GATE_OAKS_AIDE` | `Route2GateOaksAideText` | `ligado_runtime` | referência literal no runtime |
| 436 | route_2_gate@5,4 | `TEXT_ROUTE2GATE_YOUNGSTER` | `Route2GateYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 437 | viridian_forest_south_gate@8,4 | `TEXT_VIRIDIANFORESTSOUTHGATE_GIRL` | `ViridianForestSouthGateGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 438 | viridian_forest_south_gate@2,4 | `TEXT_VIRIDIANFORESTSOUTHGATE_LITTLE_GIRL` | `ViridianForestSouthGateLittleGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 439 | viridian_forest@24,40 | `TEXT_VIRIDIANFOREST_TRAINER_TIPS1` | `ViridianForestTrainerTips1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 440 | viridian_forest@16,32 | `TEXT_VIRIDIANFOREST_USE_ANTIDOTE_SIGN` | `ViridianForestUseAntidoteSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 441 | viridian_forest@26,17 | `TEXT_VIRIDIANFOREST_TRAINER_TIPS2` | `ViridianForestTrainerTips2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 442 | viridian_forest@4,24 | `TEXT_VIRIDIANFOREST_TRAINER_TIPS3` | `ViridianForestTrainerTips3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 443 | viridian_forest@18,45 | `TEXT_VIRIDIANFOREST_TRAINER_TIPS4` | `ViridianForestTrainerTips4Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 444 | viridian_forest@2,1 | `TEXT_VIRIDIANFOREST_LEAVING_SIGN` | `ViridianForestLeavingSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 445 | viridian_forest@16,43 | `TEXT_VIRIDIANFOREST_YOUNGSTER1` | `ViridianForestYoungster1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 446 | viridian_forest@30,33 | `TEXT_VIRIDIANFOREST_YOUNGSTER2` | `ViridianForestYoungster2Text` | `generico_treinador` | helper TalkToTrainer |
| 447 | viridian_forest@30,19 | `TEXT_VIRIDIANFOREST_YOUNGSTER3` | `ViridianForestYoungster3Text` | `generico_treinador` | helper TalkToTrainer |
| 448 | viridian_forest@2,18 | `TEXT_VIRIDIANFOREST_YOUNGSTER4` | `ViridianForestYoungster4Text` | `generico_treinador` | helper TalkToTrainer |
| 449 | viridian_forest@25,11 | `TEXT_VIRIDIANFOREST_ANTIDOTE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 450 | viridian_forest@12,29 | `TEXT_VIRIDIANFOREST_POTION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 451 | viridian_forest@1,31 | `TEXT_VIRIDIANFOREST_POKE_BALL` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 452 | viridian_forest@27,40 | `TEXT_VIRIDIANFOREST_YOUNGSTER5` | `ViridianForestYoungster5Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 453 | museum_1f@12,4 | `TEXT_MUSEUM1F_SCIENTIST1` | `Museum1FScientist1Text` | `ligado_runtime` | referência literal no runtime |
| 454 | museum_1f@1,4 | `TEXT_MUSEUM1F_GAMBLER` | `Museum1FGamblerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 455 | museum_1f@15,2 | `TEXT_MUSEUM1F_SCIENTIST2` | `Museum1FScientist2Text` | `ligado_script` | script `gen1_museum1fscientist2text` |
| 456 | museum_1f@17,4 | `TEXT_MUSEUM1F_SCIENTIST3` | `Museum1FScientist3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 457 | museum_1f@16,2 | `TEXT_MUSEUM1F_OLD_AMBER` | `Museum1FOldAmberText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 458 | museum_2f@11,2 | `TEXT_MUSEUM2F_SPACE_SHUTTLE_SIGN` | `Museum2FSpaceShuttleSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 459 | museum_2f@2,5 | `TEXT_MUSEUM2F_MOON_STONE_SIGN` | `Museum2FMoonStoneSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 460 | museum_2f@1,7 | `TEXT_MUSEUM2F_YOUNGSTER` | `Museum2FYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 461 | museum_2f@0,5 | `TEXT_MUSEUM2F_GRAMPS` | `Museum2FGrampsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 462 | museum_2f@7,5 | `TEXT_MUSEUM2F_SCIENTIST` | `Museum2FScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 463 | museum_2f@11,5 | `TEXT_MUSEUM2F_BRUNETTE_GIRL` | `Museum2FBrunetteGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 464 | museum_2f@12,5 | `TEXT_MUSEUM2F_HIKER` | `Museum2FHikerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 465 | pewter_gym@4,1 | `TEXT_PEWTERGYM_BROCK` | `PewterGymBrockText` | `ligado_script` | script `gen1_pewtergymbrocktext` |
| 466 | pewter_gym@3,6 | `TEXT_PEWTERGYM_COOLTRAINER_M` | `PewterGymCooltrainerMText` | `generico_treinador` | helper TalkToTrainer |
| 467 | pewter_gym@7,10 | `TEXT_PEWTERGYM_GYM_GUIDE` | `PewterGymGuideText` | `ligado_runtime` | referência literal no runtime |
| 468 | aux:PewterGym.asm | `TEXT_PEWTERGYM_BROCK_WAIT_TAKE_THIS` | `PewterGymBrockWaitTakeThisText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 469 | aux:PewterGym.asm | `TEXT_PEWTERGYM_RECEIVED_TM34` | `PewterGymReceivedTM34Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 470 | aux:PewterGym.asm | `TEXT_PEWTERGYM_TM34_NO_ROOM` | `PewterGymTM34NoRoomText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 471 | pewter_nidoran_house@4,5 | `TEXT_PEWTERNIDORANHOUSE_NIDORAN` | `PewterNidoranHouseNidoranText` | `ligado_script` | script `gen1_pewternidoranhousenidorantext` |
| 472 | pewter_nidoran_house@3,5 | `TEXT_PEWTERNIDORANHOUSE_LITTLE_BOY` | `PewterNidoranHouseLittleBoyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 473 | pewter_nidoran_house@1,2 | `TEXT_PEWTERNIDORANHOUSE_MIDDLE_AGED_MAN` | `PewterNidoranHouseMiddleAgedManText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 474 | pewter_mart@0,5 | `TEXT_PEWTERMART_CLERK` | `PewterMartClerkText` | `generico_loja` | macro script_mart |
| 475 | pewter_mart@3,3 | `TEXT_PEWTERMART_YOUNGSTER` | `PewterMartYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 476 | pewter_mart@5,5 | `TEXT_PEWTERMART_SUPER_NERD` | `PewterMartSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 477 | pewter_speech_house@2,3 | `TEXT_PEWTERSPEECHHOUSE_GAMBLER` | `PewterSpeechHouseGamblerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 478 | pewter_speech_house@4,5 | `TEXT_PEWTERSPEECHHOUSE_YOUNGSTER` | `PewterSpeechHouseYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 479 | pewter_pokecenter@3,1 | `TEXT_PEWTERPOKECENTER_NURSE` | `PewterPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 480 | pewter_pokecenter@11,7 | `TEXT_PEWTERPOKECENTER_GENTLEMAN` | `PewterPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 481 | pewter_pokecenter@1,3 | `TEXT_PEWTERPOKECENTER_JIGGLYPUFF` | `PewterPokecenterJigglypuffText` | `ligado_script` | script `gen1_pewterpokecenterjigglypufftext` |
| 482 | pewter_pokecenter@11,2 | `TEXT_PEWTERPOKECENTER_LINK_RECEPTIONIST` | `PewterPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 483 | mt_moon_1f@15,23 | `TEXT_MTMOON1F_BEWARE_ZUBAT_SIGN` | `MtMoon1FBewareZubatSign` | `generico_texto_simples` | texto sem efeitos colaterais |
| 484 | mt_moon_1f@5,6 | `TEXT_MTMOON1F_HIKER` | `MtMoon1FHikerText` | `generico_treinador` | helper TalkToTrainer |
| 485 | mt_moon_1f@12,16 | `TEXT_MTMOON1F_YOUNGSTER1` | `MtMoon1FYoungster1Text` | `generico_treinador` | helper TalkToTrainer |
| 486 | mt_moon_1f@30,4 | `TEXT_MTMOON1F_COOLTRAINER_F1` | `MtMoon1FCooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 487 | mt_moon_1f@24,31 | `TEXT_MTMOON1F_SUPER_NERD` | `MtMoon1FSuperNerdText` | `generico_treinador` | helper TalkToTrainer |
| 488 | mt_moon_1f@16,23 | `TEXT_MTMOON1F_COOLTRAINER_F2` | `MtMoon1FCooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 489 | mt_moon_1f@7,22 | `TEXT_MTMOON1F_YOUNGSTER2` | `MtMoon1FYoungster2Text` | `generico_treinador` | helper TalkToTrainer |
| 490 | mt_moon_1f@30,27 | `TEXT_MTMOON1F_YOUNGSTER3` | `MtMoon1FYoungster3Text` | `generico_treinador` | helper TalkToTrainer |
| 491 | mt_moon_1f@2,20 | `TEXT_MTMOON1F_POTION1` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 492 | mt_moon_1f@2,2 | `TEXT_MTMOON1F_MOON_STONE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 493 | mt_moon_1f@35,31 | `TEXT_MTMOON1F_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 494 | mt_moon_1f@36,23 | `TEXT_MTMOON1F_ESCAPE_ROPE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 495 | mt_moon_1f@20,33 | `TEXT_MTMOON1F_POTION2` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 496 | mt_moon_1f@5,32 | `TEXT_MTMOON1F_TM_WATER_GUN` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 497 | aux:MtMoonB1F.asm | `TEXT_MTMOONB1F_UNUSED` | `MtMoonB1FUnusedText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 498 | mt_moon_b2f@12,8 | `TEXT_MTMOONB2F_SUPER_NERD` | `MtMoonB2FSuperNerdText` | `ligado_script` | script `gen1_mtmoonb2fsupernerdtext` |
| 499 | mt_moon_b2f@11,16 | `TEXT_MTMOONB2F_ROCKET1` | `MtMoonB2FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 500 | mt_moon_b2f@15,22 | `TEXT_MTMOONB2F_ROCKET2` | `MtMoonB2FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 501 | mt_moon_b2f@29,11 | `TEXT_MTMOONB2F_ROCKET3` | `MtMoonB2FRocket3Text` | `generico_treinador` | helper TalkToTrainer |
| 502 | mt_moon_b2f@29,17 | `TEXT_MTMOONB2F_ROCKET4` | `MtMoonB2FRocket4Text` | `generico_treinador` | helper TalkToTrainer |
| 503 | mt_moon_b2f@12,6 | `TEXT_MTMOONB2F_DOME_FOSSIL` | `MtMoonB2FDomeFossilText` | `ligado_script` | script `gen1_mtmoonb2f_dome_fossil` |
| 504 | mt_moon_b2f@13,6 | `TEXT_MTMOONB2F_HELIX_FOSSIL` | `MtMoonB2FHelixFossilText` | `ligado_script` | script `gen1_mtmoonb2f_helix_fossil` |
| 505 | mt_moon_b2f@25,21 | `TEXT_MTMOONB2F_HP_UP` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 506 | mt_moon_b2f@29,5 | `TEXT_MTMOONB2F_TM_MEGA_PUNCH` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 507 | aux:MtMoonB2F.asm | `TEXT_MTMOONB2F_SUPER_NERD_THEN_THIS_IS_MINE` | `MtMoonB2FSuperNerdThenThisIsMineText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 508 | cerulean_trashed_house@3,0 | `TEXT_CERULEANTRASHEDHOUSE_WALL_HOLE` | `CeruleanTrashedHouseWallHoleText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 509 | cerulean_trashed_house@2,1 | `TEXT_CERULEANTRASHEDHOUSE_FISHING_GURU` | `CeruleanTrashedHouseFishingGuruText` | `ligado_script` | script `gen1_ceruleantrashedhousefishinggurutext` |
| 510 | cerulean_trashed_house@5,6 | `TEXT_CERULEANTRASHEDHOUSE_GIRL` | `CeruleanTrashedHouseGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 511 | cerulean_trade_house@5,4 | `TEXT_CERULEANTRADEHOUSE_GRANNY` | `CeruleanTradeHouseGrannyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 512 | cerulean_trade_house@1,2 | `TEXT_CERULEANTRADEHOUSE_GAMBLER` | `CeruleanTradeHouseGamblerText` | `generico_trade` | troca in-game |
| 513 | cerulean_pokecenter@3,1 | `TEXT_CERULEANPOKECENTER_NURSE` | `CeruleanPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 514 | cerulean_pokecenter@10,5 | `TEXT_CERULEANPOKECENTER_SUPER_NERD` | `CeruleanPokecenterSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 515 | cerulean_pokecenter@4,3 | `TEXT_CERULEANPOKECENTER_GENTLEMAN` | `CeruleanPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 516 | cerulean_pokecenter@11,2 | `TEXT_CERULEANPOKECENTER_LINK_RECEPTIONIST` | `CeruleanPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 517 | cerulean_gym@4,2 | `TEXT_CERULEANGYM_MISTY` | `CeruleanGymMistyText` | `ligado_script` | script `gen1_ceruleangymmistytext` |
| 518 | cerulean_gym@2,3 | `TEXT_CERULEANGYM_COOLTRAINER_F` | `CeruleanGymCooltrainerFText` | `generico_treinador` | helper TalkToTrainer |
| 519 | cerulean_gym@8,7 | `TEXT_CERULEANGYM_SWIMMER` | `CeruleanGymSwimmerText` | `generico_treinador` | helper TalkToTrainer |
| 520 | cerulean_gym@7,10 | `TEXT_CERULEANGYM_GYM_GUIDE` | `CeruleanGymGymGuideText` | `ligado_script` | script `gen1_ceruleangymgymguidetext` |
| 521 | aux:CeruleanGym.asm | `TEXT_CERULEANGYM_MISTY_CASCADE_BADGE_INFO` | `CeruleanGymMistyCascadeBadgeInfoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 522 | aux:CeruleanGym.asm | `TEXT_CERULEANGYM_MISTY_RECEIVED_TM11` | `CeruleanGymMistyReceivedTM11Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 523 | aux:CeruleanGym.asm | `TEXT_CERULEANGYM_MISTY_TM11_NO_ROOM` | `CeruleanGymMistyTM11NoRoomText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 524 | bike_shop@6,2 | `TEXT_BIKESHOP_CLERK` | `BikeShopClerkText` | `ligado_script` | script `gen1_bikeshopclerk` |
| 525 | bike_shop@5,6 | `TEXT_BIKESHOP_MIDDLE_AGED_WOMAN` | `BikeShopMiddleAgedWomanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 526 | bike_shop@1,3 | `TEXT_BIKESHOP_YOUNGSTER` | `BikeShopYoungsterText` | `ligado_script` | script `gen1_bikeshopyoungstertext` |
| 527 | cerulean_mart@0,5 | `TEXT_CERULEANMART_CLERK` | `CeruleanMartClerkText` | `generico_loja` | macro script_mart |
| 528 | cerulean_mart@3,4 | `TEXT_CERULEANMART_COOLTRAINER_M` | `CeruleanMartCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 529 | cerulean_mart@6,2 | `TEXT_CERULEANMART_COOLTRAINER_F` | `CeruleanMartCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 530 | mt_moon_pokecenter@3,1 | `TEXT_MTMOONPOKECENTER_NURSE` | `MtMoonPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 531 | mt_moon_pokecenter@4,3 | `TEXT_MTMOONPOKECENTER_YOUNGSTER` | `MtMoonPokecenterYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 532 | mt_moon_pokecenter@7,3 | `TEXT_MTMOONPOKECENTER_GENTLEMAN` | `MtMoonPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 533 | mt_moon_pokecenter@10,6 | `TEXT_MTMOONPOKECENTER_MAGIKARP_SALESMAN` | `MtMoonPokecenterMagikarpSalesmanText` | `ligado_script` | script `gen1_mtmoonpokecenter_magikarpsalesmantext` |
| 534 | mt_moon_pokecenter@7,2 | `TEXT_MTMOONPOKECENTER_CLIPBOARD` | `MtMoonPokecenterClipboardText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 535 | mt_moon_pokecenter@11,2 | `TEXT_MTMOONPOKECENTER_LINK_RECEPTIONIST` | `MtMoonPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 536 | route_5_gate@1,3 | `TEXT_ROUTE5GATE_GUARD` | `SaffronGateGuardText` | `ligado_runtime` | referência literal no runtime |
| 537 | aux:Route5Gate.asm | `TEXT_ROUTE5GATE_GUARD_GEE_IM_THIRSTY` | `SaffronGateGuardGeeImThirstyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 538 | aux:Route5Gate.asm | `TEXT_ROUTE5GATE_GUARD_GIVE_DRINK` | `SaffronGateGuardGiveDrinkText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 539 | underground_path_route_5@2,3 | `TEXT_UNDERGROUNDPATHROUTE5_LITTLE_GIRL` | `UndergroundPathRoute5LittleGirlText` | `generico_trade` | troca in-game |
| 540 | daycare@2,3 | `TEXT_DAYCARE_GENTLEMAN` | `DaycareGentlemanText` | `ligado_runtime` | referência literal no runtime |
| 541 | route_6_gate@6,2 | `TEXT_ROUTE6GATE_GUARD` | `SaffronGateGuardText` | `ligado_runtime` | referência literal no runtime |
| 542 | aux:Route6Gate.asm | `TEXT_ROUTE6GATE_GUARD_GEE_IM_THIRSTY` | `SaffronGateGuardGeeImThirstyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 543 | aux:Route6Gate.asm | `TEXT_ROUTE6GATE_GUARD_GIVE_DRINK` | `SaffronGateGuardGiveDrinkText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 544 | underground_path_route_6@2,3 | `TEXT_UNDERGROUNDPATHROUTE6_GIRL` | `UndergroundPathRoute6GirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 545 | route_7_gate@3,1 | `TEXT_ROUTE7GATE_GUARD` | `SaffronGateGuardText` | `ligado_runtime` | referência literal no runtime |
| 546 | aux:Route7Gate.asm | `TEXT_ROUTE7GATE_GUARD_GEE_IM_THIRSTY` | `SaffronGateGuardGeeImThirstyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 547 | aux:Route7Gate.asm | `TEXT_ROUTE7GATE_GUARD_GIVE_DRINK` | `SaffronGateGuardGiveDrinkText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 548 | underground_path_route_7@3,2 | `TEXT_UNDERGROUNDPATHROUTE7COPY_UNUSED_GIRL` | `UndergroundPathRoute7CopyUnusedGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 549 | underground_path_route_7@2,4 | `TEXT_UNDERGROUNDPATHROUTE7COPY_UNUSED_MIDDLE_AGED_MAN` | `UndergroundPathRoute7CopyUnusedMiddleAgedManText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 550 | aux:UndergroundPathRoute7.asm | `TEXT_UNDERGROUNDPATHROUTE7_MIDDLE_AGED_MAN` | `UndergroundPathRoute7MiddleAgedManText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 551 | route_8_gate@2,1 | `TEXT_ROUTE8GATE_GUARD` | `SaffronGateGuardText` | `ligado_runtime` | referência literal no runtime |
| 552 | aux:Route8Gate.asm | `TEXT_ROUTE8GATE_GUARD_GEE_IM_THIRSTY` | `SaffronGateGuardGeeImThirstyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 553 | aux:Route8Gate.asm | `TEXT_ROUTE8GATE_GUARD_GIVE_DRINK` | `SaffronGateGuardGiveDrinkText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 554 | underground_path_route_8@3,4 | `TEXT_UNDERGROUNDPATHROUTE8_GIRL` | `UndergroundPathRoute8GirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 555 | rock_tunnel_pokecenter@3,1 | `TEXT_ROCKTUNNELPOKECENTER_NURSE` | `RockTunnelPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 556 | rock_tunnel_pokecenter@7,3 | `TEXT_ROCKTUNNELPOKECENTER_GENTLEMAN` | `RockTunnelPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 557 | rock_tunnel_pokecenter@2,5 | `TEXT_ROCKTUNNELPOKECENTER_FISHER` | `RockTunnelPokecenterFisherText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 558 | rock_tunnel_pokecenter@11,2 | `TEXT_ROCKTUNNELPOKECENTER_LINK_RECEPTIONIST` | `RockTunnelPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 559 | rock_tunnel_1f@11,29 | `TEXT_ROCKTUNNEL1F_SIGN` | `RockTunnel1FSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 560 | rock_tunnel_1f@7,5 | `TEXT_ROCKTUNNEL1F_HIKER1` | `RockTunnel1FHiker1Text` | `generico_treinador` | helper TalkToTrainer |
| 561 | rock_tunnel_1f@5,16 | `TEXT_ROCKTUNNEL1F_HIKER2` | `RockTunnel1FHiker2Text` | `generico_treinador` | helper TalkToTrainer |
| 562 | rock_tunnel_1f@17,15 | `TEXT_ROCKTUNNEL1F_HIKER3` | `RockTunnel1FHiker3Text` | `generico_treinador` | helper TalkToTrainer |
| 563 | rock_tunnel_1f@23,8 | `TEXT_ROCKTUNNEL1F_SUPER_NERD` | `RockTunnel1FSuperNerdText` | `generico_treinador` | helper TalkToTrainer |
| 564 | rock_tunnel_1f@37,21 | `TEXT_ROCKTUNNEL1F_COOLTRAINER_F1` | `RockTunnel1FCooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 565 | rock_tunnel_1f@22,24 | `TEXT_ROCKTUNNEL1F_COOLTRAINER_F2` | `RockTunnel1FCooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 566 | rock_tunnel_1f@32,24 | `TEXT_ROCKTUNNEL1F_COOLTRAINER_F3` | `RockTunnel1FCooltrainerF3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 567 | power_plant@9,20 | `TEXT_POWERPLANT_VOLTORB1` | `PowerPlantVoltorb1Text` | `generico_estatico` | objeto com staticSpecies |
| 568 | power_plant@32,18 | `TEXT_POWERPLANT_VOLTORB2` | `PowerPlantVoltorb2Text` | `generico_estatico` | objeto com staticSpecies |
| 569 | power_plant@21,25 | `TEXT_POWERPLANT_VOLTORB3` | `PowerPlantVoltorb3Text` | `generico_estatico` | objeto com staticSpecies |
| 570 | power_plant@25,18 | `TEXT_POWERPLANT_ELECTRODE1` | `PowerPlantElectrode1Text` | `generico_estatico` | objeto com staticSpecies |
| 571 | power_plant@23,34 | `TEXT_POWERPLANT_VOLTORB4` | `PowerPlantVoltorb4Text` | `generico_estatico` | objeto com staticSpecies |
| 572 | power_plant@26,28 | `TEXT_POWERPLANT_VOLTORB5` | `PowerPlantVoltorb5Text` | `generico_estatico` | objeto com staticSpecies |
| 573 | power_plant@21,14 | `TEXT_POWERPLANT_ELECTRODE2` | `PowerPlantElectrode2Text` | `generico_estatico` | objeto com staticSpecies |
| 574 | power_plant@37,32 | `TEXT_POWERPLANT_VOLTORB6` | `PowerPlantVoltorb6Text` | `generico_estatico` | objeto com staticSpecies |
| 575 | power_plant@4,9 | `TEXT_POWERPLANT_ZAPDOS` | `PowerPlantZapdosText` | `generico_estatico` | objeto com staticSpecies |
| 576 | power_plant@7,25 | `TEXT_POWERPLANT_CARBOS` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 577 | power_plant@28,3 | `TEXT_POWERPLANT_HP_UP` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 578 | power_plant@34,3 | `TEXT_POWERPLANT_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 579 | power_plant@26,32 | `TEXT_POWERPLANT_TM_THUNDER` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 580 | power_plant@20,32 | `TEXT_POWERPLANT_TM_REFLECT` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 581 | route_11_gate_1f@4,1 | `TEXT_ROUTE11GATE1F_GUARD` | `Route11Gate1FGuardText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 582 | digletts_cave_route_11@2,3 | `TEXT_DIGLETTSCAVEROUTE11_GAMBLER` | `DiglettsCaveRoute11GamblerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 583 | route_11_gate_2f@1,2 | `TEXT_ROUTE11GATE2F_LEFT_BINOCULARS` | `Route11Gate2FLeftBinocularsText` | `ligado_script` | script `gen1_route11gate2fleftbinocularstext` |
| 584 | route_11_gate_2f@6,2 | `TEXT_ROUTE11GATE2F_RIGHT_BINOCULARS` | `Route11Gate2FRightBinocularsText` | `ligado_script` | script `gen1_route11gate2frightbinocularstext` |
| 585 | route_11_gate_2f@4,2 | `TEXT_ROUTE11GATE2F_YOUNGSTER` | `Route11Gate2FYoungsterText` | `generico_trade` | troca in-game |
| 586 | route_11_gate_2f@2,6 | `TEXT_ROUTE11GATE2F_OAKS_AIDE` | `Route11Gate2FOaksAideText` | `ligado_runtime` | referência literal no runtime |
| 587 | route_12_gate_1f@1,3 | `TEXT_ROUTE12GATE1F_GUARD` | `Route12Gate1FGuardText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 588 | bills_house@6,5 | `TEXT_BILLSHOUSE_BILL_POKEMON` | `BillsHouseBillPokemonText` | `ligado_script` | script `gen1_billshousebillpokemontext` |
| 589 | bills_house@4,4 | `TEXT_BILLSHOUSE_BILL_SS_TICKET` | `BillsHouseBillSSTicketText` | `ligado_script` | script `gen1_billshousebillsstickettext` |
| 590 | bills_house@6,5 | `TEXT_BILLSHOUSE_BILL_CHECK_OUT_MY_RARE_POKEMON` | `BillsHouseBillCheckOutMyRarePokemonText` | `ligado_runtime` | referência literal no runtime |
| 591 | aux:BillsHouse.asm | `TEXT_BILLSHOUSE_ACTIVATE_PC` | `BillsHouseActivatePCScript` | `generico_pc` | macro script_bills_pc |
| 592 | vermilion_pokecenter@3,1 | `TEXT_VERMILIONPOKECENTER_NURSE` | `VermilionPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 593 | vermilion_pokecenter@10,5 | `TEXT_VERMILIONPOKECENTER_FISHING_GURU` | `VermilionPokecenterFishingGuruText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 594 | vermilion_pokecenter@5,4 | `TEXT_VERMILIONPOKECENTER_SAILOR` | `VermilionPokecenterSailorText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 595 | vermilion_pokecenter@11,2 | `TEXT_VERMILIONPOKECENTER_LINK_RECEPTIONIST` | `VermilionPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 596 | pokemon_fan_club@1,0 | `TEXT_POKEMONFANCLUB_SIGN_1` | `PokemonFanClubSign1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 597 | pokemon_fan_club@6,0 | `TEXT_POKEMONFANCLUB_SIGN_2` | `PokemonFanClubSign2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 598 | pokemon_fan_club@6,3 | `TEXT_POKEMONFANCLUB_PIKACHU_FAN` | `PokemonFanClubPikachuFanText` | `ligado_script` | script `gen1_pokemonfanclubpikachufantext` |
| 599 | pokemon_fan_club@1,3 | `TEXT_POKEMONFANCLUB_SEEL_FAN` | `PokemonFanClubSeelFanText` | `ligado_script` | script `gen1_pokemonfanclubseelfantext` |
| 600 | pokemon_fan_club@6,4 | `TEXT_POKEMONFANCLUB_PIKACHU` | `PokemonFanClubPikachuText` | `ligado_script` | script `gen1_pokemonfanclubpikachutext` |
| 601 | pokemon_fan_club@1,4 | `TEXT_POKEMONFANCLUB_SEEL` | `PokemonFanClubSeelText` | `ligado_script` | script `gen1_pokemonfanclubseeltext` |
| 602 | pokemon_fan_club@3,1 | `TEXT_POKEMONFANCLUB_CHAIRMAN` | `PokemonFanClubChairmanText` | `ligado_script` | script `gen1_pokemonfanclubchairmantext` |
| 603 | pokemon_fan_club@5,1 | `TEXT_POKEMONFANCLUB_RECEPTIONIST` | `PokemonFanClubReceptionistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 604 | vermilion_mart@0,5 | `TEXT_VERMILIONMART_CLERK` | `VermilionMartClerkText` | `generico_loja` | macro script_mart |
| 605 | vermilion_mart@5,6 | `TEXT_VERMILIONMART_COOLTRAINER_M` | `VermilionMartCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 606 | vermilion_mart@3,3 | `TEXT_VERMILIONMART_COOLTRAINER_F` | `VermilionMartCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 607 | vermilion_gym@5,1 | `TEXT_VERMILIONGYM_LT_SURGE` | `VermilionGymLTSurgeText` | `ligado_script` | script `gen1_vermiliongymltsurgetext` |
| 608 | vermilion_gym@9,6 | `TEXT_VERMILIONGYM_GENTLEMAN` | `VermilionGymGentlemanText` | `generico_treinador` | helper TalkToTrainer |
| 609 | vermilion_gym@3,8 | `TEXT_VERMILIONGYM_SUPER_NERD` | `VermilionGymSuperNerdText` | `generico_treinador` | helper TalkToTrainer |
| 610 | vermilion_gym@0,10 | `TEXT_VERMILIONGYM_SAILOR` | `VermilionGymSailorText` | `generico_treinador` | helper TalkToTrainer |
| 611 | vermilion_gym@4,14 | `TEXT_VERMILIONGYM_GYM_GUIDE` | `VermilionGymGymGuideText` | `ligado_script` | script `gen1_vermiliongymgymguidetext` |
| 612 | aux:VermilionGym.asm | `TEXT_VERMILIONGYM_LT_SURGE_RECEIVED_TM24` | `VermilionGymLTSurgeReceivedTM24Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 613 | aux:VermilionGym.asm | `TEXT_VERMILIONGYM_LT_SURGE_THUNDER_BADGE_INFO` | `VermilionGymLTSurgeThunderBadgeInfoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 614 | aux:VermilionGym.asm | `TEXT_VERMILIONGYM_LT_SURGE_TM24_NO_ROOM` | `VermilionGymLTSurgeTM24NoRoomText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 615 | vermilion_pidgey_house@5,3 | `TEXT_VERMILIONPIDGEYHOUSE_YOUNGSTER` | `VermilionPidgeyHouseYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 616 | vermilion_pidgey_house@3,5 | `TEXT_VERMILIONPIDGEYHOUSE_PIDGEY` | `VermilionPidgeyHousePidgeyText` | `ligado_script` | script `gen1_vermilionpidgeyhousepidgeytext` |
| 617 | vermilion_pidgey_house@4,3 | `TEXT_VERMILIONPIDGEYHOUSE_LETTER` | `VermilionPidgeyHouseLetterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 618 | aux:VermilionDock.asm | `TEXT_VERMILIONDOCK_UNUSED` | `VermilionDockUnusedText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 619 | ss_anne_1f@12,6 | `TEXT_SSANNE1F_WAITER` | `SSAnne1FWaiterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 620 | ss_anne_1f@27,5 | `TEXT_SSANNE1F_SAILOR` | `SSAnne1FSailorText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 621 | ss_anne_2f@3,7 | `TEXT_SSANNE2F_WAITER` | `SSAnne2FWaiterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 622 | ss_anne_2f@36,4 | `TEXT_SSANNE2F_RIVAL` | `SSAnne2FRivalText` | `ligado_script` | script `gen1_ssanne2frival` |
| 623 | aux:SSAnne2F.asm | `TEXT_SSANNE2F_RIVAL_CUT_MASTER` | `SSAnne2FRivalCutMasterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 624 | ss_anne_3f@9,3 | `TEXT_SSANNE3F_SAILOR` | `SSAnne3FSailorText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 625 | ss_anne_bow@5,2 | `TEXT_SSANNEBOW_SUPER_NERD` | `SSAnneBowSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 626 | ss_anne_bow@4,9 | `TEXT_SSANNEBOW_SAILOR1` | `SSAnneBowSailor1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 627 | ss_anne_bow@7,11 | `TEXT_SSANNEBOW_COOLTRAINER_M` | `SSAnneBowCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 628 | ss_anne_bow@4,4 | `TEXT_SSANNEBOW_SAILOR2` | `SSAnneBowSailor2Text` | `generico_treinador` | helper TalkToTrainer |
| 629 | ss_anne_bow@10,8 | `TEXT_SSANNEBOW_SAILOR3` | `SSAnneBowSailor3Text` | `generico_treinador` | helper TalkToTrainer |
| 630 | ss_anne_kitchen@1,8 | `TEXT_SSANNEKITCHEN_COOK1` | `SSAnneKitchenCook1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 631 | ss_anne_kitchen@5,8 | `TEXT_SSANNEKITCHEN_COOK2` | `SSAnneKitchenCook2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 632 | ss_anne_kitchen@9,7 | `TEXT_SSANNEKITCHEN_COOK3` | `SSAnneKitchenCook3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 633 | ss_anne_kitchen@13,6 | `TEXT_SSANNEKITCHEN_COOK4` | `SSAnneKitchenCook4Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 634 | ss_anne_kitchen@13,8 | `TEXT_SSANNEKITCHEN_COOK5` | `SSAnneKitchenCook5Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 635 | ss_anne_kitchen@13,10 | `TEXT_SSANNEKITCHEN_COOK6` | `SSAnneKitchenCook6Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 636 | ss_anne_kitchen@11,13 | `TEXT_SSANNEKITCHEN_COOK7` | `SSAnneKitchenCook7Text` | `ligado_script` | script `gen1_ssannekitchencook7text` |
| 637 | ss_anne_captains_room@4,1 | `TEXT_SSANNECAPTAINSROOM_TRASH` | `SSAnneCaptainsRoomTrashText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 638 | ss_anne_captains_room@1,2 | `TEXT_SSANNECAPTAINSROOM_SEASICK_BOOK` | `SSAnneCaptainsRoomSeasickBookText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 639 | ss_anne_captains_room@4,2 | `TEXT_SSANNECAPTAINSROOM_CAPTAIN` | `SSAnneCaptainsRoomCaptainText` | `ligado_script` | script `gen1_ssannecaptainsroomcaptaintext` |
| 640 | ss_anne_1f_rooms@2,3 | `TEXT_SSANNE1FROOMS_GENTLEMAN1` | `SSAnne1FRoomsGentleman1Text` | `generico_treinador` | helper TalkToTrainer |
| 641 | ss_anne_1f_rooms@11,4 | `TEXT_SSANNE1FROOMS_GENTLEMAN2` | `SSAnne1FRoomsGentleman2Text` | `generico_treinador` | helper TalkToTrainer |
| 642 | ss_anne_1f_rooms@11,14 | `TEXT_SSANNE1FROOMS_YOUNGSTER` | `SSAnne1FRoomsYoungsterText` | `generico_treinador` | helper TalkToTrainer |
| 643 | ss_anne_1f_rooms@13,11 | `TEXT_SSANNE1FROOMS_COOLTRAINER_F` | `SSAnne1FRoomsCooltrainerFText` | `generico_treinador` | helper TalkToTrainer |
| 644 | ss_anne_1f_rooms@22,3 | `TEXT_SSANNE1FROOMS_GIRL1` | `SSAnne1FRoomsGirl1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 645 | ss_anne_1f_rooms@0,14 | `TEXT_SSANNE1FROOMS_MIDDLE_AGED_MAN` | `SSAnne1FRoomsMiddleAgedManText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 646 | ss_anne_1f_rooms@2,11 | `TEXT_SSANNE1FROOMS_LITTLE_GIRL` | `SSAnne1FRoomsLittleGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 647 | ss_anne_1f_rooms@3,11 | `TEXT_SSANNE1FROOMS_WIGGLYTUFF` | `SSAnne1FRoomsWigglytuffText` | `ligado_script` | script `gen1_ssanne1froomswigglytufftext` |
| 648 | ss_anne_1f_rooms@10,13 | `TEXT_SSANNE1FROOMS_GIRL2` | `SSAnne1FRoomsGirl2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 649 | ss_anne_1f_rooms@12,15 | `TEXT_SSANNE1FROOMS_TM_BODY_SLAM` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 650 | ss_anne_1f_rooms@21,13 | `TEXT_SSANNE1FROOMS_GENTLEMAN3` | `SSAnne1FRoomsGentleman3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 651 | ss_anne_2f_rooms@10,2 | `TEXT_SSANNE2FROOMS_GENTLEMAN1` | `SSAnne2FRoomsGentleman1Text` | `generico_treinador` | helper TalkToTrainer |
| 652 | ss_anne_2f_rooms@13,4 | `TEXT_SSANNE2FROOMS_FISHER` | `SSAnne2FRoomsFisherText` | `generico_treinador` | helper TalkToTrainer |
| 653 | ss_anne_2f_rooms@0,14 | `TEXT_SSANNE2FROOMS_GENTLEMAN2` | `SSAnne2FRoomsGentleman2Text` | `generico_treinador` | helper TalkToTrainer |
| 654 | ss_anne_2f_rooms@2,11 | `TEXT_SSANNE2FROOMS_COOLTRAINER_F` | `SSAnne2FRoomsCooltrainerFText` | `generico_treinador` | helper TalkToTrainer |
| 655 | ss_anne_2f_rooms@1,2 | `TEXT_SSANNE2FROOMS_GENTLEMAN3` | `SSAnne2FRoomsGentleman3Text` | `ligado_script` | script `gen1_ssanne2froomsgentleman3text` |
| 656 | ss_anne_2f_rooms@12,1 | `TEXT_SSANNE2FROOMS_MAX_ETHER` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 657 | ss_anne_2f_rooms@21,2 | `TEXT_SSANNE2FROOMS_GENTLEMAN4` | `SSAnne2FRoomsGentleman4Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 658 | ss_anne_2f_rooms@22,1 | `TEXT_SSANNE2FROOMS_GRAMPS` | `SSAnne2FRoomsGrampsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 659 | ss_anne_2f_rooms@0,12 | `TEXT_SSANNE2FROOMS_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 660 | ss_anne_2f_rooms@12,12 | `TEXT_SSANNE2FROOMS_GENTLEMAN5` | `SSAnne2FRoomsGentleman5Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 661 | ss_anne_2f_rooms@11,14 | `TEXT_SSANNE2FROOMS_LITTLE_BOY` | `SSAnne2FRoomsLittleBoyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 662 | ss_anne_2f_rooms@22,12 | `TEXT_SSANNE2FROOMS_BRUNETTE_GIRL` | `SSAnne2FRoomsBrunetteGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 663 | ss_anne_2f_rooms@20,12 | `TEXT_SSANNE2FROOMS_BEAUTY` | `SSAnne2FRoomsBeautyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 664 | ss_anne_b1f_rooms@0,13 | `TEXT_SSANNEB1FROOMS_SAILOR1` | `SSAnneB1FRoomsSailor1Text` | `generico_treinador` | helper TalkToTrainer |
| 665 | ss_anne_b1f_rooms@2,11 | `TEXT_SSANNEB1FROOMS_SAILOR2` | `SSAnneB1FRoomsSailor2Text` | `generico_treinador` | helper TalkToTrainer |
| 666 | ss_anne_b1f_rooms@12,3 | `TEXT_SSANNEB1FROOMS_SAILOR3` | `SSAnneB1FRoomsSailor3Text` | `generico_treinador` | helper TalkToTrainer |
| 667 | ss_anne_b1f_rooms@22,2 | `TEXT_SSANNEB1FROOMS_SAILOR4` | `SSAnneB1FRoomsSailor4Text` | `generico_treinador` | helper TalkToTrainer |
| 668 | ss_anne_b1f_rooms@0,2 | `TEXT_SSANNEB1FROOMS_SAILOR5` | `SSAnneB1FRoomsSailor5Text` | `generico_treinador` | helper TalkToTrainer |
| 669 | ss_anne_b1f_rooms@0,4 | `TEXT_SSANNEB1FROOMS_FISHER` | `SSAnneB1FRoomsFisherText` | `generico_treinador` | helper TalkToTrainer |
| 670 | ss_anne_b1f_rooms@10,13 | `TEXT_SSANNEB1FROOMS_SUPER_NERD` | `SSAnneB1FRoomsSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 671 | ss_anne_b1f_rooms@11,12 | `TEXT_SSANNEB1FROOMS_MACHOKE` | `SSAnneB1FRoomsMachokeText` | `ligado_script` | script `gen1_ssanneb1froomsmachoketext` |
| 672 | ss_anne_b1f_rooms@20,2 | `TEXT_SSANNEB1FROOMS_ETHER` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 673 | ss_anne_b1f_rooms@10,2 | `TEXT_SSANNEB1FROOMS_TM_REST` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 674 | ss_anne_b1f_rooms@12,11 | `TEXT_SSANNEB1FROOMS_MAX_POTION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 675 | victory_road_1f@7,5 | `TEXT_VICTORYROAD1F_COOLTRAINER_F` | `VictoryRoad1FCooltrainerFText` | `generico_treinador` | helper TalkToTrainer |
| 676 | victory_road_1f@3,2 | `TEXT_VICTORYROAD1F_COOLTRAINER_M` | `VictoryRoad1FCooltrainerMText` | `generico_treinador` | helper TalkToTrainer |
| 677 | victory_road_1f@11,0 | `TEXT_VICTORYROAD1F_TM_SKY_ATTACK` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 678 | victory_road_1f@9,2 | `TEXT_VICTORYROAD1F_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 679 | victory_road_1f@5,15 | `TEXT_VICTORYROAD1F_BOULDER1` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 680 | victory_road_1f@14,2 | `TEXT_VICTORYROAD1F_BOULDER2` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 681 | victory_road_1f@2,10 | `TEXT_VICTORYROAD1F_BOULDER3` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 682 | lances_room@6,1 | `TEXT_LANCESROOM_LANCE` | `LancesRoomLanceText` | `generico_treinador` | helper TalkToTrainer |
| 683 | hall_of_fame@5,2 | `TEXT_HALLOFFAME_OAK` | `HallOfFameOakText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 684 | champions_room@4,2 | `TEXT_CHAMPIONSROOM_RIVAL` | `ChampionsRoomRivalText` | `ligado_script` | script `gen1_championsroomrival` |
| 685 | champions_room@3,7 | `TEXT_CHAMPIONSROOM_OAK` | `ChampionsRoomOakText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 686 | aux:ChampionsRoom.asm | `TEXT_CHAMPIONSROOM_OAK_COME_WITH_ME` | `ChampionsRoomOakComeWithMeText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 687 | aux:ChampionsRoom.asm | `TEXT_CHAMPIONSROOM_OAK_CONGRATULATES_PLAYER` | `ChampionsRoomOakCongratulatesPlayerText` | `ligado_script` | script `gen1_championsroomoakcongratulatesplayertext` |
| 688 | aux:ChampionsRoom.asm | `TEXT_CHAMPIONSROOM_OAK_DISAPPOINTED_WITH_RIVAL` | `ChampionsRoomOakDisappointedWithRivalText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 689 | celadon_mart_1f@11,4 | `TEXT_CELADONMART1F_DIRECTORY_SIGN` | `CeladonMart1FDirectorySignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 690 | celadon_mart_1f@14,1 | `TEXT_CELADONMART1F_CURRENT_FLOOR_SIGN` | `CeladonMart1FCurrentFloorSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 691 | celadon_mart_1f@8,3 | `TEXT_CELADONMART1F_RECEPTIONIST` | `CeladonMart1FReceptionistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 692 | celadon_mart_2f@14,1 | `TEXT_CELADONMART2F_CURRENT_FLOOR_SIGN` | `CeladonMart2FCurrentFloorSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 693 | celadon_mart_2f@5,3 | `TEXT_CELADONMART2F_CLERK1` | `CeladonMart2FClerk1Text` | `generico_loja` | macro script_mart |
| 694 | celadon_mart_2f@6,3 | `TEXT_CELADONMART2F_CLERK2` | `CeladonMart2FClerk2Text` | `generico_loja` | macro script_mart |
| 695 | celadon_mart_2f@19,5 | `TEXT_CELADONMART2F_MIDDLE_AGED_MAN` | `CeladonMart2FMiddleAgedManText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 696 | celadon_mart_2f@14,4 | `TEXT_CELADONMART2F_GIRL` | `CeladonMart2FGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 697 | celadon_mart_3f@2,4 | `TEXT_CELADONMART3F_SNES1` | `CeladonMart3FSNESText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 698 | celadon_mart_3f@3,4 | `TEXT_CELADONMART3F_RPG` | `CeladonMart3FRPGText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 699 | celadon_mart_3f@5,4 | `TEXT_CELADONMART3F_SNES2` | `CeladonMart3FSNESText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 700 | celadon_mart_3f@6,4 | `TEXT_CELADONMART3F_SPORTS_GAME` | `CeladonMart3FSportsGameText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 701 | celadon_mart_3f@2,6 | `TEXT_CELADONMART3F_SNES3` | `CeladonMart3FSNESText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 702 | celadon_mart_3f@3,6 | `TEXT_CELADONMART3F_PUZZLE_GAME` | `CeladonMart3FPuzzleGameText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 703 | celadon_mart_3f@5,6 | `TEXT_CELADONMART3F_SNES4` | `CeladonMart3FSNESText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 704 | celadon_mart_3f@6,6 | `TEXT_CELADONMART3F_FIGHTING_GAME` | `CeladonMart3FFightingGameText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 705 | celadon_mart_3f@14,1 | `TEXT_CELADONMART3F_CURRENT_FLOOR_SIGN` | `CeladonMart3FCurrentFloorSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 706 | celadon_mart_3f@4,1 | `TEXT_CELADONMART3F_POKEMON_POSTER1` | `CeladonMart3FPokemonPosterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 707 | celadon_mart_3f@6,1 | `TEXT_CELADONMART3F_POKEMON_POSTER2` | `CeladonMart3FPokemonPosterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 708 | celadon_mart_3f@10,1 | `TEXT_CELADONMART3F_POKEMON_POSTER3` | `CeladonMart3FPokemonPosterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 709 | celadon_mart_3f@16,5 | `TEXT_CELADONMART3F_CLERK` | `CeladonMart3FClerkText` | `ligado_script` | script `gen1_celadonmart3fclerktext` |
| 710 | celadon_mart_3f@11,6 | `TEXT_CELADONMART3F_GAMEBOY_KID1` | `CeladonMart3FGameBoyKid1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 711 | celadon_mart_3f@7,2 | `TEXT_CELADONMART3F_GAMEBOY_KID2` | `CeladonMart3FGameBoyKid2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 712 | celadon_mart_3f@8,2 | `TEXT_CELADONMART3F_GAMEBOY_KID3` | `CeladonMart3FGameBoyKid3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 713 | celadon_mart_3f@2,5 | `TEXT_CELADONMART3F_LITTLE_BOY` | `CeladonMart3FLittleBoyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 714 | celadon_mart_4f@14,1 | `TEXT_CELADONMART4F_CURRENT_FLOOR_SIGN` | `CeladonMart4FCurrentFloorSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 715 | celadon_mart_4f@5,7 | `TEXT_CELADONMART4F_CLERK` | `CeladonMart4FClerkText` | `generico_loja` | macro script_mart |
| 716 | celadon_mart_4f@15,5 | `TEXT_CELADONMART4F_SUPER_NERD` | `CeladonMart4FSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 717 | celadon_mart_4f@5,2 | `TEXT_CELADONMART4F_YOUNGSTER` | `CeladonMart4FYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 718 | celadon_mart_roof@10,1 | `TEXT_CELADONMARTROOF_VENDING_MACHINE1` | `CeladonMartRoofVendingMachineText` | `ligado_runtime` | referência literal no runtime |
| 719 | celadon_mart_roof@11,1 | `TEXT_CELADONMARTROOF_VENDING_MACHINE2` | `CeladonMartRoofVendingMachineText` | `ligado_runtime` | referência literal no runtime |
| 720 | celadon_mart_roof@12,2 | `TEXT_CELADONMARTROOF_VENDING_MACHINE3` | `CeladonMartRoofVendingMachineText` | `ligado_runtime` | referência literal no runtime |
| 721 | celadon_mart_roof@13,2 | `TEXT_CELADONMARTROOF_CURRENT_FLOOR_SIGN` | `CeladonMartRoofCurrentFloorSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 722 | celadon_mart_roof@10,4 | `TEXT_CELADONMARTROOF_SUPER_NERD` | `CeladonMartRoofSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 723 | celadon_mart_roof@5,5 | `TEXT_CELADONMARTROOF_LITTLE_GIRL` | `CeladonMartRoofLittleGirlText` | `ligado_runtime` | referência literal no runtime |
| 724 | celadon_mart_elevator@3,0 | `TEXT_CELADONMARTELEVATOR` | `CeladonMartElevatorText` | `ligado_runtime` | referência literal no runtime |
| 725 | celadon_mansion_1f@4,9 | `TEXT_CELADONMANSION1F_MANAGERS_SUITE_SIGN` | `CeladonMansion1FManagersSuiteSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 726 | celadon_mansion_1f@0,5 | `TEXT_CELADONMANSION1F_MEOWTH` | `CeladonMansion1FMeowthText` | `ligado_script` | script `gen1_celadonmansion1fmeowthtext` |
| 727 | celadon_mansion_1f@1,5 | `TEXT_CELADONMANSION1F_GRANNY` | `CeladonMansion1FGrannyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 728 | celadon_mansion_1f@1,8 | `TEXT_CELADONMANSION1F_CLEFAIRY` | `CeladonMansion1FClefairyText` | `ligado_script` | script `gen1_celadonmansion1fclefairytext` |
| 729 | celadon_mansion_1f@4,4 | `TEXT_CELADONMANSION1F_NIDORANF` | `CeladonMansion1FNidoranFText` | `ligado_script` | script `gen1_celadonmansion1fnidoranftext` |
| 730 | celadon_mansion_2f@4,9 | `TEXT_CELADONMANSION2F_MEETING_ROOM_SIGN` | `CeladonMansion2FMeetingRoomSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 731 | celadon_mansion_3f@1,3 | `TEXT_CELADONMANSION3F_GAME_PROGRAM_PC` | `CeladonMansion3FGameProgramPCText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 732 | celadon_mansion_3f@4,3 | `TEXT_CELADONMANSION3F_PLAYING_GAME_PC` | `CeladonMansion3FPlayingGamePCText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 733 | celadon_mansion_3f@1,6 | `TEXT_CELADONMANSION3F_GAME_SCRIPT_PC` | `CeladonMansion3FGameScriptPCText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 734 | celadon_mansion_3f@4,9 | `TEXT_CELADONMANSION3F_DEV_ROOM_SIGN` | `CeladonMansion3FDevRoomSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 735 | celadon_mansion_3f@0,4 | `TEXT_CELADONMANSION3F_PROGRAMMER` | `CeladonMansion3FProgrammerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 736 | celadon_mansion_3f@3,4 | `TEXT_CELADONMANSION3F_GRAPHIC_ARTIST` | `CeladonMansion3FGraphicArtistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 737 | celadon_mansion_3f@0,7 | `TEXT_CELADONMANSION3F_WRITER` | `CeladonMansion3FWriterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 738 | celadon_mansion_3f@2,3 | `TEXT_CELADONMANSION3F_GAME_DESIGNER` | `CeladonMansion3FGameDesignerText` | `ligado_script` | script `gen1_celadonmansion3fgamedesignertext` |
| 739 | celadon_mansion_roof@3,7 | `TEXT_CELADONMANSIONROOF_HOUSE_SIGN` | `CeladonMansionRoofHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 740 | celadon_mansion_roof_house@2,2 | `TEXT_CELADONMANSION_ROOF_HOUSE_HIKER` | `CeladonMansionRoofHouseHikerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 741 | celadon_mansion_roof_house@4,3 | `TEXT_CELADONMANSION_ROOF_HOUSE_EEVEE_POKEBALL` | `CeladonMansionRoofHouseEeveePokeballText` | `ligado_script` | script `gen1_celadonmansion_roof_house_eevee_pokeballtext` |
| 742 | celadon_pokecenter@3,1 | `TEXT_CELADONPOKECENTER_NURSE` | `CeladonPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 743 | celadon_pokecenter@7,3 | `TEXT_CELADONPOKECENTER_GENTLEMAN` | `CeladonPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 744 | celadon_pokecenter@10,5 | `TEXT_CELADONPOKECENTER_BEAUTY` | `CeladonPokecenterBeautyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 745 | celadon_pokecenter@11,2 | `TEXT_CELADONPOKECENTER_LINK_RECEPTIONIST` | `CeladonPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 746 | celadon_gym@4,3 | `TEXT_CELADONGYM_ERIKA` | `CeladonGymErikaText` | `ligado_script` | script `gen1_celadongymerikatext` |
| 747 | celadon_gym@2,11 | `TEXT_CELADONGYM_COOLTRAINER_F1` | `CeladonGymCooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 748 | celadon_gym@7,10 | `TEXT_CELADONGYM_BEAUTY1` | `CeladonGymBeauty1Text` | `generico_treinador` | helper TalkToTrainer |
| 749 | celadon_gym@9,5 | `TEXT_CELADONGYM_COOLTRAINER_F2` | `CeladonGymCooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 750 | celadon_gym@1,5 | `TEXT_CELADONGYM_BEAUTY2` | `CeladonGymBeauty2Text` | `generico_treinador` | helper TalkToTrainer |
| 751 | celadon_gym@6,3 | `TEXT_CELADONGYM_COOLTRAINER_F3` | `CeladonGymCooltrainerF3Text` | `generico_treinador` | helper TalkToTrainer |
| 752 | celadon_gym@3,3 | `TEXT_CELADONGYM_BEAUTY3` | `CeladonGymBeauty3Text` | `generico_treinador` | helper TalkToTrainer |
| 753 | celadon_gym@5,3 | `TEXT_CELADONGYM_COOLTRAINER_F4` | `CeladonGymCooltrainerF4Text` | `generico_treinador` | helper TalkToTrainer |
| 754 | aux:CeladonGym.asm | `TEXT_CELADONGYM_RAINBOWBADGE_INFO` | `CeladonGymRainbowBadgeInfoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 755 | aux:CeladonGym.asm | `TEXT_CELADONGYM_RECEIVED_TM21` | `CeladonGymReceivedTM21Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 756 | aux:CeladonGym.asm | `TEXT_CELADONGYM_TM21_NO_ROOM` | `CeladonGymTM21NoRoomText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 757 | game_corner@9,4 | `TEXT_GAMECORNER_POSTER` | `GameCornerPosterText` | `ligado_script` | script `gen1_gamecornerposter` |
| 758 | game_corner@2,6 | `TEXT_GAMECORNER_BEAUTY1` | `GameCornerBeauty1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 759 | game_corner@5,6 | `TEXT_GAMECORNER_CLERK1` | `GameCornerClerk1Text` | `ligado_runtime` | referência literal no runtime |
| 760 | game_corner@2,10 | `TEXT_GAMECORNER_MIDDLE_AGED_MAN1` | `GameCornerMiddleAgedMan1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 761 | game_corner@2,13 | `TEXT_GAMECORNER_BEAUTY2` | `GameCornerBeauty2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 762 | game_corner@5,11 | `TEXT_GAMECORNER_FISHING_GURU` | `GameCornerFishingGuruText` | `ligado_runtime` | referência literal no runtime |
| 763 | game_corner@8,11 | `TEXT_GAMECORNER_MIDDLE_AGED_WOMAN` | `GameCornerMiddleAgedWomanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 764 | game_corner@8,14 | `TEXT_GAMECORNER_GYM_GUIDE` | `GameCornerGymGuideText` | `ligado_runtime` | referência literal no runtime |
| 765 | game_corner@11,15 | `TEXT_GAMECORNER_GAMBLER` | `GameCornerGamblerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 766 | game_corner@14,11 | `TEXT_GAMECORNER_CLERK2` | `GameCornerClerk2Text` | `ligado_runtime` | referência literal no runtime |
| 767 | game_corner@17,13 | `TEXT_GAMECORNER_GENTLEMAN` | `GameCornerGentlemanText` | `ligado_runtime` | referência literal no runtime |
| 768 | game_corner@9,5 | `TEXT_GAMECORNER_ROCKET` | `GameCornerRocketText` | `ligado_script` | script `gen1_gamecornerrockettext` |
| 769 | aux:GameCorner.asm | `TEXT_GAMECORNER_ROCKET_AFTER_BATTLE` | `GameCornerRocketAfterBattleText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 770 | celadon_mart_5f@14,1 | `TEXT_CELADONMART5F_CURRENT_FLOOR_SIGN` | `CeladonMart5FCurrentFloorSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 771 | celadon_mart_5f@14,5 | `TEXT_CELADONMART5F_GENTLEMAN` | `CeladonMart5FGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 772 | celadon_mart_5f@2,6 | `TEXT_CELADONMART5F_SAILOR` | `CeladonMart5FSailorText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 773 | celadon_mart_5f@5,3 | `TEXT_CELADONMART5F_CLERK1` | `CeladonMart5FClerk1Text` | `generico_loja` | macro script_mart |
| 774 | celadon_mart_5f@6,3 | `TEXT_CELADONMART5F_CLERK2` | `CeladonMart5FClerk2Text` | `generico_loja` | macro script_mart |
| 775 | game_corner_prize_room@2,2 | `TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_1` | `GameCornerPRizeRoomPrizeVendorText` | `ligado_premio` | lista de prêmios do Cassino |
| 776 | game_corner_prize_room@4,2 | `TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_2` | `GameCornerPRizeRoomPrizeVendorText` | `ligado_premio` | lista de prêmios do Cassino |
| 777 | game_corner_prize_room@6,2 | `TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_3` | `GameCornerPRizeRoomPrizeVendorText` | `ligado_premio` | lista de prêmios do Cassino |
| 778 | game_corner_prize_room@1,4 | `TEXT_GAMECORNERPRIZEROOM_BALDING_GUY` | `GameCornerPrizeRoomBaldingGuyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 779 | game_corner_prize_room@7,3 | `TEXT_GAMECORNERPRIZEROOM_GAMBLER` | `GameCornerPrizeRoomGamblerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 780 | celadon_diner@8,5 | `TEXT_CELADONDINER_COOK` | `CeladonDinerCookText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 781 | celadon_diner@7,2 | `TEXT_CELADONDINER_MIDDLE_AGED_WOMAN` | `CeladonDinerMiddleAgedWomanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 782 | celadon_diner@1,4 | `TEXT_CELADONDINER_MIDDLE_AGED_MAN` | `CeladonDinerMiddleAgedManText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 783 | celadon_diner@5,3 | `TEXT_CELADONDINER_FISHER` | `CeladonDinerFisherText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 784 | celadon_diner@0,1 | `TEXT_CELADONDINER_GYM_GUIDE` | `CeladonDinerGymGuideText` | `ligado_script` | script `gen1_celadondinergymguidetext` |
| 785 | celadon_chief_house@4,2 | `TEXT_CELADONCHIEFHOUSE_CHIEF` | `CeladonChiefHouseChiefText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 786 | celadon_chief_house@1,4 | `TEXT_CELADONCHIEFHOUSE_ROCKET` | `CeladonChiefHouseRocketText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 787 | celadon_chief_house@5,6 | `TEXT_CELADONCHIEFHOUSE_SAILOR` | `CeladonChiefHouseSailorText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 788 | celadon_hotel@3,1 | `TEXT_CELADONHOTEL_GRANNY` | `CeladonHotelGrannyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 789 | celadon_hotel@2,4 | `TEXT_CELADONHOTEL_BEAUTY` | `CeladonHotelBeautyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 790 | celadon_hotel@8,4 | `TEXT_CELADONHOTEL_SUPER_NERD` | `CeladonHotelSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 791 | lavender_pokecenter@3,1 | `TEXT_LAVENDERPOKECENTER_NURSE` | `LavenderPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 792 | lavender_pokecenter@5,3 | `TEXT_LAVENDERPOKECENTER_GENTLEMAN` | `LavenderPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 793 | lavender_pokecenter@2,6 | `TEXT_LAVENDERPOKECENTER_LITTLE_GIRL` | `LavenderPokecenterLittleGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 794 | lavender_pokecenter@11,2 | `TEXT_LAVENDERPOKECENTER_LINK_RECEPTIONIST` | `LavenderPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 795 | pokemon_tower_1f@15,13 | `TEXT_POKEMONTOWER1F_RECEPTIONIST` | `PokemonTower1FReceptionistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 796 | pokemon_tower_1f@6,8 | `TEXT_POKEMONTOWER1F_MIDDLE_AGED_WOMAN` | `PokemonTower1FMiddleAgedWomanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 797 | pokemon_tower_1f@8,12 | `TEXT_POKEMONTOWER1F_BALDING_GUY` | `PokemonTower1FBaldingGuyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 798 | pokemon_tower_1f@13,7 | `TEXT_POKEMONTOWER1F_GIRL` | `PokemonTower1FGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 799 | pokemon_tower_1f@17,7 | `TEXT_POKEMONTOWER1F_CHANNELER` | `PokemonTower1FChannelerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 800 | pokemon_tower_2f@14,5 | `TEXT_POKEMONTOWER2F_RIVAL` | `PokemonTower2FRivalText` | `ligado_script` | script `gen1_pokemontower2frival` |
| 801 | pokemon_tower_2f@3,7 | `TEXT_POKEMONTOWER2F_CHANNELER` | `PokemonTower2FChannelerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 802 | pokemon_tower_3f@12,3 | `TEXT_POKEMONTOWER3F_CHANNELER1` | `PokemonTower3FChanneler1Text` | `generico_treinador` | helper TalkToTrainer |
| 803 | pokemon_tower_3f@9,8 | `TEXT_POKEMONTOWER3F_CHANNELER2` | `PokemonTower3FChanneler2Text` | `generico_treinador` | helper TalkToTrainer |
| 804 | pokemon_tower_3f@10,13 | `TEXT_POKEMONTOWER3F_CHANNELER3` | `PokemonTower3FChanneler3Text` | `generico_treinador` | helper TalkToTrainer |
| 805 | pokemon_tower_3f@12,1 | `TEXT_POKEMONTOWER3F_ESCAPE_ROPE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 806 | pokemon_tower_4f@5,10 | `TEXT_POKEMONTOWER4F_CHANNELER1` | `PokemonTower4FChanneler1Text` | `generico_treinador` | helper TalkToTrainer |
| 807 | pokemon_tower_4f@15,7 | `TEXT_POKEMONTOWER4F_CHANNELER2` | `PokemonTower4FChanneler2Text` | `generico_treinador` | helper TalkToTrainer |
| 808 | pokemon_tower_4f@14,12 | `TEXT_POKEMONTOWER4F_CHANNELER3` | `PokemonTower4FChanneler3Text` | `generico_treinador` | helper TalkToTrainer |
| 809 | pokemon_tower_4f@12,10 | `TEXT_POKEMONTOWER4F_ELIXER` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 810 | pokemon_tower_4f@9,10 | `TEXT_POKEMONTOWER4F_AWAKENING` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 811 | pokemon_tower_4f@12,16 | `TEXT_POKEMONTOWER4F_HP_UP` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 812 | pokemon_tower_5f@12,8 | `TEXT_POKEMONTOWER5F_CHANNELER1` | `PokemonTower5FChanneler1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 813 | pokemon_tower_5f@17,7 | `TEXT_POKEMONTOWER5F_CHANNELER2` | `PokemonTower5FChanneler2Text` | `generico_treinador` | helper TalkToTrainer |
| 814 | pokemon_tower_5f@14,3 | `TEXT_POKEMONTOWER5F_CHANNELER3` | `PokemonTower5FChanneler3Text` | `generico_treinador` | helper TalkToTrainer |
| 815 | pokemon_tower_5f@6,10 | `TEXT_POKEMONTOWER5F_CHANNELER4` | `PokemonTower5FChanneler4Text` | `generico_treinador` | helper TalkToTrainer |
| 816 | pokemon_tower_5f@9,16 | `TEXT_POKEMONTOWER5F_CHANNELER5` | `PokemonTower5FChanneler5Text` | `generico_treinador` | helper TalkToTrainer |
| 817 | pokemon_tower_5f@6,14 | `TEXT_POKEMONTOWER5F_NUGGET` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 818 | aux:PokemonTower5F.asm | `TEXT_POKEMONTOWER5F_PURIFIEDZONE` | `PokemonTower5FPurifiedZoneText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 819 | pokemon_tower_6f@12,10 | `TEXT_POKEMONTOWER6F_CHANNELER1` | `PokemonTower6FChanneler1Text` | `generico_treinador` | helper TalkToTrainer |
| 820 | pokemon_tower_6f@9,5 | `TEXT_POKEMONTOWER6F_CHANNELER2` | `PokemonTower6FChanneler2Text` | `generico_treinador` | helper TalkToTrainer |
| 821 | pokemon_tower_6f@16,5 | `TEXT_POKEMONTOWER6F_CHANNELER3` | `PokemonTower6FChanneler3Text` | `generico_treinador` | helper TalkToTrainer |
| 822 | pokemon_tower_6f@6,8 | `TEXT_POKEMONTOWER6F_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 823 | pokemon_tower_6f@14,14 | `TEXT_POKEMONTOWER6F_X_ACCURACY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 824 | aux:PokemonTower6F.asm | `TEXT_POKEMONTOWER6F_BEGONE` | `PokemonTower6FBeGoneText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 825 | aux:PokemonTower6F.asm | `TEXT_POKEMONTOWER6F_MAROWAK_DEPARTED` | `PokemonTower6FMarowakDepartedText` | `ligado_script` | script `gen1_pokemontower6fmarowakdepartedtext` |
| 826 | pokemon_tower_7f@9,11 | `TEXT_POKEMONTOWER7F_ROCKET1` | `PokemonTower7FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 827 | pokemon_tower_7f@12,9 | `TEXT_POKEMONTOWER7F_ROCKET2` | `PokemonTower7FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 828 | pokemon_tower_7f@9,7 | `TEXT_POKEMONTOWER7F_ROCKET3` | `PokemonTower7FRocket3Text` | `generico_treinador` | helper TalkToTrainer |
| 829 | pokemon_tower_7f@10,3 | `TEXT_POKEMONTOWER7F_MR_FUJI` | `PokemonTower7FMrFujiText` | `ligado_script` | script `gen1_pokemontower7fmrfujitext` |
| 830 | mr_fujis_house@3,5 | `TEXT_MRFUJISHOUSE_SUPER_NERD` | `MrFujisHouseSuperNerdText` | `ligado_runtime` | referência literal no runtime |
| 831 | mr_fujis_house@6,3 | `TEXT_MRFUJISHOUSE_LITTLE_GIRL` | `MrFujisHouseLittleGirlText` | `ligado_runtime` | referência literal no runtime |
| 832 | mr_fujis_house@6,4 | `TEXT_MRFUJISHOUSE_PSYDUCK` | `MrFujisHousePsyduckText` | `ligado_script` | script `gen1_mrfujishousepsyducktext` |
| 833 | mr_fujis_house@1,3 | `TEXT_MRFUJISHOUSE_NIDORINO` | `MrFujisHouseNidorinoText` | `ligado_script` | script `gen1_mrfujishousenidorinotext` |
| 834 | mr_fujis_house@3,1 | `TEXT_MRFUJISHOUSE_MR_FUJI` | `MrFujisHouseMrFujiText` | `ligado_script` | script `gen1_mrfujishousemrfujitext` |
| 835 | mr_fujis_house@3,3 | `TEXT_MRFUJISHOUSE_POKEDEX` | `MrFujisHouseMrFujiPokedexText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 836 | lavender_mart@0,5 | `TEXT_LAVENDERMART_CLERK` | `LavenderMartClerkText` | `generico_loja` | macro script_mart |
| 837 | lavender_mart@3,4 | `TEXT_LAVENDERMART_BALDING_GUY` | `LavenderMartBaldingGuyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 838 | lavender_mart@7,2 | `TEXT_LAVENDERMART_COOLTRAINER_M` | `LavenderMartCooltrainerMText` | `ligado_runtime` | referência literal no runtime |
| 839 | lavender_cubone_house@3,5 | `TEXT_LAVENDERCUBONEHOUSE_CUBONE` | `LavenderCuboneHouseCuboneText` | `ligado_script` | script `gen1_lavendercubonehousecubonetext` |
| 840 | lavender_cubone_house@2,4 | `TEXT_LAVENDERCUBONEHOUSE_BRUNETTE_GIRL` | `LavenderCuboneHouseBrunetteGirlText` | `ligado_runtime` | referência literal no runtime |
| 841 | fuchsia_mart@0,5 | `TEXT_FUCHSIAMART_CLERK` | `FuchsiaMartClerkText` | `generico_loja` | macro script_mart |
| 842 | fuchsia_mart@4,2 | `TEXT_FUCHSIAMART_MIDDLE_AGED_MAN` | `FuchsiaMartMiddleAgedManText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 843 | fuchsia_mart@6,5 | `TEXT_FUCHSIAMART_COOLTRAINER_F` | `FuchsiaMartCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 844 | fuchsia_bills_grandpas_house@2,3 | `TEXT_FUCHSIABILLSGRANDPASHOUSE_MIDDLE_AGED_WOMAN` | `FuchsiaBillsGrandpasHouseMiddleAgedWomanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 845 | fuchsia_bills_grandpas_house@7,2 | `TEXT_FUCHSIABILLSGRANDPASHOUSE_BILLS_GRANDPA` | `FuchsiaBillsGrandpasHouseBillsGrandpaText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 846 | fuchsia_bills_grandpas_house@5,5 | `TEXT_FUCHSIABILLSGRANDPASHOUSE_YOUNGSTER` | `FuchsiaBillsGrandpasHouseYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 847 | fuchsia_pokecenter@3,1 | `TEXT_FUCHSIAPOKECENTER_NURSE` | `FuchsiaPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 848 | fuchsia_pokecenter@2,3 | `TEXT_FUCHSIAPOKECENTER_ROCKER` | `FuchsiaPokecenterRockerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 849 | fuchsia_pokecenter@6,5 | `TEXT_FUCHSIAPOKECENTER_COOLTRAINER_F` | `FuchsiaPokecenterCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 850 | fuchsia_pokecenter@11,2 | `TEXT_FUCHSIAPOKECENTER_LINK_RECEPTIONIST` | `FuchsiaPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 851 | wardens_house@4,3 | `TEXT_WARDENSHOUSE_DISPLAY_LEFT` | `WardensHouseDisplayText` | `ligado_script` | script `gen1_wardenshousedisplaytext` |
| 852 | wardens_house@5,3 | `TEXT_WARDENSHOUSE_DISPLAY_RIGHT` | `WardensHouseDisplayText` | `ligado_script` | script `gen1_wardenshousedisplaytext` |
| 853 | wardens_house@2,3 | `TEXT_WARDENSHOUSE_WARDEN` | `WardensHouseWardenText` | `ligado_script` | script `gen1_wardenshousewardentext` |
| 854 | wardens_house@8,3 | `TEXT_WARDENSHOUSE_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 855 | wardens_house@8,4 | `TEXT_WARDENSHOUSE_BOULDER` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 856 | safari_zone_gate@6,2 | `TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1` | `SafariZoneGateSafariZoneWorker1Text` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 857 | safari_zone_gate@1,4 | `TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER2` | `SafariZoneGateSafariZoneWorker2Text` | `ligado_runtime` | referência literal no runtime |
| 858 | aux:SafariZoneGate.asm | `TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1_1` | `SafariZoneGateSafariZoneWorker1Text` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 859 | aux:SafariZoneGate.asm | `TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1_GOOD_HAUL_COME_AGAIN` | `SafariZoneGateSafariZoneWorker1GoodHaulComeAgainText` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 860 | aux:SafariZoneGate.asm | `TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1_LEAVING_EARLY` | `SafariZoneGateSafariZoneWorker1LeavingEarlyText` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 861 | aux:SafariZoneGate.asm | `TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1_WOULD_YOU_LIKE_TO_JOIN` | `SafariZoneGateSafariZoneWorker1WouldYouLikeToJoinText` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 862 | fuchsia_gym@4,10 | `TEXT_FUCHSIAGYM_KOGA` | `FuchsiaGymKogaText` | `ligado_script` | script `gen1_fuchsiagymkogatext` |
| 863 | fuchsia_gym@8,13 | `TEXT_FUCHSIAGYM_ROCKER1` | `FuchsiaGymRocker1Text` | `generico_treinador` | helper TalkToTrainer |
| 864 | fuchsia_gym@7,8 | `TEXT_FUCHSIAGYM_ROCKER2` | `FuchsiaGymRocker2Text` | `generico_treinador` | helper TalkToTrainer |
| 865 | fuchsia_gym@1,12 | `TEXT_FUCHSIAGYM_ROCKER3` | `FuchsiaGymRocker3Text` | `generico_treinador` | helper TalkToTrainer |
| 866 | fuchsia_gym@3,5 | `TEXT_FUCHSIAGYM_ROCKER4` | `FuchsiaGymRocker4Text` | `generico_treinador` | helper TalkToTrainer |
| 867 | fuchsia_gym@8,2 | `TEXT_FUCHSIAGYM_ROCKER5` | `FuchsiaGymRocker5Text` | `generico_treinador` | helper TalkToTrainer |
| 868 | fuchsia_gym@2,7 | `TEXT_FUCHSIAGYM_ROCKER6` | `FuchsiaGymRocker6Text` | `generico_treinador` | helper TalkToTrainer |
| 869 | fuchsia_gym@7,15 | `TEXT_FUCHSIAGYM_GYM_GUIDE` | `FuchsiaGymGymGuideText` | `ligado_script` | script `gen1_fuchsiagymgymguidetext` |
| 870 | aux:FuchsiaGym.asm | `TEXT_FUCHSIAGYM_KOGA_RECEIVED_TM06` | `FuchsiaGymKogaReceivedTM06Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 871 | aux:FuchsiaGym.asm | `TEXT_FUCHSIAGYM_KOGA_SOUL_BADGE_INFO` | `FuchsiaGymKogaSoulBadgeInfoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 872 | aux:FuchsiaGym.asm | `TEXT_FUCHSIAGYM_KOGA_TM06_NO_ROOM` | `FuchsiaGymKogaTM06NoRoomText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 873 | fuchsia_meeting_room@4,1 | `TEXT_FUCHSIAMEETINGROOM_SAFARI_ZONE_WORKER1` | `FuchsiaMeetingRoomSafariZoneWorker1` | `generico_texto_simples` | texto sem efeitos colaterais |
| 874 | fuchsia_meeting_room@0,2 | `TEXT_FUCHSIAMEETINGROOM_SAFARI_ZONE_WORKER2` | `FuchsiaMeetingRoomSafariZoneWorker2` | `generico_texto_simples` | texto sem efeitos colaterais |
| 875 | fuchsia_meeting_room@10,1 | `TEXT_FUCHSIAMEETINGROOM_SAFARI_ZONE_WORKER3` | `FuchsiaMeetingRoomSafariZoneWorker3` | `generico_texto_simples` | texto sem efeitos colaterais |
| 876 | seafoam_islands_b1f@17,6 | `TEXT_SEAFOAMISLANDSB1F_BOULDER1` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 877 | seafoam_islands_b1f@22,6 | `TEXT_SEAFOAMISLANDSB1F_BOULDER2` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 878 | seafoam_islands_b2f@18,6 | `TEXT_SEAFOAMISLANDSB2F_BOULDER1` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 879 | seafoam_islands_b2f@23,6 | `TEXT_SEAFOAMISLANDSB2F_BOULDER2` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 880 | seafoam_islands_b3f@5,14 | `TEXT_SEAFOAMISLANDSB3F_BOULDER1` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 881 | seafoam_islands_b3f@3,15 | `TEXT_SEAFOAMISLANDSB3F_BOULDER2` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 882 | seafoam_islands_b3f@8,14 | `TEXT_SEAFOAMISLANDSB3F_BOULDER3` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 883 | seafoam_islands_b3f@9,14 | `TEXT_SEAFOAMISLANDSB3F_BOULDER4` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 884 | seafoam_islands_b3f@18,6 | `TEXT_SEAFOAMISLANDSB3F_BOULDER5` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 885 | seafoam_islands_b3f@19,6 | `TEXT_SEAFOAMISLANDSB3F_BOULDER6` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 886 | seafoam_islands_b4f@9,15 | `TEXT_SEAFOAMISLANDSB4F_BOULDERS_SIGN` | `SeafoamIslandsB4FBouldersSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 887 | seafoam_islands_b4f@23,1 | `TEXT_SEAFOAMISLANDSB4F_DANGER_SIGN` | `SeafoamIslandsB4FDangerSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 888 | seafoam_islands_b4f@4,15 | `TEXT_SEAFOAMISLANDSB4F_BOULDER1` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 889 | seafoam_islands_b4f@5,15 | `TEXT_SEAFOAMISLANDSB4F_BOULDER2` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 890 | seafoam_islands_b4f@6,1 | `TEXT_SEAFOAMISLANDSB4F_ARTICUNO` | `SeafoamIslandsB4FArticunoText` | `generico_estatico` | objeto com staticSpecies |
| 891 | vermilion_old_rod_house@2,4 | `TEXT_VERMILIONOLDRODHOUSE_FISHING_GURU` | `VermilionOldRodHouseFishingGuruText` | `ligado_script` | script `gen1_vermilionoldrodhousefishinggurutext` |
| 892 | fuchsia_good_rod_house@5,3 | `TEXT_FUCHSIAGOODRODHOUSE_FISHING_GURU` | `FuchsiaGoodRodHouseFishingGuruText` | `ligado_script` | script `gen1_fuchsiagoodrodhousefishinggurutext` |
| 893 | pokemon_mansion_1f@17,17 | `TEXT_POKEMONMANSION1F_SCIENTIST` | `PokemonMansion1FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 894 | pokemon_mansion_1f@14,3 | `TEXT_POKEMONMANSION1F_ESCAPE_ROPE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 895 | pokemon_mansion_1f@18,21 | `TEXT_POKEMONMANSION1F_CARBOS` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 896 | aux:PokemonMansion1F.asm | `TEXT_POKEMONMANSION1F_SWITCH` | `PokemonMansion1FSwitchText` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 897 | cinnabar_gym@3,3 | `TEXT_CINNABARGYM_BLAINE` | `CinnabarGymBlaineText` | `ligado_script` | script `gen1_cinnabargymblainetext` |
| 898 | cinnabar_gym@17,2 | `TEXT_CINNABARGYM_SUPER_NERD1` | `CinnabarGymSuperNerd1` | `ligado_script` | script `gen1_cinnabargymsupernerd1` |
| 899 | cinnabar_gym@17,8 | `TEXT_CINNABARGYM_SUPER_NERD2` | `CinnabarGymSuperNerd2` | `ligado_script` | script `gen1_cinnabargymsupernerd2` |
| 900 | cinnabar_gym@11,4 | `TEXT_CINNABARGYM_SUPER_NERD3` | `CinnabarGymSuperNerd3` | `ligado_script` | script `gen1_cinnabargymsupernerd3` |
| 901 | cinnabar_gym@11,8 | `TEXT_CINNABARGYM_SUPER_NERD4` | `CinnabarGymSuperNerd4` | `ligado_script` | script `gen1_cinnabargymsupernerd4` |
| 902 | cinnabar_gym@11,14 | `TEXT_CINNABARGYM_SUPER_NERD5` | `CinnabarGymSuperNerd5` | `ligado_script` | script `gen1_cinnabargymsupernerd5` |
| 903 | cinnabar_gym@3,14 | `TEXT_CINNABARGYM_SUPER_NERD6` | `CinnabarGymSuperNerd6` | `ligado_script` | script `gen1_cinnabargymsupernerd6` |
| 904 | cinnabar_gym@3,8 | `TEXT_CINNABARGYM_SUPER_NERD7` | `CinnabarGymSuperNerd7` | `ligado_script` | script `gen1_cinnabargymsupernerd7` |
| 905 | cinnabar_gym@16,13 | `TEXT_CINNABARGYM_GYM_GUIDE` | `CinnabarGymGymGuideText` | `ligado_script` | script `gen1_cinnabargymgymguidetext` |
| 906 | aux:CinnabarGym.asm | `TEXT_CINNABARGYM_BLAINE_RECEIVED_TM38` | `CinnabarGymBlaineReceivedTM38Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 907 | aux:CinnabarGym.asm | `TEXT_CINNABARGYM_BLAINE_TM38_NO_ROOM` | `CinnabarGymBlaineTM38NoRoomText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 908 | aux:CinnabarGym.asm | `TEXT_CINNABARGYM_BLAINE_VOLCANO_BADGE_INFO` | `CinnabarGymBlaineVolcanoBadgeInfoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 909 | cinnabar_lab@3,2 | `TEXT_CINNABARLAB_PHOTO` | `CinnabarLabPhotoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 910 | cinnabar_lab@9,4 | `TEXT_CINNABARLAB_MEETING_ROOM_SIGN` | `CinnabarLabMeetingRoomSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 911 | cinnabar_lab@13,4 | `TEXT_CINNABARLAB_R_AND_D_SIGN` | `CinnabarLabRAndDSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 912 | cinnabar_lab@17,4 | `TEXT_CINNABARLAB_TESTING_ROOM_SIGN` | `CinnabarLabTestingRoomSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 913 | cinnabar_lab@1,3 | `TEXT_CINNABARLAB_FISHING_GURU` | `CinnabarLabFishingGuruText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 914 | cinnabar_lab_trade_room@3,2 | `TEXT_CINNABARLABTRADEROOM_SUPER_NERD` | `CinnabarLabTradeRoomSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 915 | cinnabar_lab_trade_room@1,4 | `TEXT_CINNABARLABTRADEROOM_GRAMPS` | `CinnabarLabTradeRoomGrampsText` | `generico_trade` | troca in-game |
| 916 | cinnabar_lab_trade_room@5,5 | `TEXT_CINNABARLABTRADEROOM_BEAUTY` | `CinnabarLabTradeRoomBeautyText` | `generico_trade` | troca in-game |
| 917 | cinnabar_lab_metronome_room@0,4 | `TEXT_CINNABARLABMETRONOMEROOM_PC_KEYBOARD` | `CinnabarLabMetronomeRoomPCText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 918 | cinnabar_lab_metronome_room@1,4 | `TEXT_CINNABARLABMETRONOMEROOM_PC_MONITOR` | `CinnabarLabMetronomeRoomPCText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 919 | cinnabar_lab_metronome_room@2,1 | `TEXT_CINNABARLABMETRONOMEROOM_AMBER_PIPE` | `CinnabarLabMetronomeRoomAmberPipeText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 920 | cinnabar_lab_metronome_room@7,2 | `TEXT_CINNABARLABMETRONOMEROOM_SCIENTIST1` | `CinnabarLabMetronomeRoomScientist1Text` | `ligado_script` | script `gen1_cinnabarlabmetronomeroomscientist1text` |
| 921 | cinnabar_lab_metronome_room@2,3 | `TEXT_CINNABARLABMETRONOMEROOM_SCIENTIST2` | `CinnabarLabMetronomeRoomScientist2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 922 | cinnabar_lab_fossil_room@5,2 | `TEXT_CINNABARLABFOSSILROOM_SCIENTIST1` | `CinnabarLabFossilRoomScientist1Text` | `ligado_script` | script `gen1_cinnabarlabfossilroomscientist1text` |
| 923 | cinnabar_lab_fossil_room@7,6 | `TEXT_CINNABARLABFOSSILROOM_SCIENTIST2` | `CinnabarLabFossilRoomScientist2Text` | `generico_trade` | troca in-game |
| 924 | cinnabar_pokecenter@3,1 | `TEXT_CINNABARPOKECENTER_NURSE` | `CinnabarPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 925 | cinnabar_pokecenter@9,4 | `TEXT_CINNABARPOKECENTER_COOLTRAINER_F` | `CinnabarPokecenterCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 926 | cinnabar_pokecenter@2,6 | `TEXT_CINNABARPOKECENTER_GENTLEMAN` | `CinnabarPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 927 | cinnabar_pokecenter@11,2 | `TEXT_CINNABARPOKECENTER_LINK_RECEPTIONIST` | `CinnabarPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 928 | cinnabar_mart@0,5 | `TEXT_CINNABARMART_CLERK` | `CinnabarMartClerkText` | `generico_loja` | macro script_mart |
| 929 | cinnabar_mart@6,2 | `TEXT_CINNABARMART_SILPH_WORKER_F` | `CinnabarMartSilphWorkerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 930 | cinnabar_mart@3,4 | `TEXT_CINNABARMART_SCIENTIST` | `CinnabarMartScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 931 | indigo_plateau_lobby@7,5 | `TEXT_INDIGOPLATEAULOBBY_NURSE` | `IndigoPlateauLobbyNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 932 | indigo_plateau_lobby@4,9 | `TEXT_INDIGOPLATEAULOBBY_GYM_GUIDE` | `IndigoPlateauLobbyGymGuideText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 933 | indigo_plateau_lobby@5,1 | `TEXT_INDIGOPLATEAULOBBY_COOLTRAINER_F` | `IndigoPlateauLobbyCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 934 | indigo_plateau_lobby@0,5 | `TEXT_INDIGOPLATEAULOBBY_CLERK` | `IndigoPlateauLobbyClerkText` | `generico_loja` | macro script_mart |
| 935 | indigo_plateau_lobby@13,6 | `TEXT_INDIGOPLATEAULOBBY_LINK_RECEPTIONIST` | `IndigoPlateauLobbyLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 936 | copycats_house_1f@2,2 | `TEXT_COPYCATSHOUSE1F_MIDDLE_AGED_WOMAN` | `CopycatsHouse1FMiddleAgedWomanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 937 | copycats_house_1f@5,4 | `TEXT_COPYCATSHOUSE1F_MIDDLE_AGED_MAN` | `CopycatsHouse1FMiddleAgedManText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 938 | copycats_house_1f@1,4 | `TEXT_COPYCATSHOUSE1F_CHANSEY` | `CopycatsHouse1FChanseyText` | `ligado_script` | script `gen1_copycatshouse1fchanseytext` |
| 939 | copycats_house_2f@3,5 | `TEXT_COPYCATSHOUSE2F_SNES` | `CopycatsHouse2FSNESText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 940 | copycats_house_2f@0,1 | `TEXT_COPYCATSHOUSE2F_PC` | `CopycatsHouse2FPCText` | `ligado_script` | script `gen1_copycatshouse2fpctext` |
| 941 | copycats_house_2f@4,3 | `TEXT_COPYCATSHOUSE2F_COPYCAT` | `CopycatsHouse2FCopycatText` | `ligado_script` | script `gen1_copycatshouse2fcopycattext` |
| 942 | copycats_house_2f@4,6 | `TEXT_COPYCATSHOUSE2F_DODUO` | `CopycatsHouse2FDoduoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 943 | copycats_house_2f@5,1 | `TEXT_COPYCATSHOUSE2F_MONSTER` | `CopycatsHouse2FRareDollText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 944 | copycats_house_2f@2,0 | `TEXT_COPYCATSHOUSE2F_BIRD` | `CopycatsHouse2FRareDollText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 945 | copycats_house_2f@1,6 | `TEXT_COPYCATSHOUSE2F_FAIRY` | `CopycatsHouse2FRareDollText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 946 | fighting_dojo@5,3 | `TEXT_FIGHTINGDOJO_KARATE_MASTER` | `FightingDojoKarateMasterText` | `ligado_script` | script `gen1_fightingdojokaratemastertext` |
| 947 | fighting_dojo@3,4 | `TEXT_FIGHTINGDOJO_BLACKBELT1` | `FightingDojoBlackbelt1Text` | `generico_treinador` | helper TalkToTrainer |
| 948 | fighting_dojo@3,6 | `TEXT_FIGHTINGDOJO_BLACKBELT2` | `FightingDojoBlackbelt2Text` | `generico_treinador` | helper TalkToTrainer |
| 949 | fighting_dojo@5,5 | `TEXT_FIGHTINGDOJO_BLACKBELT3` | `FightingDojoBlackbelt3Text` | `generico_treinador` | helper TalkToTrainer |
| 950 | fighting_dojo@5,7 | `TEXT_FIGHTINGDOJO_BLACKBELT4` | `FightingDojoBlackbelt4Text` | `generico_treinador` | helper TalkToTrainer |
| 951 | fighting_dojo@4,1 | `TEXT_FIGHTINGDOJO_HITMONLEE_POKE_BALL` | `FightingDojoHitmonleePokeBallText` | `ligado_script` | script `gen1_fightingdojo_hitmonlee_pokeballtext` |
| 952 | fighting_dojo@5,1 | `TEXT_FIGHTINGDOJO_HITMONCHAN_POKE_BALL` | `FightingDojoHitmonchanPokeBallText` | `ligado_script` | script `gen1_fightingdojo_hitmonchan_pokeballtext` |
| 953 | aux:FightingDojo.asm | `TEXT_FIGHTINGDOJO_KARATE_MASTER_I_WILL_GIVE_YOU_A_POKEMON` | `FightingDojoKarateMasterText.IWillGiveYouAPokemonText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 954 | saffron_gym@9,8 | `TEXT_SAFFRONGYM_SABRINA` | `SaffronGymSabrinaText` | `ligado_script` | script `gen1_saffrongymsabrinatext` |
| 955 | saffron_gym@10,1 | `TEXT_SAFFRONGYM_CHANNELER1` | `SaffronGymChanneler1Text` | `generico_treinador` | helper TalkToTrainer |
| 956 | saffron_gym@17,1 | `TEXT_SAFFRONGYM_YOUNGSTER1` | `SaffronGymYoungster1Text` | `generico_treinador` | helper TalkToTrainer |
| 957 | saffron_gym@3,7 | `TEXT_SAFFRONGYM_CHANNELER2` | `SaffronGymChanneler2Text` | `generico_treinador` | helper TalkToTrainer |
| 958 | saffron_gym@17,7 | `TEXT_SAFFRONGYM_YOUNGSTER2` | `SaffronGymYoungster2Text` | `generico_treinador` | helper TalkToTrainer |
| 959 | saffron_gym@3,13 | `TEXT_SAFFRONGYM_CHANNELER3` | `SaffronGymChanneler3Text` | `generico_treinador` | helper TalkToTrainer |
| 960 | saffron_gym@17,13 | `TEXT_SAFFRONGYM_YOUNGSTER3` | `SaffronGymYoungster3Text` | `generico_treinador` | helper TalkToTrainer |
| 961 | saffron_gym@3,1 | `TEXT_SAFFRONGYM_YOUNGSTER4` | `SaffronGymYoungster4Text` | `generico_treinador` | helper TalkToTrainer |
| 962 | saffron_gym@10,15 | `TEXT_SAFFRONGYM_GYM_GUIDE` | `SaffronGymGymGuideText` | `ligado_script` | script `gen1_saffrongymgymguidetext` |
| 963 | aux:SaffronGym.asm | `TEXT_SAFFRONGYM_SABRINA_MARSH_BADGE_INFO` | `SaffronGymSabrinaMarshBadgeInfoText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 964 | aux:SaffronGym.asm | `TEXT_SAFFRONGYM_SABRINA_RECEIVED_TM46` | `SaffronGymSabrinaReceivedTM46Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 965 | aux:SaffronGym.asm | `TEXT_SAFFRONGYM_SABRINA_TM46_NO_ROOM` | `SaffronGymSabrinaTM46NoRoomText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 966 | saffron_pidgey_house@2,3 | `TEXT_SAFFRONPIDGEYHOUSE_BRUNETTE_GIRL` | `SaffronPidgeyHouseBrunetteGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 967 | saffron_pidgey_house@0,4 | `TEXT_SAFFRONPIDGEYHOUSE_PIDGEY` | `SaffronPidgeyHousePidgeyText` | `ligado_script` | script `gen1_saffronpidgeyhousepidgeytext` |
| 968 | saffron_pidgey_house@4,1 | `TEXT_SAFFRONPIDGEYHOUSE_YOUNGSTER` | `SaffronPidgeyHouseYoungsterText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 969 | saffron_pidgey_house@3,3 | `TEXT_SAFFRONPIDGEYHOUSE_PAPER` | `SaffronPidgeyHousePaperText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 970 | saffron_mart@0,5 | `TEXT_SAFFRONMART_CLERK` | `SaffronMartClerkText` | `generico_loja` | macro script_mart |
| 971 | saffron_mart@4,2 | `TEXT_SAFFRONMART_SUPER_NERD` | `SaffronMartSuperNerdText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 972 | saffron_mart@6,5 | `TEXT_SAFFRONMART_COOLTRAINER_F` | `SaffronMartCooltrainerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 973 | silph_co_1f@4,2 | `TEXT_SILPHCO1F_LINK_RECEPTIONIST` | `SilphCo1FLinkReceptionistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 974 | saffron_pokecenter@3,1 | `TEXT_SAFFRONPOKECENTER_NURSE` | `SaffronPokecenterNurseText` | `generico_enfermeira` | macro script_pokecenter_nurse |
| 975 | saffron_pokecenter@5,5 | `TEXT_SAFFRONPOKECENTER_BEAUTY` | `SaffronPokecenterBeautyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 976 | saffron_pokecenter@8,3 | `TEXT_SAFFRONPOKECENTER_GENTLEMAN` | `SaffronPokecenterGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 977 | saffron_pokecenter@11,2 | `TEXT_SAFFRONPOKECENTER_LINK_RECEPTIONIST` | `SaffronPokecenterLinkReceptionistText` | `nao_aplicavel_cabo` | macro script_cable_club_receptionist |
| 978 | mr_psychics_house@5,3 | `TEXT_MRPSYCHICSHOUSE_MR_PSYCHIC` | `MrPsychicsHouseMrPsychicText` | `ligado_script` | script `gen1_mrpsychicshousemrpsychictext` |
| 979 | route_15_gate_1f@4,1 | `TEXT_ROUTE15GATE1F_GUARD` | `Route15Gate1FGuardText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 980 | route_15_gate_2f@6,2 | `TEXT_ROUTE15GATE2F_BINOCULARS` | `Route15Gate2FBinocularsText` | `ligado_script` | script `gen1_route15gate2fbinocularstext` |
| 981 | route_15_gate_2f@4,2 | `TEXT_ROUTE15GATE2F_OAKS_AIDE` | `Route15Gate2FOaksAideText` | `ligado_runtime` | referência literal no runtime |
| 982 | route_16_gate_1f@4,5 | `TEXT_ROUTE16GATE1F_GUARD` | `Route16Gate1FGuardText` | `ligado_runtime` | referência literal no runtime |
| 983 | route_16_gate_1f@4,3 | `TEXT_ROUTE16GATE1F_GAMBLER` | `Route16Gate1FGamblerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 984 | aux:Route16Gate1F.asm | `TEXT_ROUTE16GATE1F_GUARD_WAIT_UP` | `Route16Gate1FGuardWaitUpText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 985 | route_16_gate_2f@1,2 | `TEXT_ROUTE16GATE2F_LEFT_BINOCULARS` | `Route16Gate2FLeftBinocularsText` | `ligado_script` | script `gen1_route16gate2fleftbinocularstext` |
| 986 | route_16_gate_2f@6,2 | `TEXT_ROUTE16GATE2F_RIGHT_BINOCULARS` | `Route16Gate2FRightBinocularsText` | `ligado_script` | script `gen1_route16gate2frightbinocularstext` |
| 987 | route_16_gate_2f@4,2 | `TEXT_ROUTE16GATE2F_LITTLE_BOY` | `Route16Gate2FLittleBoyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 988 | route_16_gate_2f@2,5 | `TEXT_ROUTE16GATE2F_LITTLE_GIRL` | `Route16Gate2FLittleGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 989 | route_16_fly_house@2,3 | `TEXT_ROUTE16FLYHOUSE_BRUNETTE_GIRL` | `Route16FlyHouseBrunetteGirlText` | `ligado_script` | script `gen1_route16flyhousebrunettegirltext` |
| 990 | route_16_fly_house@6,4 | `TEXT_ROUTE16FLYHOUSE_FEAROW` | `Route16FlyHouseFearowText` | `ligado_script` | script `gen1_route16flyhousefearowtext` |
| 991 | route_12_super_rod_house@2,4 | `TEXT_ROUTE12SUPERRODHOUSE_FISHING_GURU` | `Route12SuperRodHouseFishingGuruText` | `ligado_script` | script `gen1_route12superrodhousefishinggurutext` |
| 992 | route_18_gate_1f@4,1 | `TEXT_ROUTE18GATE1F_GUARD` | `Route18Gate1FGuardText` | `ligado_runtime` | referência literal no runtime |
| 993 | aux:Route18Gate1F.asm | `TEXT_ROUTE18GATE1F_GUARD_EXCUSE_ME` | `Route18Gate1FGuardExcuseMeText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 994 | route_18_gate_2f@1,2 | `TEXT_ROUTE18GATE2F_LEFT_BINOCULARS` | `Route18Gate2FLeftBinocularsText` | `ligado_script` | script `gen1_route18gate2fleftbinocularstext` |
| 995 | route_18_gate_2f@6,2 | `TEXT_ROUTE18GATE2F_RIGHT_BINOCULARS` | `Route18Gate2FRightBinocularsText` | `ligado_script` | script `gen1_route18gate2frightbinocularstext` |
| 996 | route_18_gate_2f@4,2 | `TEXT_ROUTE18GATE2F_YOUNGSTER` | `Route18Gate2FYoungsterText` | `generico_trade` | troca in-game |
| 997 | seafoam_islands_1f@18,10 | `TEXT_SEAFOAMISLANDS1F_BOULDER1` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 998 | seafoam_islands_1f@26,7 | `TEXT_SEAFOAMISLANDS1F_BOULDER2` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 999 | route_22_gate@6,2 | `TEXT_ROUTE22GATE_GUARD` | `Route22GateGuardText` | `ligado_runtime` | referência literal no runtime |
| 1000 | victory_road_2f@12,9 | `TEXT_VICTORYROAD2F_HIKER` | `VictoryRoad2FHikerText` | `generico_treinador` | helper TalkToTrainer |
| 1001 | victory_road_2f@21,13 | `TEXT_VICTORYROAD2F_SUPER_NERD1` | `VictoryRoad2FSuperNerd1Text` | `generico_treinador` | helper TalkToTrainer |
| 1002 | victory_road_2f@19,8 | `TEXT_VICTORYROAD2F_COOLTRAINER_M` | `VictoryRoad2FCooltrainerMText` | `generico_treinador` | helper TalkToTrainer |
| 1003 | victory_road_2f@4,2 | `TEXT_VICTORYROAD2F_SUPER_NERD2` | `VictoryRoad2FSuperNerd2Text` | `generico_treinador` | helper TalkToTrainer |
| 1004 | victory_road_2f@26,3 | `TEXT_VICTORYROAD2F_SUPER_NERD3` | `VictoryRoad2FSuperNerd3Text` | `generico_treinador` | helper TalkToTrainer |
| 1005 | victory_road_2f@11,5 | `TEXT_VICTORYROAD2F_MOLTRES` | `VictoryRoad2FMoltresText` | `generico_estatico` | objeto com staticSpecies |
| 1006 | victory_road_2f@27,5 | `TEXT_VICTORYROAD2F_TM_SUBMISSION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1007 | victory_road_2f@18,9 | `TEXT_VICTORYROAD2F_FULL_HEAL` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1008 | victory_road_2f@9,11 | `TEXT_VICTORYROAD2F_TM_MEGA_KICK` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1009 | victory_road_2f@11,0 | `TEXT_VICTORYROAD2F_GUARD_SPEC` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1010 | victory_road_2f@4,14 | `TEXT_VICTORYROAD2F_BOULDER1` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1011 | victory_road_2f@5,5 | `TEXT_VICTORYROAD2F_BOULDER2` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1012 | victory_road_2f@23,16 | `TEXT_VICTORYROAD2F_BOULDER3` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1013 | route_12_gate_2f@1,2 | `TEXT_ROUTE12GATE2F_LEFT_BINOCULARS` | `Route12Gate2FLeftBinocularsText` | `ligado_script` | script `gen1_route12gate2fleftbinocularstext` |
| 1014 | route_12_gate_2f@6,2 | `TEXT_ROUTE12GATE2F_RIGHT_BINOCULARS` | `Route12Gate2FRightBinocularsText` | `ligado_script` | script `gen1_route12gate2frightbinocularstext` |
| 1015 | route_12_gate_2f@3,4 | `TEXT_ROUTE12GATE2F_BRUNETTE_GIRL` | `Route12Gate2FBrunetteGirlText` | `ligado_script` | script `gen1_route12gate2fbrunettegirltext` |
| 1016 | vermilion_trade_house@3,5 | `TEXT_VERMILIONTRADEHOUSE_LITTLE_GIRL` | `VermilionTradeHouseLittleGirlText` | `generico_trade` | troca in-game |
| 1017 | victory_road_3f@28,5 | `TEXT_VICTORYROAD3F_COOLTRAINER_M1` | `VictoryRoad3FCooltrainerM1Text` | `generico_treinador` | helper TalkToTrainer |
| 1018 | victory_road_3f@7,13 | `TEXT_VICTORYROAD3F_COOLTRAINER_F1` | `VictoryRoad3FCooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 1019 | victory_road_3f@6,14 | `TEXT_VICTORYROAD3F_COOLTRAINER_M2` | `VictoryRoad3FCooltrainerM2Text` | `generico_treinador` | helper TalkToTrainer |
| 1020 | victory_road_3f@13,3 | `TEXT_VICTORYROAD3F_COOLTRAINER_F2` | `VictoryRoad3FCooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 1021 | victory_road_3f@26,5 | `TEXT_VICTORYROAD3F_MAX_REVIVE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1022 | victory_road_3f@7,7 | `TEXT_VICTORYROAD3F_TM_EXPLOSION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1023 | victory_road_3f@22,3 | `TEXT_VICTORYROAD3F_BOULDER1` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1024 | victory_road_3f@13,12 | `TEXT_VICTORYROAD3F_BOULDER2` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1025 | victory_road_3f@24,10 | `TEXT_VICTORYROAD3F_BOULDER3` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1026 | victory_road_3f@22,15 | `TEXT_VICTORYROAD3F_BOULDER4` | `BoulderText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1027 | rocket_hideout_b1f@26,8 | `TEXT_ROCKETHIDEOUTB1F_ROCKET1` | `RocketHideoutB1FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1028 | rocket_hideout_b1f@12,6 | `TEXT_ROCKETHIDEOUTB1F_ROCKET2` | `RocketHideoutB1FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1029 | rocket_hideout_b1f@18,17 | `TEXT_ROCKETHIDEOUTB1F_ROCKET3` | `RocketHideoutB1FRocket3Text` | `generico_treinador` | helper TalkToTrainer |
| 1030 | rocket_hideout_b1f@15,25 | `TEXT_ROCKETHIDEOUTB1F_ROCKET4` | `RocketHideoutB1FRocket4Text` | `generico_treinador` | helper TalkToTrainer |
| 1031 | rocket_hideout_b1f@28,18 | `TEXT_ROCKETHIDEOUTB1F_ROCKET5` | `RocketHideoutB1FRocket5Text` | `generico_treinador` | helper TalkToTrainer |
| 1032 | rocket_hideout_b1f@11,14 | `TEXT_ROCKETHIDEOUTB1F_ESCAPE_ROPE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1033 | rocket_hideout_b1f@9,17 | `TEXT_ROCKETHIDEOUTB1F_HYPER_POTION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1034 | rocket_hideout_b2f@20,12 | `TEXT_ROCKETHIDEOUTB2F_ROCKET` | `RocketHideoutB2FRocketText` | `generico_treinador` | helper TalkToTrainer |
| 1035 | rocket_hideout_b2f@1,11 | `TEXT_ROCKETHIDEOUTB2F_MOON_STONE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1036 | rocket_hideout_b2f@16,8 | `TEXT_ROCKETHIDEOUTB2F_NUGGET` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1037 | rocket_hideout_b2f@6,12 | `TEXT_ROCKETHIDEOUTB2F_TM_HORN_DRILL` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1038 | rocket_hideout_b2f@3,21 | `TEXT_ROCKETHIDEOUTB2F_SUPER_POTION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1039 | rocket_hideout_b3f@10,22 | `TEXT_ROCKETHIDEOUTB3F_ROCKET1` | `RocketHideoutB3FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1040 | rocket_hideout_b3f@26,12 | `TEXT_ROCKETHIDEOUTB3F_ROCKET2` | `RocketHideoutB3FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1041 | rocket_hideout_b3f@26,17 | `TEXT_ROCKETHIDEOUTB3F_TM_DOUBLE_EDGE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1042 | rocket_hideout_b3f@20,14 | `TEXT_ROCKETHIDEOUTB3F_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1043 | rocket_hideout_b4f@25,3 | `TEXT_ROCKETHIDEOUTB4F_GIOVANNI` | `RocketHideoutB4FGiovanniText` | `ligado_script` | script `gen1_rockethideoutb4fgiovannitext` |
| 1044 | rocket_hideout_b4f@23,12 | `TEXT_ROCKETHIDEOUTB4F_ROCKET1` | `RocketHideoutB4FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1045 | rocket_hideout_b4f@26,12 | `TEXT_ROCKETHIDEOUTB4F_ROCKET2` | `RocketHideoutB4FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1046 | rocket_hideout_b4f@11,2 | `TEXT_ROCKETHIDEOUTB4F_ROCKET3` | `RocketHideoutB4FRocket3Text` | `ligado_script` | script `gen1_rockethideoutb4frocket3text` |
| 1047 | rocket_hideout_b4f@10,12 | `TEXT_ROCKETHIDEOUTB4F_HP_UP` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1048 | rocket_hideout_b4f@9,4 | `TEXT_ROCKETHIDEOUTB4F_TM_RAZOR_WIND` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1049 | rocket_hideout_b4f@12,20 | `TEXT_ROCKETHIDEOUTB4F_IRON` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1050 | rocket_hideout_b4f@25,2 | `TEXT_ROCKETHIDEOUTB4F_SILPH_SCOPE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1051 | rocket_hideout_b4f@10,2 | `TEXT_ROCKETHIDEOUTB4F_LIFT_KEY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1052 | aux:RocketHideoutB4F.asm | `TEXT_ROCKETHIDEOUTB4F_GIOVANNI_HOPE_WE_MEET_AGAIN` | `RocketHideoutB4FGiovanniHopeWeMeetAgainText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1053 | rocket_hideout_elevator@1,1 | `TEXT_ROCKETHIDEOUTELEVATOR` | `RocketHideoutElevatorText` | `ligado_script` | script `gen1_rockethideoutelevator` |
| 1054 | silph_co_2f@10,1 | `TEXT_SILPHCO2F_SILPH_WORKER_F` | `SilphCo2FSilphWorkerFText` | `ligado_script` | script `gen1_silphco2fsilphworkerftext` |
| 1055 | silph_co_2f@5,12 | `TEXT_SILPHCO2F_SCIENTIST1` | `SilphCo2FScientist1Text` | `generico_treinador` | helper TalkToTrainer |
| 1056 | silph_co_2f@24,13 | `TEXT_SILPHCO2F_SCIENTIST2` | `SilphCo2FScientist2Text` | `generico_treinador` | helper TalkToTrainer |
| 1057 | silph_co_2f@16,11 | `TEXT_SILPHCO2F_ROCKET1` | `SilphCo2FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1058 | silph_co_2f@24,7 | `TEXT_SILPHCO2F_ROCKET2` | `SilphCo2FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1059 | silph_co_3f@24,8 | `TEXT_SILPHCO3F_SILPH_WORKER_M` | `SilphCo3FSilphWorkerMText` | `ligado_script` | script `gen1_silphco3fsilphworkermtext` |
| 1060 | silph_co_3f@20,7 | `TEXT_SILPHCO3F_ROCKET` | `SilphCo3FRocketText` | `generico_treinador` | helper TalkToTrainer |
| 1061 | silph_co_3f@7,9 | `TEXT_SILPHCO3F_SCIENTIST` | `SilphCo3FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1062 | silph_co_3f@8,5 | `TEXT_SILPHCO3F_HYPER_POTION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1063 | silph_co_4f@6,2 | `TEXT_SILPHCO4F_SILPH_WORKER_M` | `SilphCo4FSilphWorkerMText` | `ligado_script` | script `gen1_silphco4fsilphworkermtext` |
| 1064 | silph_co_4f@9,14 | `TEXT_SILPHCO4F_ROCKET1` | `SilphCo4FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1065 | silph_co_4f@14,6 | `TEXT_SILPHCO4F_SCIENTIST` | `SilphCo4FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1066 | silph_co_4f@26,10 | `TEXT_SILPHCO4F_ROCKET2` | `SilphCo4FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1067 | silph_co_4f@3,9 | `TEXT_SILPHCO4F_FULL_HEAL` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1068 | silph_co_4f@4,7 | `TEXT_SILPHCO4F_MAX_REVIVE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1069 | silph_co_4f@5,8 | `TEXT_SILPHCO4F_ESCAPE_ROPE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1070 | silph_co_5f@13,9 | `TEXT_SILPHCO5F_SILPH_WORKER_M` | `SilphCo5FSilphWorkerMText` | `ligado_script` | script `gen1_silphco5fsilphworkermtext` |
| 1071 | silph_co_5f@8,16 | `TEXT_SILPHCO5F_ROCKET1` | `SilphCo5FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1072 | silph_co_5f@8,3 | `TEXT_SILPHCO5F_SCIENTIST` | `SilphCo5FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1073 | silph_co_5f@18,10 | `TEXT_SILPHCO5F_ROCKER` | `SilphCo5FRockerText` | `generico_treinador` | helper TalkToTrainer |
| 1074 | silph_co_5f@28,4 | `TEXT_SILPHCO5F_ROCKET2` | `SilphCo5FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1075 | silph_co_5f@2,13 | `TEXT_SILPHCO5F_TM_TAKE_DOWN` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1076 | silph_co_5f@4,6 | `TEXT_SILPHCO5F_PROTEIN` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1077 | silph_co_5f@21,16 | `TEXT_SILPHCO5F_CARD_KEY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1078 | silph_co_5f@22,12 | `TEXT_SILPHCO5F_POKEMON_REPORT1` | `SilphCo5FPokemonReport1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1079 | silph_co_5f@25,10 | `TEXT_SILPHCO5F_POKEMON_REPORT2` | `SilphCo5FPokemonReport2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1080 | silph_co_5f@24,6 | `TEXT_SILPHCO5F_POKEMON_REPORT3` | `SilphCo5FPokemonReport3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1081 | silph_co_6f@10,6 | `TEXT_SILPHCO6F_SILPH_WORKER_M1` | `SilphCo6FSilphWorkerM1Text` | `ligado_script` | script `gen1_silphco6fsilphworkerm1text` |
| 1082 | silph_co_6f@20,6 | `TEXT_SILPHCO6F_SILPH_WORKER_M2` | `SilphCo6FSilphWorkerM2Text` | `ligado_script` | script `gen1_silphco6fsilphworkerm2text` |
| 1083 | silph_co_6f@21,6 | `TEXT_SILPHCO6F_SILPH_WORKER_F1` | `SilphCo6FSilphWorkerF1Text` | `ligado_script` | script `gen1_silphco6fsilphworkerf1text` |
| 1084 | silph_co_6f@11,10 | `TEXT_SILPHCO6F_SILPH_WORKER_F2` | `SilphCo6FSilphWorkerF2Text` | `ligado_script` | script `gen1_silphco6fsilphworkerf2text` |
| 1085 | silph_co_6f@18,13 | `TEXT_SILPHCO6F_SILPH_WORKER_M3` | `SilphCo6FSilphWorkerM3Text` | `ligado_script` | script `gen1_silphco6fsilphworkerm3text` |
| 1086 | silph_co_6f@17,3 | `TEXT_SILPHCO6F_ROCKET1` | `SilphCo6FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1087 | silph_co_6f@7,8 | `TEXT_SILPHCO6F_SCIENTIST` | `SilphCo6FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1088 | silph_co_6f@14,15 | `TEXT_SILPHCO6F_ROCKET2` | `SilphCo6FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1089 | silph_co_6f@3,12 | `TEXT_SILPHCO6F_HP_UP` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1090 | silph_co_6f@2,15 | `TEXT_SILPHCO6F_X_ACCURACY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1091 | silph_co_7f@1,5 | `TEXT_SILPHCO7F_SILPH_WORKER_M1` | `SilphCo7FSilphWorkerM1Text` | `ligado_script` | script `gen1_silphco7fsilphworker_m1text` |
| 1092 | silph_co_7f@13,13 | `TEXT_SILPHCO7F_SILPH_WORKER_M2` | `SilphCo7FSilphWorkerM2Text` | `ligado_script` | script `gen1_silphco7fsilphworkerm2text` |
| 1093 | silph_co_7f@7,10 | `TEXT_SILPHCO7F_SILPH_WORKER_M3` | `SilphCo7FSilphWorkerM3Text` | `ligado_script` | script `gen1_silphco7fsilphworkerm3text` |
| 1094 | silph_co_7f@10,8 | `TEXT_SILPHCO7F_SILPH_WORKER_M4` | `SilphCo7FSilphWorkerM4Text` | `ligado_script` | script `gen1_silphco7fsilphworkerm4text` |
| 1095 | silph_co_7f@13,1 | `TEXT_SILPHCO7F_ROCKET1` | `SilphCo7FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1096 | silph_co_7f@2,13 | `TEXT_SILPHCO7F_SCIENTIST` | `SilphCo7FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1097 | silph_co_7f@20,2 | `TEXT_SILPHCO7F_ROCKET2` | `SilphCo7FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1098 | silph_co_7f@19,14 | `TEXT_SILPHCO7F_ROCKET3` | `SilphCo7FRocket3Text` | `generico_treinador` | helper TalkToTrainer |
| 1099 | silph_co_7f@3,7 | `TEXT_SILPHCO7F_RIVAL` | `SilphCo7FRivalText` | `ligado_script` | script `gen1_silphco7frival` |
| 1100 | silph_co_7f@1,9 | `TEXT_SILPHCO7F_CALCIUM` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1101 | silph_co_7f@24,11 | `TEXT_SILPHCO7F_TM_SWORDS_DANCE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1102 | aux:SilphCo7F.asm | `TEXT_SILPHCO7F_RIVAL_DEFEATED` | `SilphCo7FRivalDefeatedText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1103 | aux:SilphCo7F.asm | `TEXT_SILPHCO7F_RIVAL_GOOD_LUCK_TO_YOU` | `SilphCo7FRivalGoodLuckToYouText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1104 | aux:SilphCo7F.asm | `TEXT_SILPHCO7F_RIVAL_WAITED_HERE` | `SilphCo7FRivalWaitedHereText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1105 | aux:SilphCo7F.asm | `TEXT_SILPHCO7F_UNREFERENCED_ITEM` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1106 | silph_co_8f@4,2 | `TEXT_SILPHCO8F_SILPH_WORKER_M` | `SilphCo8FSilphWorkerMText` | `ligado_script` | script `gen1_silphco8fsilphworkermtext` |
| 1107 | silph_co_8f@19,2 | `TEXT_SILPHCO8F_ROCKET1` | `SilphCo8FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1108 | silph_co_8f@10,2 | `TEXT_SILPHCO8F_SCIENTIST` | `SilphCo8FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1109 | silph_co_8f@12,15 | `TEXT_SILPHCO8F_ROCKET2` | `SilphCo8FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1110 | pokemon_mansion_2f@3,17 | `TEXT_POKEMONMANSION2F_SUPER_NERD` | `PokemonMansion2FSuperNerdText` | `generico_treinador` | helper TalkToTrainer |
| 1111 | pokemon_mansion_2f@28,7 | `TEXT_POKEMONMANSION2F_CALCIUM` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1112 | pokemon_mansion_2f@18,2 | `TEXT_POKEMONMANSION2F_DIARY1` | `PokemonMansion2FDiary1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1113 | pokemon_mansion_2f@3,22 | `TEXT_POKEMONMANSION2F_DIARY2` | `PokemonMansion2FDiary2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1114 | aux:PokemonMansion2F.asm | `TEXT_POKEMONMANSION2F_SWITCH` | `PokemonMansion2FSwitchText` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 1115 | pokemon_mansion_3f@5,11 | `TEXT_POKEMONMANSION3F_SUPER_NERD` | `PokemonMansion3FSuperNerdText` | `generico_treinador` | helper TalkToTrainer |
| 1116 | pokemon_mansion_3f@20,11 | `TEXT_POKEMONMANSION3F_SCIENTIST` | `PokemonMansion3FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1117 | pokemon_mansion_3f@1,16 | `TEXT_POKEMONMANSION3F_MAX_POTION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1118 | pokemon_mansion_3f@25,5 | `TEXT_POKEMONMANSION3F_IRON` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1119 | pokemon_mansion_3f@6,12 | `TEXT_POKEMONMANSION3F_DIARY` | `PokemonMansion3FDiaryText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1120 | aux:PokemonMansion3F.asm | `TEXT_POKEMONMANSION3F_SWITCH` | `PokemonMansion2FSwitchText` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 1121 | pokemon_mansion_b1f@16,23 | `TEXT_POKEMONMANSIONB1F_BURGLAR` | `PokemonMansionB1FBurglarText` | `generico_treinador` | helper TalkToTrainer |
| 1122 | pokemon_mansion_b1f@27,11 | `TEXT_POKEMONMANSIONB1F_SCIENTIST` | `PokemonMansionB1FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1123 | pokemon_mansion_b1f@10,2 | `TEXT_POKEMONMANSIONB1F_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1124 | pokemon_mansion_b1f@1,22 | `TEXT_POKEMONMANSIONB1F_FULL_RESTORE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1125 | pokemon_mansion_b1f@19,25 | `TEXT_POKEMONMANSIONB1F_TM_BLIZZARD` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1126 | pokemon_mansion_b1f@5,4 | `TEXT_POKEMONMANSIONB1F_TM_SOLARBEAM` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1127 | pokemon_mansion_b1f@16,20 | `TEXT_POKEMONMANSIONB1F_DIARY` | `PokemonMansionB1FDiaryText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1128 | pokemon_mansion_b1f@5,13 | `TEXT_POKEMONMANSIONB1F_SECRET_KEY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1129 | aux:PokemonMansionB1F.asm | `TEXT_POKEMONMANSIONB1F_SWITCH` | `PokemonMansion2FSwitchText` | `ligado_runtime` | handler por mapa/sprite no runtime |
| 1130 | safari_zone_east@26,10 | `TEXT_SAFARIZONEEAST_REST_HOUSE_SIGN` | `SafariZoneEastRestHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1131 | safari_zone_east@6,4 | `TEXT_SAFARIZONEEAST_TRAINER_TIPS` | `SafariZoneEastTrainerTipsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1132 | safari_zone_east@5,23 | `TEXT_SAFARIZONEEAST_SIGN` | `SafariZoneEastSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1133 | safari_zone_east@21,10 | `TEXT_SAFARIZONEEAST_FULL_RESTORE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1134 | safari_zone_east@3,7 | `TEXT_SAFARIZONEEAST_MAX_RESTORE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1135 | safari_zone_east@20,13 | `TEXT_SAFARIZONEEAST_CARBOS` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1136 | safari_zone_east@15,12 | `TEXT_SAFARIZONEEAST_TM_EGG_BOMB` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1137 | safari_zone_north@36,4 | `TEXT_SAFARIZONENORTH_REST_HOUSE_SIGN` | `SafariZoneNorthRestHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1138 | safari_zone_north@4,25 | `TEXT_SAFARIZONENORTH_TRAINER_TIPS_1` | `SafariZoneNorthTrainerTips1Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1139 | safari_zone_north@13,31 | `TEXT_SAFARIZONENORTH_SIGN` | `SafariZoneNorthSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1140 | safari_zone_north@19,33 | `TEXT_SAFARIZONENORTH_TRAINER_TIPS_2` | `SafariZoneNorthTrainerTips2Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1141 | safari_zone_north@26,28 | `TEXT_SAFARIZONENORTH_TRAINER_TIPS_3` | `SafariZoneNorthTrainerTips3Text` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1142 | safari_zone_north@25,1 | `TEXT_SAFARIZONENORTH_PROTEIN` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1143 | safari_zone_north@19,7 | `TEXT_SAFARIZONENORTH_TM_SKULL_BASH` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1144 | safari_zone_west@12,12 | `TEXT_SAFARIZONEWEST_REST_HOUSE_SIGN` | `SafariZoneWestRestHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1145 | safari_zone_west@17,3 | `TEXT_SAFARIZONEWEST_FIND_WARDENS_TEETH_SIGN` | `SafariZoneWestFindWardensTeethSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1146 | safari_zone_west@26,4 | `TEXT_SAFARIZONEWEST_TRAINER_TIPS` | `SafariZoneWestTrainerTipsText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1147 | safari_zone_west@24,22 | `TEXT_SAFARIZONEWEST_SIGN` | `SafariZoneWestSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1148 | safari_zone_west@8,20 | `TEXT_SAFARIZONEWEST_MAX_POTION` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1149 | safari_zone_west@9,7 | `TEXT_SAFARIZONEWEST_TM_DOUBLE_TEAM` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1150 | safari_zone_west@18,18 | `TEXT_SAFARIZONEWEST_MAX_REVIVE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1151 | safari_zone_west@19,7 | `TEXT_SAFARIZONEWEST_GOLD_TEETH` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1152 | safari_zone_center@18,20 | `TEXT_SAFARIZONECENTER_REST_HOUSE_SIGN` | `SafariZoneCenterRestHouseSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1153 | safari_zone_center@14,22 | `TEXT_SAFARIZONECENTER_TRAINER_TIPS_SIGN` | `SafariZoneCenterTrainerTipsSignText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1154 | safari_zone_center@14,10 | `TEXT_SAFARIZONECENTER_NUGGET` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1155 | safari_zone_center_rest_house@3,2 | `TEXT_SAFARIZONECENTERRESTHOUSE_GIRL` | `SafariZoneCenterRestHouseGirlText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1156 | safari_zone_center_rest_house@1,4 | `TEXT_SAFARIZONECENTERRESTHOUSE_SCIENTIST` | `SafariZoneCenterRestHouseScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1157 | safari_zone_secret_house@3,3 | `TEXT_SAFARIZONESECRETHOUSE_FISHING_GURU` | `SafariZoneSecretHouseFishingGuruText` | `ligado_script` | script `gen1_safarizonesecrethousefishinggurutext` |
| 1158 | safari_zone_west_rest_house@4,4 | `TEXT_SAFARIZONEWESTRESTHOUSE_SCIENTIST` | `SafariZoneWestRestHouseScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1159 | safari_zone_west_rest_house@0,2 | `TEXT_SAFARIZONEWESTRESTHOUSE_COOLTRAINER_M` | `SafariZoneWestRestHouseCooltrainerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1160 | safari_zone_west_rest_house@6,2 | `TEXT_SAFARIZONEWESTRESTHOUSE_SILPH_WORKER_F` | `SafariZoneWestRestHouseSilphWorkerFText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1161 | safari_zone_east_rest_house@1,3 | `TEXT_SAFARIZONEEASTRESTHOUSE_SCIENTIST` | `SafariZoneEastRestHouseScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1162 | safari_zone_east_rest_house@4,2 | `TEXT_SAFARIZONEEASTRESTHOUSE_ROCKER` | `SafariZoneEastRestHouseRockerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1163 | safari_zone_east_rest_house@5,2 | `TEXT_SAFARIZONEEASTRESTHOUSE_SILPH_WORKER_M` | `SafariZoneEastRestHouseSilphWorkerMText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1164 | safari_zone_north_rest_house@6,3 | `TEXT_SAFARIZONENORTHRESTHOUSE_SCIENTIST` | `SafariZoneNorthRestHouseScientistText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1165 | safari_zone_north_rest_house@3,4 | `TEXT_SAFARIZONENORTHRESTHOUSE_SAFARI_ZONE_WORKER` | `SafariZoneNorthRestHouseSafariZoneWorkerText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1166 | safari_zone_north_rest_house@1,5 | `TEXT_SAFARIZONENORTHRESTHOUSE_GENTLEMAN` | `SafariZoneNorthRestHouseGentlemanText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1167 | cerulean_cave_2f@29,9 | `TEXT_CERULEANCAVE2F_PP_UP` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1168 | cerulean_cave_2f@4,15 | `TEXT_CERULEANCAVE2F_ULTRA_BALL` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1169 | cerulean_cave_2f@13,6 | `TEXT_CERULEANCAVE2F_FULL_RESTORE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1170 | cerulean_cave_b1f@27,13 | `TEXT_CERULEANCAVEB1F_MEWTWO` | `CeruleanCaveB1FMewtwoText` | `generico_estatico` | objeto com staticSpecies |
| 1171 | cerulean_cave_b1f@16,9 | `TEXT_CERULEANCAVEB1F_ULTRA_BALL` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1172 | cerulean_cave_b1f@18,1 | `TEXT_CERULEANCAVEB1F_MAX_REVIVE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1173 | cerulean_cave_1f@7,13 | `TEXT_CERULEANCAVE1F_FULL_RESTORE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1174 | cerulean_cave_1f@19,3 | `TEXT_CERULEANCAVE1F_MAX_ELIXER` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1175 | cerulean_cave_1f@5,0 | `TEXT_CERULEANCAVE1F_NUGGET` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1176 | name_raters_house@5,3 | `TEXT_NAMERATERSHOUSE_NAME_RATER` | `NameRatersHouseNameRaterText` | `ligado_runtime` | referência literal no runtime |
| 1177 | cerulean_badge_house@5,3 | `TEXT_CERULEANBADGEHOUSE_MIDDLE_AGED_MAN` | `CeruleanBadgeHouseMiddleAgedManText` | `ligado_script` | script `gen1_ceruleanbadgehousemiddleagedmantext` |
| 1178 | rock_tunnel_b1f@11,13 | `TEXT_ROCKTUNNELB1F_COOLTRAINER_F1` | `RockTunnelB1FCooltrainerF1Text` | `generico_treinador` | helper TalkToTrainer |
| 1179 | rock_tunnel_b1f@6,10 | `TEXT_ROCKTUNNELB1F_HIKER1` | `RockTunnelB1FHiker1Text` | `generico_treinador` | helper TalkToTrainer |
| 1180 | rock_tunnel_b1f@3,5 | `TEXT_ROCKTUNNELB1F_SUPER_NERD1` | `RockTunnelB1FSuperNerd1Text` | `generico_treinador` | helper TalkToTrainer |
| 1181 | rock_tunnel_b1f@20,21 | `TEXT_ROCKTUNNELB1F_SUPER_NERD2` | `RockTunnelB1FSuperNerd2Text` | `generico_treinador` | helper TalkToTrainer |
| 1182 | rock_tunnel_b1f@30,10 | `TEXT_ROCKTUNNELB1F_HIKER2` | `RockTunnelB1FHiker2Text` | `generico_treinador` | helper TalkToTrainer |
| 1183 | rock_tunnel_b1f@14,28 | `TEXT_ROCKTUNNELB1F_COOLTRAINER_F2` | `RockTunnelB1FCooltrainerF2Text` | `generico_treinador` | helper TalkToTrainer |
| 1184 | rock_tunnel_b1f@33,5 | `TEXT_ROCKTUNNELB1F_HIKER3` | `RockTunnelB1FHiker3Text` | `generico_treinador` | helper TalkToTrainer |
| 1185 | rock_tunnel_b1f@26,30 | `TEXT_ROCKTUNNELB1F_SUPER_NERD3` | `RockTunnelB1FSuperNerd3Text` | `generico_treinador` | helper TalkToTrainer |
| 1186 | silph_co_9f@3,14 | `TEXT_SILPHCO9F_NURSE` | `SilphCo9FNurseText` | `ligado_script` | script `gen1_silphco9fnursetext` |
| 1187 | silph_co_9f@2,4 | `TEXT_SILPHCO9F_ROCKET1` | `SilphCo9FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1188 | silph_co_9f@21,13 | `TEXT_SILPHCO9F_SCIENTIST` | `SilphCo9FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1189 | silph_co_9f@13,16 | `TEXT_SILPHCO9F_ROCKET2` | `SilphCo9FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1190 | silph_co_10f@1,9 | `TEXT_SILPHCO10F_ROCKET` | `SilphCo10FRocketText` | `generico_treinador` | helper TalkToTrainer |
| 1191 | silph_co_10f@10,2 | `TEXT_SILPHCO10F_SCIENTIST` | `SilphCo10FScientistText` | `generico_treinador` | helper TalkToTrainer |
| 1192 | silph_co_10f@9,15 | `TEXT_SILPHCO10F_SILPH_WORKER_F` | `SilphCo10FSilphWorkerFText` | `ligado_script` | script `gen1_silphco10fsilphworkerftext` |
| 1193 | silph_co_10f@2,12 | `TEXT_SILPHCO10F_TM_EARTHQUAKE` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1194 | silph_co_10f@4,14 | `TEXT_SILPHCO10F_RARE_CANDY` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1195 | silph_co_10f@5,11 | `TEXT_SILPHCO10F_CARBOS` | `PickUpItemText` | `generico_item` | rotina PickUpItemText |
| 1196 | silph_co_11f@7,5 | `TEXT_SILPHCO11F_SILPH_PRESIDENT` | `SilphCo11FSilphPresidentText` | `ligado_script` | script `gen1_silphco11fsilphpresidenttext` |
| 1197 | silph_co_11f@10,5 | `TEXT_SILPHCO11F_BEAUTY` | `SilphCo11FBeautyText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1198 | silph_co_11f@6,9 | `TEXT_SILPHCO11F_GIOVANNI` | `SilphCo11FGiovanniText` | `ligado_script` | script `gen1_silphco11fgiovannitext` |
| 1199 | silph_co_11f@3,16 | `TEXT_SILPHCO11F_ROCKET1` | `SilphCo11FRocket1Text` | `generico_treinador` | helper TalkToTrainer |
| 1200 | silph_co_11f@15,9 | `TEXT_SILPHCO11F_ROCKET2` | `SilphCo11FRocket2Text` | `generico_treinador` | helper TalkToTrainer |
| 1201 | aux:SilphCo11F.asm | `TEXT_SILPHCO11F_GIOVANNI_YOU_RUINED_OUR_PLANS` | `SilphCo11FGiovanniYouRuinedOurPlansText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1202 | silph_co_elevator@3,0 | `TEXT_SILPHCOELEVATOR_ELEVATOR` | `SilphCoElevatorElevatorText` | `ligado_script` | script `gen1_silphcoelevator` |
| 1203 | trade_center@2,2 | `TEXT_TRADECENTER_OPPONENT` | `TradeCenterOpponentText` | `ligado_runtime` | referência literal no runtime |
| 1204 | colosseum@2,2 | `TEXT_COLOSSEUM_OPPONENT` | `ColosseumOpponentText` | `ligado_runtime` | referência literal no runtime |
| 1205 | loreleis_room@5,2 | `TEXT_LORELEISROOM_LORELEI` | `LoreleisRoomLoreleiText` | `generico_treinador` | helper TalkToTrainer |
| 1206 | aux:LoreleisRoom.asm | `TEXT_LORELEISROOM_DONT_RUN_AWAY` | `LoreleisRoomLoreleiDontRunAwayText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1207 | brunos_room@5,2 | `TEXT_BRUNOSROOM_BRUNO` | `BrunosRoomBrunoText` | `generico_treinador` | helper TalkToTrainer |
| 1208 | aux:BrunosRoom.asm | `TEXT_BRUNOSROOM_BRUNO_DONT_RUN_AWAY` | `BrunosRoomBrunoDontRunAwayText` | `generico_texto_simples` | texto sem efeitos colaterais |
| 1209 | agathas_room@5,2 | `TEXT_AGATHASROOM_AGATHA` | `AgathasRoomAgathaText` | `generico_treinador` | helper TalkToTrainer |
| 1210 | aux:AgathasRoom.asm | `TEXT_AGATHASROOM_AGATHA_DONT_RUN_AWAY` | `AgathasRoomAgathaDontRunAwayText` | `generico_texto_simples` | texto sem efeitos colaterais |
