#!/usr/bin/env python3
"""Verifica a paridade e a integridade dos JSON da Gen 1.

1. Regenera a partir do pokered e compara byte a byte (`--check` do gerador).
2. Valida invariantes e referências cruzadas entre os arquivos.

Uso:
    python3 tools/verify_parity.py --pokered /tmp/pokered
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_data_from_pokered as gen  # noqa: E402
import build_rarity  # noqa: E402
import build_scripts_from_pokered as scripts  # noqa: E402

OUT = Path("assets/data/gen1")

GROWTH_LEVEL_100 = {
    "MEDIUM_FAST": 1_000_000,
    "SLIGHTLY_FAST": 849_970,
    "SLIGHTLY_SLOW": 949_930,
    "MEDIUM_SLOW": 1_059_860,
    "FAST": 800_000,
    "SLOW": 1_250_000,
}


def fail(problems: list[str], message: str) -> None:
    problems.append(message)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pokered", type=Path, required=True)
    parser.add_argument("--ptbr", type=Path)
    args = parser.parse_args()

    rendered = gen.build_all(args.pokered, args.ptbr)
    problems: list[str] = []

    for name, text in rendered.items():
        path = OUT / name
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            fail(problems, f"{name}: desatualizado em relação ao pokered")

    script_files, script_extra = scripts.build(args.pokered, args.ptbr)
    if args.ptbr is not None:
        # Os textos dos scripts são localizados; sem a tradução o conteúdo em
        # inglês não bate com os arquivos versionados (gerados com --ptbr).
        for name, data in script_files.items():
            path = scripts.OUT_DIR / name
            if not path.exists() or path.read_bytes() != data:
                fail(
                    problems,
                    f"scripts/{name}: desatualizado em relação ao pokered",
                )
    for path_name, data in script_extra.items():
        path = Path(path_name)
        if not path.exists() or path.read_bytes() != data:
            fail(problems, f"{path_name}: desatualizado em relação ao pokered")

    rarity_text = build_rarity.render(args.pokered)
    rarity_path = OUT / "rarity.json"
    if not rarity_path.exists() or rarity_path.read_text(encoding="utf-8") != rarity_text:
        fail(
            problems,
            "rarity.json: desatualizado; rode python3 tools/build_rarity.py",
        )

    species = json.loads(rendered["species.json"])["species"]
    moves = json.loads(rendered["moves.json"])["moves"]
    types = json.loads(rendered["types.json"])
    items_doc = json.loads(rendered["items.json"])
    trainers = json.loads(rendered["trainers.json"])["classes"]
    wild_red = json.loads(rendered["wild_red.json"])["maps"]
    wild_blue = json.loads(rendered["wild_blue.json"])["maps"]
    if rendered["wild.json"] != rendered["wild_red.json"]:
        fail(problems, "wild.json deve ser alias de wild_red.json")
    wild = wild_red
    marts = json.loads(rendered["marts.json"])["marts"]
    dialogue = json.loads(rendered["trainer_dialogue.json"])["trainers"]
    instances = json.loads(rendered["trainer_instances.json"])["trainers"]
    trades = json.loads(rendered["trades.json"])["trades"]
    prizes_red = json.loads(rendered["prizes_red.json"])["vendors"]
    prizes_blue = json.loads(rendered["prizes_blue.json"])["vendors"]
    if rendered["prizes.json"] != rendered["prizes_red.json"]:
        fail(problems, "prizes.json deve ser alias de prizes_red.json")
    prizes = prizes_red
    fishing = json.loads(rendered["fishing.json"])

    species_keys = {s["key"] for s in species}
    species_slugs = {s["slug"] for s in species}
    move_keys = {m["key"] for m in moves}
    item_keys = {i["key"] for i in items_doc["items"]} | {
        m["key"] for m in items_doc["machines"]
    }
    type_keys = {t["key"] for t in types["types"]}
    dex_numbers = {s["dexNumber"] for s in species}
    item_ids = {i["id"] for i in items_doc["items"]} | {
        m["id"] for m in items_doc["machines"]
    }
    machine_runtime_ids = {f"tm{m['number']}" for m in items_doc["machines"]}

    trade_ids = {t["id"] for t in trades}
    if len(trades) != 10 or len(trade_ids) != 10:
        fail(problems, "trocas não cobrem 10 entradas únicas")
    if sum(1 for t in trades if t["textId"]) != 9:
        fail(problems, "trocas usadas deveriam ser 9")
    for t in trades:
        prefix = f"troca {t['id']}"
        if t["giveSpecies"] not in species_slugs:
            fail(problems, f"{prefix}: dá espécie inexistente {t['giveSpecies']}")
        if t["receiveSpecies"] not in species_slugs:
            fail(
                problems,
                f"{prefix}: recebe espécie inexistente {t['receiveSpecies']}",
            )
        if t["dialogSet"] not in {"casual", "happy", "evolution"}:
            fail(problems, f"{prefix}: dialogSet inválido {t['dialogSet']}")
        if not t["nickname"]:
            fail(problems, f"{prefix}: sem apelido")
    if prizes_red != prizes:
        fail(problems, "prizes_red.json divergente de prizes.json")
    for label_ver, vendors in (("red", prizes_red), ("blue", prizes_blue)):
        prize_ids = {v["id"] for v in vendors}
        prize_text_ids = {v["textId"] for v in vendors}
        if len(vendors) != 3 or len(prize_ids) != 3 or len(prize_text_ids) != 3:
            fail(problems, f"{label_ver}: bancas de prêmios devem ser 3 entradas únicas")
        for v in vendors:
            prefix = f"{label_ver}/banca {v['id']}"
            if len(v["prizes"]) != 3:
                fail(problems, f"{prefix}: esperava 3 prêmios")
            for prize in v["prizes"]:
                if prize["price"] <= 0:
                    fail(problems, f"{prefix}: preço inválido")
                if prize["kind"] == "mon":
                    if prize["species"] not in species_slugs:
                        fail(problems, f"{prefix}: espécie inválida {prize['species']}")
                    if not (1 <= prize["level"] <= 100):
                        fail(problems, f"{prefix}: nível inválido {prize['level']}")
                elif prize["kind"] == "tm":
                    if prize["item"] not in machine_runtime_ids:
                        fail(problems, f"{prefix}: TM inválida {prize['item']}")
                else:
                    fail(problems, f"{prefix}: tipo de prêmio inválido")

    def prize_signature(vendors):
        return {
            v["id"]: [
                (p.get("species") or p.get("item"), p.get("level"), p["price"])
                for p in v["prizes"]
            ]
            for v in vendors
        }

    if prize_signature(prizes_red)["mon1"] != [
        ("abra", 9, 180),
        ("clefairy", 8, 500),
        ("nidorina", 17, 1200),
    ]:
        fail(problems, "prêmios Red mon1 divergentes do prizes.asm")
    if prize_signature(prizes_blue)["mon1"] != [
        ("abra", 6, 120),
        ("clefairy", 12, 750),
        ("nidorino", 17, 1200),
    ]:
        fail(problems, "prêmios Blue mon1 divergentes do prizes.asm")
    if prize_signature(prizes_red)["mon2"] != [
        ("dratini", 18, 2800),
        ("scyther", 25, 5500),
        ("porygon", 26, 9999),
    ]:
        fail(problems, "prêmios Red mon2 divergentes do prizes.asm")
    if prize_signature(prizes_blue)["mon2"] != [
        ("pinsir", 20, 2500),
        ("dratini", 24, 4600),
        ("porygon", 18, 6500),
    ]:
        fail(problems, "prêmios Blue mon2 divergentes do prizes.asm")
    if [s["dexNumber"] for s in species] != list(range(1, 152)):
        fail(problems, "espécies não cobrem 1..151")
    if len({s["internalIndex"] for s in species}) != 151:
        fail(problems, "internalIndex duplicado")
    if [m["id"] for m in moves] != list(range(1, 166)):
        fail(problems, "golpes não cobrem 1..165")
    if len(types["types"]) != 15 or len(types["matchups"]) != 82:
        fail(problems, "tipos != 15 ou matchups != 82")
    if [i["id"] for i in items_doc["items"]] != list(range(1, 84)):
        fail(problems, "itens não cobrem 1..83")
    if [m["id"] for m in items_doc["machines"]] != list(range(196, 251)):
        fail(problems, "máquinas não cobrem 196..250")
    if [c["id"] for c in trainers] != list(range(1, 48)):
        fail(problems, "treinadores não cobrem 1..47")
    if len({m["key"] for m in wild}) != len(wild):
        fail(problems, "chave de mapa selvagem duplicada")
    if len(wild_blue) != 58 or len({m["key"] for m in wild_blue}) != 58:
        fail(problems, "wild_blue.json deve ter 58 áreas únicas")
    if [m["key"] for m in wild_red] != [m["key"] for m in wild_blue]:
        fail(problems, "wild_blue.json deve ter as mesmas áreas do Red")
    diff_maps = [
        r["key"]
        for r, b in zip(wild_red, wild_blue)
        if r["grass"] != b["grass"] or r["water"] != b["water"]
    ]
    if len(diff_maps) != 34:
        fail(problems, f"esperava 34 mapas diferentes entre Red e Blue, achei {len(diff_maps)}")
    red_by_key = {m["key"]: m for m in wild_red}
    blue_by_key = {m["key"]: m for m in wild_blue}

    def grass_species(dex_to_species, area):
        return [
            dex_to_species[s["species"]]
            for s in ((area.get("grass") or {}).get("slots", []))
        ]

    dex_to_species = {s["dexNumber"]: s["slug"] for s in species}
    route22_red = grass_species(dex_to_species, red_by_key["ROUTE_22"])
    route22_blue = grass_species(dex_to_species, blue_by_key["ROUTE_22"])
    if (route22_red.count("nidoranm"), route22_red.count("nidoranf")) != (3, 2):
        fail(problems, "Route 22 Red deveria ter 3 Nidoran♂ e 2 Nidoran♀")
    if (route22_blue.count("nidoranm"), route22_blue.count("nidoranf")) != (2, 3):
        fail(problems, "Route 22 Blue deveria ter 2 Nidoran♂ e 3 Nidoran♀")
    if len(marts) != 16 or len({m["key"] for m in marts}) != len(marts):
        fail(problems, "lojas não cobrem 16 entradas únicas")
    if sum(1 for m in marts if m["unreferenced"]) != 2:
        fail(problems, "lojas não marcadas: esperava 2 não referenciadas")

    for s in species:
        prefix = f"espécie {s['key']}"
        if s["growthRate"] not in GROWTH_LEVEL_100:
            fail(problems, f"{prefix}: growthRate {s['growthRate']} desconhecido")
        if not (1 <= len(s["types"]) <= 2) or any(t not in type_keys for t in s["types"]):
            fail(problems, f"{prefix}: tipos inválidos {s['types']}")
        if len(set(s["types"])) != len(s["types"]):
            fail(problems, f"{prefix}: tipos duplicados {s['types']}")
        if not (0 <= s["catchRate"] <= 255) or s["baseExp"] <= 0:
            fail(problems, f"{prefix}: catchRate/baseExp inválidos")
        if s["dex"] is None:
            fail(problems, f"{prefix}: sem entrada de Pokédex")
        else:
            pages = s["dex"].get("textPages")
            if not pages or not all(
                isinstance(page, list)
                and page
                and all(isinstance(line, str) and line for line in page)
                for page in pages
            ):
                fail(problems, f"{prefix}: texto de Pokédex inválido")
        for mv in s["level1Moves"] + s["tmhm"] + [x["move"] for x in s["learnset"]]:
            if mv not in move_keys:
                fail(problems, f"{prefix}: golpe inexistente {mv}")
        for evo in s["evolutions"]:
            if evo["species"] not in species_keys:
                fail(problems, f"{prefix}: evolução para {evo['species']} inexistente")
            if evo["method"] == "ITEM" and evo["item"] not in item_keys:
                fail(problems, f"{prefix}: item de evolução {evo['item']} inexistente")
        if s["dex"] and not (
            0 <= s["dex"]["heightFeet"] <= 99
            and 0 <= s["dex"]["heightInches"] <= 11
            and s["dex"]["weightTenthsLb"] > 0
        ):
            fail(problems, f"{prefix}: medidas da Pokédex inválidas")

    effect_kinds = {
        "inflictStatus",
        "confuse",
        "flinch",
        "statStage",
        "multiHit",
        "recoil",
        "drain",
        "heal",
        "ohko",
        "fixedDamage",
        "payDay",
        "selfDestruct",
        "recharge",
        "neverMiss",
        "noEffect",
        "jumpKick",
        "deferred",
    }
    special_types = {"FIRE", "WATER", "GRASS", "ELECTRIC", "PSYCHIC", "ICE", "DRAGON"}
    deferred_effects = {
        "BIDE_EFFECT",
        "CHARGE_EFFECT",
        "CONVERSION_EFFECT",
        "DISABLE_EFFECT",
        "FLY_EFFECT",
        "FOCUS_ENERGY_EFFECT",
        "HAZE_EFFECT",
        "LEECH_SEED_EFFECT",
        "LIGHT_SCREEN_EFFECT",
        "METRONOME_EFFECT",
        "MIMIC_EFFECT",
        "MIRROR_MOVE_EFFECT",
        "MIST_EFFECT",
        "RAGE_EFFECT",
        "REFLECT_EFFECT",
        "SUBSTITUTE_EFFECT",
        "SWITCH_AND_TELEPORT_EFFECT",
        "THRASH_PETAL_DANCE_EFFECT",
        "TRANSFORM_EFFECT",
        "TRAPPING_EFFECT",
    }
    seen_deferred: set[str] = set()
    for m in moves:
        if m["type"] not in type_keys:
            fail(problems, f"golpe {m['key']}: tipo {m['type']} inexistente")
        if not (0 <= m["power"] <= 255 and 0 <= m["accuracy"] <= 100):
            fail(problems, f"golpe {m['key']}: power/accuracy inválidos")
        if not (1 <= m["pp"] <= 40):
            fail(problems, f"golpe {m['key']}: PP inválido")
        if not (0 <= m["effectId"] <= 0x56):
            fail(problems, f"golpe {m['key']}: effectId inválido {m['effectId']}")
        if m["power"] == 0:
            expected_category = "status"
        elif m["type"] in special_types:
            expected_category = "special"
        else:
            expected_category = "physical"
        if m["category"] != expected_category:
            fail(problems, f"golpe {m['key']}: categoria {m['category']} inválida")
        if not isinstance(m["effects"], list):
            fail(problems, f"golpe {m['key']}: effects não é lista")
        for effect in m["effects"]:
            kind = effect.get("kind")
            if kind not in effect_kinds:
                fail(problems, f"golpe {m['key']}: efeito {kind} desconhecido")
            if kind == "deferred":
                seen_deferred.add(effect["effect"])
                if effect["effect"] not in deferred_effects:
                    fail(problems, f"golpe {m['key']}: adiado {effect['effect']} fora da lista")
    if seen_deferred != deferred_effects:
        fail(problems, f"efeitos adiados cobertos: {sorted(seen_deferred ^ deferred_effects)}")
    if [m["key"] for m in moves if m["highCrit"]] != [
        "KARATE_CHOP",
        "RAZOR_LEAF",
        "CRABHAMMER",
        "SLASH",
    ]:
        fail(problems, "golpes de crítico alto divergentes de HighCriticalMoves")
    by_key = {m["key"]: m for m in moves}
    if by_key["QUICK_ATTACK"]["priority"] != 1 or by_key["COUNTER"]["priority"] != -1:
        fail(problems, "prioridade de Quick Attack/Counter inválida")
    if by_key["EMBER"]["effects"][0].get("status") != "burn":
        fail(problems, "EMBER: deveria queimar")
    if by_key["SLASH"]["highCrit"] is not True:
        fail(problems, "SLASH: deveria ser crítico alto")
    item_categories = {"ball", "medicine", "key", "misc", "stone", "battle", "tm"}
    item_pockets = {"items", "balls", "tms", "key"}
    for item in items_doc["items"]:
        prefix = f"item {item['key']}"
        for field in ("use", "category", "pocket", "effect"):
            if not item.get(field):
                fail(problems, f"{prefix}: campo {field} ausente")
        if not re.match(r"^(ItemUse\w+|UnusableItem)$", item["use"]):
            fail(problems, f"{prefix}: rotina de uso inválida {item['use']}")
        if item["category"] not in item_categories:
            fail(problems, f"{prefix}: categoria inválida {item['category']}")
        if item["pocket"] not in item_pockets:
            fail(problems, f"{prefix}: bolso inválido {item['pocket']}")
        if not item["effect"].get("kind"):
            fail(problems, f"{prefix}: efeito sem kind")
        if item["category"] == "ball" and item["effect"]["kind"] != "capture":
            fail(problems, f"{prefix}: esfera sem efeito de captura")
        if item["category"] == "stone" and item["effect"]["kind"] != "evolve":
            fail(problems, f"{prefix}: pedra sem efeito de evolução")
    anchors = {i["key"]: i for i in items_doc["items"]}
    if anchors["POTION"]["effect"].get("amount") != 20:
        fail(problems, "POTION: cura deveria ser 20")
    if anchors["FULL_RESTORE"]["effect"].get("curesAll") is not True:
        fail(problems, "FULL_RESTORE: deveria curar status")
    if anchors["MAX_REVIVE"]["effect"].get("fraction") != 1.0:
        fail(problems, "MAX_REVIVE: deveria reviver com HP cheio")
    if anchors["MAX_REPEL"]["effect"].get("steps") != 250:
        fail(problems, "MAX_REPEL: deveria durar 250 passos")
    for ball, kind in (
        ("POKE_BALL", "poke"),
        ("GREAT_BALL", "great"),
        ("ULTRA_BALL", "ultra"),
        ("MASTER_BALL", "master"),
        ("SAFARI_BALL", "safari"),
    ):
        if anchors[ball]["effect"].get("ball") != kind:
            fail(problems, f"{ball}: tipo de esfera deveria ser {kind}")
    for machine in items_doc["machines"]:
        if machine["move"] not in move_keys:
            fail(problems, f"máquina {machine['key']}: golpe {machine['move']} inexistente")
        if machine["category"] != "tm" or machine["pocket"] != "tms":
            fail(problems, f"máquina {machine['key']}: categoria/bolso inválidos")
        effect = machine["effect"]
        if effect.get("kind") != "teach" or effect.get("move") != machine["move"]:
            fail(problems, f"máquina {machine['key']}: efeito teach inválido")
        if effect.get("hm") != (machine["kind"] == "HM"):
            fail(problems, f"máquina {machine['key']}: flag hm inválida")

    unused_trainers = {"UNUSED_JUGGLER", "CHIEF"}
    ai_routines = {
        "GenericAI",
        "JugglerAI",
        "BlackbeltAI",
        "GiovanniAI",
        "CooltrainerMAI",
        "CooltrainerFAI",
        "BrockAI",
        "MistyAI",
        "LtSurgeAI",
        "ErikaAI",
        "KogaAI",
        "BlaineAI",
        "SabrinaAI",
        "Rival2AI",
        "Rival3AI",
        "LoreleiAI",
        "BrunoAI",
        "AgathaAI",
        "LanceAI",
    }
    for c in trainers:
        if not c["parties"] and c["key"] not in unused_trainers:
            fail(problems, f"treinador {c['key']}: sem party")
        if any(mod not in (1, 2, 3, 4) for mod in c["moveChoiceMods"]):
            fail(problems, f"treinador {c['key']}: moveChoiceMods inválidos")
        if len(c["moveChoiceMods"]) != len(set(c["moveChoiceMods"])):
            fail(problems, f"treinador {c['key']}: moveChoiceMods duplicados")
        if c["ai"]["routine"] not in ai_routines:
            fail(problems, f"treinador {c['key']}: IA desconhecida")
        if not (1 <= c["ai"]["uses"] <= 5):
            fail(problems, f"treinador {c['key']}: usos de IA inválidos")
        for party in c["parties"]:
            if not party:
                fail(problems, f"treinador {c['key']}: party vazia")
            for mon in party:
                if mon["species"] not in dex_numbers:
                    fail(problems, f"treinador {c['key']}: espécie {mon['species']} inválida")
                if not (1 <= mon["level"] <= 100):
                    fail(problems, f"treinador {c['key']}: nível {mon['level']} inválido")

    if len(dialogue) != 322 or len({d["event"] for d in dialogue}) != len(dialogue):
        fail(problems, "falas de treinador não cobrem 322 eventos únicos")
    for row in dialogue:
        if not row["map"] or not row["header"]:
            fail(problems, f"fala {row['event']}: origem ausente")
        if not (0 <= row["sight"] <= 15):
            fail(problems, f"fala {row['event']}: sight inválido")
        for key in ("before", "end", "after"):
            if not row[key]:
                fail(problems, f"fala {row['event']}/{key}: vazia")

    for mart in marts:
        if not mart["items"]:
            fail(problems, f"loja {mart['key']}: estoque vazio")
        for item in mart["items"]:
            if item["id"] not in item_ids:
                fail(problems, f"loja {mart['key']}: item {item['key']} inválido")

    classes_by_key = {c["key"]: c for c in trainers}
    dialogue_events = {d["event"] for d in dialogue}
    if len(instances) != 334:
        fail(problems, f"instâncias de treinador != 334 ({len(instances)})")
    with_event = [row for row in instances if row["event"]]
    if len(with_event) != 310:
        fail(
            problems,
            f"instâncias com evento != 310 ({len(with_event)})",
        )
    if len(instances) - len(with_event) != 24:
        fail(
            problems,
            f"instâncias sem evento != 24 ({len(instances) - len(with_event)})",
        )
    instance_events = {row["event"] for row in with_event}
    if len(instance_events) != len(with_event):
        fail(problems, "evento de treinador em mais de um objeto de mapa")
    if not instance_events <= dialogue_events:
        fail(problems, "instância usa evento sem fala de treinador")
    positions = {(row["map"], row["x"], row["y"]) for row in instances}
    if len(positions) != len(instances):
        fail(problems, "dois treinadores na mesma posição de mapa")
    for row in instances:
        prefix = f"treinador {row['map']}/{row['text']}"
        for key in ("map", "sprite", "text", "class"):
            if not row[key]:
                fail(problems, f"{prefix}: campo {key} ausente")
        if row["x"] < 0 or row["y"] < 0:
            fail(problems, f"{prefix}: coordenada inválida")
        trainer = classes_by_key.get(row["class"])
        if trainer is None:
            fail(problems, f"{prefix}: classe {row['class']} desconhecida")
        elif not (1 <= row["party"] <= len(trainer["parties"])):
            fail(problems, f"{prefix}: party {row['party']} fora da faixa")
        if row["event"] is None:
            continue
        if not (0 <= row["sight"] <= 15):
            fail(problems, f"{prefix}: sight inválido")
        for key in ("before", "end", "after"):
            if not row[key]:
                fail(problems, f"{prefix}/{key}: fala vazia")

    text_pt_path = OUT / "text_pt.json"
    if not text_pt_path.exists():
        fail(problems, "text_pt.json: tradução pt-BR ausente")
    else:
        text_pt = json.loads(text_pt_path.read_text(encoding="utf-8"))
        pt_dialogue = {row["event"]: row for row in text_pt["trainerDialogue"]}
        if len(pt_dialogue) != 322:
            fail(problems, f"text_pt: {len(pt_dialogue)} falas de treinador")
        if set(pt_dialogue) != dialogue_events:
            fail(problems, "text_pt: eventos de treinador divergentes")
        if set(text_pt["dexText"]) != {str(n) for n in dex_numbers}:
            fail(problems, "text_pt: Pokédex divergente")
        if set(text_pt["moveNames"]) != move_keys:
            fail(problems, "text_pt: nomes de golpes divergentes")
        if set(text_pt["trainerClassNames"]) != {c["key"] for c in trainers}:
            fail(problems, "text_pt: classes de treinador divergentes")
        for row in pt_dialogue.values():
            for section in ("before", "end", "after"):
                if not row[section]:
                    fail(problems, f"text_pt/{row['event']}/{section}: fala vazia")
        for number, pages in text_pt["dexText"].items():
            if not any(any(line.strip() for line in page) for page in pages):
                fail(problems, f"text_pt: Pokédex {number} vazia")
        pt_blob = json.dumps(text_pt, ensure_ascii=False)
        for mark in ("´", "`", "^", "~"):
            if mark in pt_blob:
                fail(problems, f"text_pt: marcador de acento não decodificado {mark!r}")

    items_pt_path = OUT / "items_pt.json"
    if not items_pt_path.exists():
        fail(problems, "items_pt.json: tradução de itens ausente")
    else:
        items_pt = json.loads(items_pt_path.read_text(encoding="utf-8"))["items"]
        if set(items_pt) != {i["key"] for i in items_doc["items"]}:
            fail(problems, "items_pt: chaves de itens divergentes")
        for key, entry in items_pt.items():
            if not entry.get("name") or not entry.get("desc"):
                fail(problems, f"items_pt/{key}: nome ou descrição vazios")
            if any(mark in json.dumps(entry, ensure_ascii=False) for mark in ("´", "`", "^", "~")):
                fail(problems, f"items_pt/{key}: marcador de acento não decodificado")

    rods = fishing.get("rods", {})
    if set(rods) != {"old_rod", "good_rod", "super_rod"}:
        fail(problems, "pesca: esperava old_rod, good_rod e super_rod")
    old_slots = rods.get("old_rod", {}).get("slots", [])
    if old_slots != [{"level": 5, "species": 129}]:
        fail(problems, "pesca: Old Rod deve ser Magikarp nv5")
    good_slots = rods.get("good_rod", {}).get("slots", [])
    if sorted((s["level"], s["species"]) for s in good_slots) != [
        (10, 60),
        (10, 118),
    ]:
        fail(problems, "pesca: Good Rod deve ser Goldeen/Poliwag nv10")
    super_rod = rods.get("super_rod", {})
    groups = super_rod.get("groups", {})
    maps = super_rod.get("maps", {})
    if len(groups) != 10:
        fail(problems, "pesca: Super Rod deve ter 10 grupos")
    if len(maps) != 33:
        fail(problems, "pesca: Super Rod deve cobrir 33 mapas")
    for group, slots in groups.items():
        if not (2 <= len(slots) <= 4):
            fail(problems, f"pesca: grupo {group} com {len(slots)} espécies")
        for slot in slots:
            if slot["species"] not in dex_numbers:
                fail(problems, f"pesca: grupo {group} espécie inválida")
            if not (1 <= slot["level"] <= 100):
                fail(problems, f"pesca: grupo {group} nível inválido")
    for map_id, group in maps.items():
        if str(group) not in groups:
            fail(problems, f"pesca: mapa {map_id} aponta grupo inexistente {group}")
        if not (Path("assets/maps/gen1") / f"{map_id}.json").exists():
            fail(problems, f"pesca: mapa {map_id} não existe em assets/maps")
    if super_rod.get("maps", {}).get("route_12") != 7:
        fail(problems, "pesca: route_12 deveria usar o grupo 7")

    for label_ver, areas in (("red", wild_red), ("blue", wild_blue)):
        for area in areas:
            for kind in ("grass", "water"):
                data = area[kind]
                if data is None:
                    continue
                if not (0 <= data["rate"] <= 255):
                    fail(problems, f"{label_ver}/{area['key']}/{kind}: rate inválido")
                if data["rate"] > 0 and len(data["slots"]) != 10:
                    fail(
                        problems,
                        f"{label_ver}/{area['key']}/{kind}: {len(data['slots'])} slots",
                    )
                for slot in data["slots"]:
                    if slot["species"] not in dex_numbers:
                        fail(
                            problems,
                            f"{label_ver}/{area['key']}/{kind}: espécie inválida",
                        )
                    if not (1 <= slot["level"] <= 100):
                        fail(
                            problems,
                            f"{label_ver}/{area['key']}/{kind}: nível inválido",
                        )

    if problems:
        for p in problems:
            print(f"- {p}", file=sys.stderr)
        print(f"Paridade: FALHOU ({len(problems)} problemas)", file=sys.stderr)
        return 1

    print(
        "Paridade: OK "
        f"({len(species)} espécies, {len(moves)} golpes, {len(types['matchups'])} matchups, "
        f"{len(items_doc['items'])}+{len(items_doc['machines'])} itens, "
        f"{len(trainers)} treinadores, {len(wild)} áreas selvagens Red/"
        f"{len(wild_blue)} Blue, "
        f"{len(marts)} lojas, {len(dialogue)} falas de treinador, "
        f"{len(instances)} treinadores de mapa, "
        f"{len(trades)} trocas, {len(prizes)} bancas de prêmios Red/"
        f"{len(prizes_blue)} Blue, "
        f"{len(maps)} mapas de pesca, "
        f"{len(script_files) - 1} scripts)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
