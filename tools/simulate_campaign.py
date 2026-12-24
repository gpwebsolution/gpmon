#!/usr/bin/env python3
"""Simulação determinística da curva de campanha do GPMON.

Não roda batalhas: usa a mesma fórmula de EXP de `lib/game/battle.dart` e as
tabelas de encontro para estimar quantas vitórias selvagens um inicial precisa
para chegar ao nível do próximo ginásio. Serve para revisar níveis/preços sem
abrir o jogo.

Uso: python3 tools/simulate_campaign.py
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load(name):
    with open(os.path.join(ROOT, 'assets', 'data', f'{name}.json'),
              encoding='utf-8') as f:
        return json.load(f)


def xp_for_level(level, growth='medium'):
    n = level ** 3
    return {'fast': n * 4 // 5, 'medium': n, 'slow': n * 5 // 4}[growth]


def main():
    species = {s['id']: s for s in load('species')['species']}
    encounters = load('encounters')['encounters']
    trainers = {t['id']: t for t in load('trainers')['trainers']}
    shops = load('shops')['shops']
    starter = species['brasito']
    money = 3000
    level = 5

    stages = [
        ('route1', 'lider', 'Rota 1'),
        ('route2', 'lider2', 'Rota 2'),
        ('route3', 'elite1', 'Rota 3'),
        ('route3', 'elite4', 'Liga (Elite 4)'),
        ('route3', 'champion', 'Liga (Campeão)'),
        ('route4', 'lider3', 'Rota 4 / Ginásio Trovão'),
        ('route5', 'lider4', 'Rota 5 / Ginásio Raiz'),
        ('route6', 'lider5', 'Rota 6 / Ginásio Peçonha'),
        ('route7', 'lider6', 'Rota 7 / Ginásio Sonho'),
        ('route8', 'lider7', 'Rota 8 / Ginásio Brasa'),
        ('route9', 'lider8', 'Rota 9 / Ginásio Terra'),
        ('route10', 'guardiao_ilha', 'Rota 10 / Guardião'),
        ('route11', 'mestre_liga', 'Rota 11 / Mestre da Liga'),
    ]

    print(f'Inicial: {starter["id"]} (growth={starter["growth"]}, '
          f'xpYield={starter["xpYield"]})  dinheiro=¥{money}')
    print(f'{"etapa":32} {"alvo":>4} {"selvagens":>9} {"prêmio":>7} {"dívida":>7}')
    ok = True
    for route, trainer_id, label in stages:
        trainer = trainers[trainer_id]
        target = max(m['level'] for m in trainer['team'])
        slots = encounters[route]['slots']
        avg_level = sum((s['min'] + s['max']) / 2 * s['weight']
                        for s in slots) / 100
        avg_yield = sum(species[s['species']]['xpYield'] * s['weight'] / 100
                        for s in slots)
        per_battle = max(1.0, avg_yield * avg_level / 7)
        need = max(0, xp_for_level(target, starter['growth']) -
                   xp_for_level(level, starter['growth']))
        battles = need / per_battle
        prize = target * trainer.get('moneyBonus', 20)
        if trainer.get('badge') is not None:
            prize += 500
        money += prize
        affordable = money >= 3000  # TM premium de referência
        ok = ok and battles <= 150 and affordable
        print(f'{label:32} {target:4} {battles:9.1f} {prize:7} '
              f'{"ok" if affordable else "apertado":>7}')
        level = target

    print('\nLojas:')
    for shop_id in ('village', 'porto', 'league'):
        items = shops[shop_id]['items']
        cheapest = min(e['price'] for e in items)
        print(f'  {shop_id:8} {len(items):2} itens, mínimo ¥{cheapest}')

    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
