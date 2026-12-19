/// Linhas localizadas de "ONDE ENCONTRAR" para a ficha do GPDex.
library;

import 'data.dart';
import 'map_names.dart';

String _sourceLabel(String key, String fallback) => Data.string(key, fallback);

String _mapNames(Iterable<String> maps) {
  final names = <String>[];
  for (final id in maps) {
    final name = mapNamePt(id);
    if (!names.contains(name)) names.add(name);
  }
  if (names.length <= 3) return names.join(', ');
  final shown = names.take(3).join(', ');
  return '$shown ${Data.format('dex_sources_more', {
        'count': '${names.length - 3}',
      }, '+${names.length - 3} fontes')}';
}

String _levels(Iterable<int> values) {
  final levels = {...values}.toList()..sort();
  if (levels.isEmpty) return '';
  return ' ${levels.map((l) => Data.format('dex_source_level', {
        'level': '$l'
      }, 'Nv$l')).join('/')}';
}

String _speciesName(String id) => (Data.species[id]?.name ?? id).toUpperCase();

String _formatEvolution(HabitatSource s) {
  final from = _speciesName(s.from ?? '');
  final method = s.method;
  String how;
  if (method == 'item') {
    final itemName = Data.items[s.item]?.name ?? s.item ?? '';
    how =
        Data.format('dex_source_evolution_item', {'item': itemName}, itemName);
  } else if (method == 'trade') {
    how = _sourceLabel('dex_source_evolution_trade', 'troca');
  } else {
    how = _levels([if (s.level != null) s.level!]).trim();
  }
  final fromText = Data.format('dex_source_from', {'name': from}, 'de $from');
  return why(how, fromText);
}

String why(String how, String fromText) => '$fromText ($how)';

/// Fontes de uma espécie no formato de linhas curtas e determinísticas.
List<String> habitatLines(SpeciesRarity? info, {String version = 'red'}) {
  if (info == null || info.sources.isEmpty) {
    return [_sourceLabel('dex_source_no_info', 'SEM FONTES')];
  }
  final lines = <String>[];
  final sources = [
    for (final s in info.sources)
      if (s.version == null || s.version == version) s,
  ];
  if (sources.isEmpty) {
    return [_sourceLabel('dex_source_no_info', 'SEM FONTES')];
  }

  final grass = sources
      .where((s) => s.kind == 'wild' && s.method == 'grass')
      .map((s) => s.mapId)
      .whereType<String>();
  final water = sources
      .where((s) => s.kind == 'wild' && s.method == 'water')
      .map((s) => s.mapId)
      .whereType<String>();
  if (grass.isNotEmpty) {
    lines.add(
      '${_sourceLabel('dex_source_wild', 'SELVAGEM')} '
      '(${_sourceLabel('dex_source_grass', 'GRAMADO')}): ${_mapNames(grass)}',
    );
  }
  if (water.isNotEmpty) {
    lines.add(
      '${_sourceLabel('dex_source_wild', 'SELVAGEM')} '
      '(${_sourceLabel('dex_source_water', 'ÁGUA')}): ${_mapNames(water)}',
    );
  }

  for (final method in ['old_rod', 'good_rod', 'super_rod']) {
    final entries = sources
        .where((s) => s.kind == 'fishing' && s.method == method)
        .toList();
    if (entries.isEmpty) continue;
    final rod = _sourceLabel(
      'dex_source_$method',
      switch (method) {
        'old_rod' => 'Vara Velha',
        'good_rod' => 'Vara Boa',
        _ => 'Super Vara',
      },
    );
    final maps = entries.map((s) => s.mapId).whereType<String>();
    final levels = entries.map((s) => s.level).whereType<int>();
    final mapText = maps.isEmpty ? '' : ' — ${_mapNames(maps)}';
    lines.add(
      '${_sourceLabel('dex_source_fishing', 'PESCA')}: $rod$mapText'
      '${_levels(levels)}',
    );
  }

  final starters = sources.where((s) => s.kind == 'starter').toList();
  for (final s in starters) {
    final map = s.mapId == null ? '' : ' — ${mapNamePt(s.mapId!)}';
    lines.add(
      '${_sourceLabel('dex_source_starter', 'INICIAL')}:$map'
      '${_levels([if (s.level != null) s.level!])}',
    );
  }

  for (final kind in ['gift', 'static', 'event', 'trade', 'prize']) {
    final entries = sources.where((s) => s.kind == kind).toList();
    for (final s in entries) {
      final labelKey = switch (kind) {
        'gift' => 'dex_source_gift',
        'static' => 'dex_source_static',
        'event' => 'dex_source_event',
        'trade' => 'dex_source_trade',
        _ => 'dex_source_prize',
      };
      final fallback = switch (kind) {
        'gift' => 'PRESENTE',
        'static' => 'ESTÁTICO',
        'event' => 'EVENTO',
        'trade' => 'TROCA',
        _ => 'PRÊMIO',
      };
      final label = _sourceLabel(labelKey, fallback);
      final parts = <String>[];
      if (s.mapId != null) parts.add(mapNamePt(s.mapId!));
      if (kind == 'trade' && s.giveSpecies != null) {
        final give = _speciesName(s.giveSpecies!);
        parts.add(Data.format(
          'dex_source_trade_for',
          {'name': give},
          'por $give',
        ));
      }
      if (s.level != null && kind != 'trade') {
        parts.add(Data.format(
          'dex_source_level',
          {'level': '${s.level}'},
          'Nv${s.level}',
        ));
      }
      if (s.note == 'poke_flute') {
        parts.add(_sourceLabel('dex_source_flute', 'Poké Flauta'));
      }
      if (s.postgame) {
        parts.add(_sourceLabel('dex_source_postgame', 'pós-jogo'));
      }
      lines.add('$label: ${parts.join(' — ')}');
    }
  }

  final evolutions = sources.where((s) => s.kind == 'evolution').toList();
  for (final s in evolutions) {
    lines.add(
      '${_sourceLabel('dex_source_evolution', 'EVOLUÇÃO')}: '
      '${_formatEvolution(s)}',
    );
  }

  if (lines.isEmpty) {
    lines.add(_sourceLabel('dex_source_no_info', 'SEM FONTES'));
  }
  return lines;
}
