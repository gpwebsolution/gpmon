/// Parser de mapas em JSON no formato Tiled.
///
/// Camadas esperadas: ground, collision, above (opcional) e objects.
/// Objetos aceitos: warp, npc, sign, item, trigger.
library;

import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import '../data/models.dart' show DataException;
import 'map_models.dart';

// Carrega e valida mapas JSON no formato Tiled.
class TiledMapLoader {
  final AssetBundle bundle;

  /// Diretório dos mapas Gen 1 (`assets/maps/gen1`).
  final String base;

  TiledMapLoader({AssetBundle? bundle, this.base = 'assets/maps/gen1'})
      : bundle = bundle ?? rootBundle;

  // Lê o índice que lista os ids de mapas disponíveis.
  Future<List<String>> loadIndex() async {
    final indexPath = '$base/index.json';
    try {
      final raw = await bundle.loadString(indexPath);
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw DataException('$indexPath deve ser uma lista de ids');
      }
      return [for (final id in decoded) id.toString()];
    } on DataException {
      rethrow;
    } catch (e) {
      throw DataException('Falha ao ler $indexPath: $e');
    }
  }

  // Carrega um mapa completo pelo seu identificador.
  Future<MapDef> load(String id) async {
    final path = '$base/$id.json';
    try {
      final raw = await bundle.loadString(path);
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw DataException('$path não contém um objeto JSON');
      }
      return _parse(id, Map<String, dynamic>.from(decoded));
    } on DataException {
      rethrow;
    } catch (e) {
      throw DataException('Falha ao ler $path: $e');
    }
  }

  // Normaliza propriedades em mapa ou lista do Tiled.
  Map<String, dynamic> _props(Object? raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is List) {
      final out = <String, dynamic>{};
      for (final p in raw) {
        if (p is Map && p['name'] != null) {
          out[p['name'].toString()] = p['value'];
        }
      }
      return out;
    }
    return const {};
  }

  // Lê camada de tiles e confere o tamanho esperado.
  List<int> _data(Map<String, dynamic> layer, String where, int expected) {
    final raw = layer['data'];
    if (raw is! List) throw DataException('$where.data deve ser uma lista');
    final out = [for (final v in raw) (v as num).toInt()];
    if (out.length != expected) {
      throw DataException(
          '$where.data tem ${out.length} tiles, esperado $expected');
    }
    return out;
  }

  // Converte JSON bruto em MapDef validado.
  MapDef _parse(String id, Map<String, dynamic> json) {
    final width = (json['width'] as num?)?.toInt() ?? 0;
    final height = (json['height'] as num?)?.toInt() ?? 0;
    if (width <= 0 || height <= 0) {
      throw DataException('Mapa "$id": width/height inválidos');
    }
    final expected = width * height;

    var tileCount = 0;
    var tilesetImage = 'tiles.png';
    var tilesetColumns = 0;
    var tilesetTileSize = 16;
    // Extrai dimensões e imagem do primeiro tileset.
    final tilesets = json['tilesets'];
    if (tilesets is List && tilesets.isNotEmpty && tilesets.first is Map) {
      final tileset = Map<String, dynamic>.from(tilesets.first as Map);
      tileCount = (tileset['tilecount'] as num?)?.toInt() ?? 0;
      final image = tileset['image']?.toString();
      if (image != null && image.isNotEmpty) tilesetImage = image;
      tilesetColumns = (tileset['columns'] as num?)?.toInt() ?? 0;
      tilesetTileSize =
          (tileset['tilewidth'] as num?)?.toInt() ?? tilesetTileSize;
    }

    final layers = json['layers'];
    if (layers is! List) throw DataException('Mapa "$id": camadas ausentes');

    List<int>? ground;
    List<int>? collision;
    List<int>? above;
    List<int>? shadow;
    List<Map<String, dynamic>> objects = const [];

    for (final rawLayer in layers) {
      if (rawLayer is! Map) continue;
      final layer = Map<String, dynamic>.from(rawLayer);
      final name = layer['name']?.toString() ?? '';
      switch (name) {
        case 'ground':
          ground = _data(layer, 'Mapa "$id".ground', expected);
        case 'collision':
          collision = _data(layer, 'Mapa "$id".collision', expected);
        case 'above':
          above = _data(layer, 'Mapa "$id".above', expected);
        case 'shadow':
          shadow = _data(layer, 'Mapa "$id".shadow', expected);
        case 'objects':
          final rawObjects = layer['objects'];
          if (rawObjects is List) {
            objects = [
              for (final o in rawObjects)
                if (o is Map) Map<String, dynamic>.from(o)
            ];
          }
      }
    }

    if (ground == null) {
      throw DataException('Mapa "$id": camada ground ausente');
    }
    if (collision == null) {
      throw DataException('Mapa "$id": camada collision ausente');
    }
    above ??= List<int>.filled(expected, -1);
    shadow ??= List<int>.filled(expected, -1);

    // Valida índices de tiles contra o tamanho do tileset.
    for (var i = 0; i < expected; i++) {
      final tile = ground[i];
      if (tile < 0 || (tileCount > 0 && tile >= tileCount)) {
        throw DataException(
            'Mapa "$id": tile $tile fora do tileset (0..${tileCount - 1}) em $i');
      }
      if (collision[i] != 0 && collision[i] != 1) {
        throw DataException('Mapa "$id": collision[$i] deve ser 0 ou 1');
      }
      final a = above[i];
      if (a >= 0 && tileCount > 0 && a >= tileCount) {
        throw DataException('Mapa "$id": tile above $a fora do tileset');
      }
      final sh = shadow[i];
      if (sh >= 0 && tileCount > 0 && sh >= tileCount) {
        throw DataException('Mapa "$id": tile shadow $sh fora do tileset');
      }
    }

    final mapProps = _props(json['properties']);
    final warps = <Warp>[];
    final npcs = <NpcDef>[];
    final signs = <String, String>{};
    final signScripts = <String, String>{};
    final signTextIds = <String, String>{};
    final items = <MapItemDef>[];
    final triggers = <TriggerDef>[];

    // Converte objetos do Tiled em entidades do jogo.
    for (final o in objects) {
      final type = o['type']?.toString() ?? '';
      final props = _props(o['properties']);
      final ox = (o['x'] as num?)?.toInt() ?? 0;
      final oy = (o['y'] as num?)?.toInt() ?? 0;
      final name = o['name']?.toString() ?? '';
      if (ox < 0 || oy < 0 || ox >= width || oy >= height) {
        throw DataException(
            'Mapa "$id": objeto "$name" fora dos limites ($ox,$oy)');
      }

      switch (type) {
        case 'warp':
          final toMap = props['toMap']?.toString() ?? '';
          if (toMap.isEmpty) {
            throw DataException('Mapa "$id": warp "$name" sem toMap');
          }
          warps.add(Warp(
            ox,
            oy,
            toMap,
            (props['toX'] as num?)?.toInt() ?? 0,
            (props['toY'] as num?)?.toInt() ?? 0,
            DirX.fromName(props['toDir']?.toString()),
            requires: props['requires']?.toString(),
            requiresItem: props['requiresItem']?.toString(),
            blockedText: props['blockedText']?.toString(),
          ));
        case 'npc':
          final npcId = props['id']?.toString().isNotEmpty == true
              ? props['id'].toString()
              : name;
          if (npcId.isEmpty) {
            throw DataException('Mapa "$id": NPC sem id em ($ox,$oy)');
          }
          npcs.add(NpcDef(
            id: npcId,
            x: ox,
            y: oy,
            dir: DirX.fromName(props['dir']?.toString()),
            sprite: props['sprite']?.toString() ?? 'villager',
            role: NpcRoleX.fromName(props['role']?.toString()),
            name: props['displayName']?.toString() ?? '',
            lines: _stringList(props['lines']),
            afterLines: _stringList(props['afterLines']),
            sight: (props['sight'] as num?)?.toInt() ?? 0,
            script: props['script']?.toString(),
            trainerId: props['trainer']?.toString(),
            starterIndex: (props['starterIndex'] as num?)?.toInt(),
            properties: props,
          ));
        case 'sign':
          final text = props['text']?.toString() ?? '';
          final script = props['script']?.toString();
          final textId = props['textId']?.toString();
          if (text.isNotEmpty) signs['$ox,$oy'] = text;
          if (script != null && script.isNotEmpty) {
            signScripts['$ox,$oy'] = script;
          }
          if (textId != null && textId.isNotEmpty) {
            signTextIds['$ox,$oy'] = textId;
          }
        case 'item':
          final itemId = props['itemId']?.toString() ?? '';
          if (itemId.isEmpty) {
            throw DataException('Mapa "$id": item em ($ox,$oy) sem itemId');
          }
          items.add(MapItemDef(
            x: ox,
            y: oy,
            itemId: itemId,
            count: (props['count'] as num?)?.toInt() ?? 1,
            flag: props['flag']?.toString(),
            script: props['script']?.toString(),
            hidden: props['hidden'] == true,
          ));
        case 'trigger':
          final script = props['script']?.toString() ?? '';
          if (script.isEmpty) {
            throw DataException('Mapa "$id": trigger em ($ox,$oy) sem script');
          }
          triggers.add(TriggerDef(
            x: ox,
            y: oy,
            width: (o['width'] as num?)?.toInt() ?? 1,
            height: (o['height'] as num?)?.toInt() ?? 1,
            script: script,
            onceFlag: props['onceFlag']?.toString(),
            visual: props['visual']?.toString(),
          ));
      }
    }

    final wildPool = _stringList(mapProps['wildPool']);
    final bgm = mapProps['bgm']?.toString() ?? 'bgm_world';

    return MapDef(
      id: id,
      name: json['name']?.toString() ?? id,
      width: width,
      height: height,
      tileCount: tileCount,
      tilesetImage: tilesetImage,
      tilesetColumns: tilesetColumns,
      tilesetTileSize: tilesetTileSize,
      ground: ground,
      collision: collision,
      above: above,
      shadow: shadow,
      warps: warps,
      npcs: npcs,
      signs: signs,
      signScripts: signScripts,
      signTextIds: signTextIds,
      items: items,
      triggers: triggers,
      wildPool: wildPool,
      wildMin: (mapProps['wildMin'] as num?)?.toInt() ?? 3,
      wildMax: (mapProps['wildMax'] as num?)?.toInt() ?? 5,
      encounterRate: (mapProps['encounterRate'] as num?)?.toInt() ?? 0,
      encounterId: mapProps['encounterId']?.toString(),
      caveEncounterId: mapProps['caveEncounterId']?.toString(),
      surfEncounterId: mapProps['surfEncounterId']?.toString(),
      fishingEncounterId: mapProps['fishingEncounterId']?.toString(),
      bgm: bgm,
      battleBg: mapProps['battleBg']?.toString() ?? 'grass',
      properties: mapProps,
    );
  }

  // Aceita listas JSON ou texto separado por vírgulas.
  List<String> _stringList(Object? raw) {
    if (raw is List) return [for (final v in raw) v.toString()];
    if (raw is String && raw.isNotEmpty) {
      return [
        for (final v in raw.split(','))
          if (v.trim().isNotEmpty) v.trim()
      ];
    }
    return const [];
  }
}
