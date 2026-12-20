import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import '../design/tokens.dart';

class GeoPoint {
  const GeoPoint(this.lat, this.lng);
  final double lat;
  final double lng;

  double metersTo(GeoPoint o) {
    const r = 6371000.0;
    final p1 = lat * math.pi / 180;
    final p2 = o.lat * math.pi / 180;
    final dp = (o.lat - lat) * math.pi / 180;
    final dl = (o.lng - lng) * math.pi / 180;
    final a = math.sin(dp / 2) * math.sin(dp / 2) + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) * math.sin(dl / 2);
    return 2 * r * math.asin(math.min(1, math.sqrt(a)));
  }

  Map<String, double> toJson() => {'lat': lat, 'lng': lng};
}

/// Walking estimate: straight line × street factor, 80 m per minute.
abstract final class Walk {
  static const streetFactor = 1.25;
  static const metersPerMinute = 80.0;

  static int meters(GeoPoint a, GeoPoint b) => (a.metersTo(b) * streetFactor).round();
  static int minutes(int meters) => math.max(1, (meters / metersPerMinute).round());
}

/// Beta scope: the app only shows these lines (and their stations, exits and
/// places). Interchange stations keep only the in-scope lines. Add a line id
/// here once its exits and places are verified.
abstract final class LaunchScope {
  static const lineIds = {'blue', 'red'};
}

class MetroLine {
  MetroLine({required this.id, required this.nameAr, required this.nameEn, required this.stationIds, required this.path});
  final String id;
  final String nameAr;
  final String nameEn;
  final List<String> stationIds;
  final List<GeoPoint> path;

  LineColor get color => LineColor.fromId(id);
  String name(bool ar) => color.name(ar);

  factory MetroLine.fromJson(Map<String, dynamic> j) => MetroLine(
        id: j['id'] as String,
        nameAr: j['nameAr'] as String,
        nameEn: (j['nameEn'] ?? j['nameAr']) as String,
        stationIds: List<String>.from(j['stationIds'] as List),
        path: [
          for (final p in (j['path'] as List? ?? const []))
            GeoPoint((p['latitude'] as num).toDouble(), (p['longitude'] as num).toDouble()),
        ],
      );
}

class Station {
  Station({required this.id, required this.nameAr, required this.nameEn, required this.lineIds, required this.point});
  final String id;
  final String nameAr;
  final String nameEn;
  final List<String> lineIds;
  final GeoPoint point;

  String name(bool ar) => ar ? nameAr : nameEn;
  bool get isInterchange => lineIds.length > 1;
  List<LineColor> get colors => [for (final l in lineIds) LineColor.fromId(l)];

  factory Station.fromJson(Map<String, dynamic> j) => Station(
        id: j['id'] as String,
        nameAr: j['nameAr'] as String,
        nameEn: j['nameEn'] as String,
        lineIds: List<String>.from(j['lineIds'] as List),
        point: GeoPoint((j['latitude'] as num).toDouble(), (j['longitude'] as num).toDouble()),
      );
}

class StationExit {
  StationExit({
    required this.stationId,
    required this.number,
    required this.directionAr,
    required this.directionEn,
    required this.landmarkAr,
    required this.landmarkEn,
    required this.verified,
    this.verifiedAt,
  });
  final String stationId;
  final String number;
  final String directionAr;
  final String directionEn;
  final String landmarkAr;
  final String landmarkEn;
  final bool verified;
  final DateTime? verifiedAt;

  String direction(bool ar) => ar ? directionAr : directionEn;
  String landmark(bool ar) => ar ? landmarkAr : landmarkEn;

  factory StationExit.fromJson(Map<String, dynamic> j) => StationExit(
        stationId: j['stationId'] as String,
        number: '${j['exitNumber']}',
        directionAr: (j['directionAr'] ?? '') as String,
        directionEn: (j['directionEn'] ?? j['directionAr'] ?? '') as String,
        landmarkAr: (j['nearbyLandmarkAr'] ?? '') as String,
        landmarkEn: (j['nearbyLandmarkEn'] ?? j['nearbyLandmarkAr'] ?? '') as String,
        verified: j['verificationStatus'] == 'verified',
        verifiedAt: DateTime.tryParse('${j['verifiedAt'] ?? ''}'),
      );
}

enum PlaceCategory {
  cafe('cafe'),
  restaurant('restaurant'),
  dessert('dessert'),
  park('park'),
  pharmacy('pharmacy'),
  health('health'),
  grocery('grocery'),
  shopping('shopping'),
  gym('gym');

  const PlaceCategory(this.key);
  final String key;

  static PlaceCategory parse(String v) =>
      PlaceCategory.values.firstWhere((c) => c.key == v, orElse: () => PlaceCategory.shopping);
}

class Place {
  Place({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.stationId,
    required this.relation,
    required this.point,
    this.exit,
    this.noteAr,
    this.noteEn,
    this.tags = const [],
    this.editorial = false,
    this.mapsUrl,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final PlaceCategory category;
  final String stationId;
  final String relation; // nearby | directlyConnected | insideStation
  final GeoPoint point;
  final String? exit;
  final String? noteAr;
  final String? noteEn;
  final List<String> tags;
  final bool editorial;
  final String? mapsUrl;

  String name(bool ar) => ar ? nameAr : nameEn;
  /// No fallback across languages: an English UI never shows the Arabic note.
  String? note(bool ar) => ar ? noteAr : noteEn;
  bool get insideStation => relation == 'insideStation' || relation == 'directlyConnected';

  factory Place.fromJson(Map<String, dynamic> j) => Place(
        id: j['id'] as String,
        nameAr: j['nameAr'] as String,
        nameEn: j['nameEn'] as String,
        category: PlaceCategory.parse(j['category'] as String),
        stationId: j['stationId'] as String,
        relation: (j['relation'] ?? 'nearby') as String,
        point: GeoPoint((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble()),
        exit: j['exit'] as String?,
        noteAr: j['noteAr'] as String?,
        noteEn: j['noteEn'] as String?,
        tags: List<String>.from(j['tags'] as List? ?? const []),
        editorial: j['editorial'] == true,
        mapsUrl: j['maps'] as String?,
      );
}

/// A place with its walk from its station.
class PlaceAccess {
  PlaceAccess(this.place, this.station, this.meters) : minutes = place.insideStation ? 1 : Walk.minutes(meters);
  final Place place;
  final Station station;
  final int meters;
  final int minutes;
}

class Ride {
  Ride({required this.line, required this.from, required this.to, required this.stops, required this.toward});
  final MetroLine line;
  final Station from;
  final Station to;
  final int stops;
  final Station toward;
}

class Catalog {
  Catalog._(this.lines, this.stations, this.exits, this.places, this.attribution) {
    for (final s in stations) {
      _stationById[s.id] = s;
    }
    for (final l in lines) {
      _lineById[l.id] = l;
    }
    for (final p in places) {
      final s = _stationById[p.stationId];
      if (s == null) continue;
      final a = PlaceAccess(p, s, Walk.meters(s.point, p.point));
      _access[p.id] = a;
      (_byStation[s.id] ??= []).add(a);
    }
    for (final list in _byStation.values) {
      list.sort((a, b) => a.minutes.compareTo(b.minutes));
    }
  }

  final List<MetroLine> lines;
  final List<Station> stations;
  final List<StationExit> exits;
  final List<Place> places;
  final List<String> attribution;

  final _stationById = <String, Station>{};
  final _lineById = <String, MetroLine>{};
  final _access = <String, PlaceAccess>{};
  final _byStation = <String, List<PlaceAccess>>{};

  Station? station(String id) => _stationById[id];
  MetroLine? line(String id) => _lineById[id];
  PlaceAccess? access(String placeId) => _access[placeId];
  Iterable<PlaceAccess> get allAccess => _access.values;
  List<PlaceAccess> placesAt(String stationId) => _byStation[stationId] ?? const [];
  List<MetroLine> linesFor(Station s) => [for (final id in s.lineIds) if (_lineById[id] != null) _lineById[id]!];
  /// Every station on the given lines (for drawing nearby stops).
  List<Station> stopsOn(List<MetroLine> ls) => [
        for (final l in ls)
          for (final id in l.stationIds)
            if (_stationById[id] != null) _stationById[id]!,
      ];
  List<StationExit> exitsFor(String stationId) =>
      exits.where((e) => e.stationId == stationId).toList()..sort((a, b) => a.number.compareTo(b.number));
  StationExit? exit(String stationId, String? number) {
    if (number == null) return null;
    for (final e in exits) {
      if (e.stationId == stationId && e.number == number) return e;
    }
    return null;
  }

  Station nearestStation(GeoPoint p) {
    var best = stations.first;
    var bestD = double.infinity;
    for (final s in stations) {
      final d = s.point.metersTo(p);
      if (d < bestD) {
        bestD = d;
        best = s;
      }
    }
    return best;
  }

  /// Both terminals of a line as seen from a station (skips the station itself).
  List<Station> terminalsFrom(Station s, MetroLine l) {
    final first = station(l.stationIds.first);
    final last = station(l.stationIds.last);
    return [
      if (last != null && last.id != s.id) last,
      if (first != null && first.id != s.id) first,
    ];
  }

  /// Fewest stops with a 4-stop penalty per change (Dijkstra on station×line).
  List<Ride> route(Station from, Station to) {
    if (from.id == to.id) return const [];
    const transferCost = 4;
    final dist = <String, int>{};
    final prev = <String, String>{};
    final queue = SplayTreeSet<(int, String)>((a, b) {
      final c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.compareTo(b.$2);
    });
    String key(String st, String ln) => '$st|$ln';
    for (final ln in from.lineIds) {
      dist[key(from.id, ln)] = 0;
      queue.add((0, key(from.id, ln)));
    }
    String? goal;
    while (queue.isNotEmpty) {
      final cur = queue.first;
      queue.remove(cur);
      final parts = cur.$2.split('|');
      final st = parts[0];
      final ln = parts[1];
      if (cur.$1 > (dist[cur.$2] ?? 1 << 30)) continue;
      if (st == to.id) {
        goal = cur.$2;
        break;
      }
      final line = _lineById[ln];
      if (line == null) continue;
      final i = line.stationIds.indexOf(st);
      void relax(String next, int cost) {
        final nd = cur.$1 + cost;
        if (nd < (dist[next] ?? 1 << 30)) {
          dist[next] = nd;
          prev[next] = cur.$2;
          queue.add((nd, next));
        }
      }
      if (i > 0) relax(key(line.stationIds[i - 1], ln), 1);
      if (i >= 0 && i < line.stationIds.length - 1) relax(key(line.stationIds[i + 1], ln), 1);
      for (final other in station(st)?.lineIds ?? const <String>[]) {
        if (other != ln) relax(key(st, other), transferCost);
      }
    }
    if (goal == null) return const [];

    final path = <String>[goal];
    while (prev[path.last] != null) {
      path.add(prev[path.last]!);
    }
    final states = path.reversed.map((k) => k.split('|')).toList();
    final rides = <Ride>[];
    var startIdx = 0;
    for (var i = 1; i <= states.length; i++) {
      final changed = i == states.length || states[i][1] != states[startIdx][1];
      if (!changed) continue;
      final segFrom = station(states[startIdx][0])!;
      final segTo = station(states[i - 1][0])!;
      final l = _lineById[states[startIdx][1]]!;
      if (segFrom.id != segTo.id) {
        final a = l.stationIds.indexOf(segFrom.id);
        final b = l.stationIds.indexOf(segTo.id);
        final towardId = b > a ? l.stationIds.last : l.stationIds.first;
        rides.add(Ride(line: l, from: segFrom, to: segTo, stops: (b - a).abs(), toward: station(towardId)!));
      }
      startIdx = i;
    }
    return rides;
  }

  static Future<Catalog> load() async {
    final metro = json.decode(await rootBundle.loadString('assets/data/metro_catalog.json')) as Map<String, dynamic>;
    final placesRaw = json.decode(await rootBundle.loadString('assets/data/places.json')) as Map<String, dynamic>;
    final attribution = (metro['attribution'] as Map<String, dynamic>? ?? const {}).values.map((v) => '$v').toList();

    // Keep only in-scope lines; a station stays if it is on one of them.
    final lines = [
      for (final l in metro['lines'] as List)
        if (LaunchScope.lineIds.contains((l as Map<String, dynamic>)['id'])) MetroLine.fromJson(l),
    ];
    final stations = <Station>[];
    for (final raw in metro['stations'] as List) {
      final j = Map<String, dynamic>.of(raw as Map<String, dynamic>);
      final ids = [for (final id in j['lineIds'] as List) if (LaunchScope.lineIds.contains(id)) id];
      if (ids.isEmpty) continue;
      j['lineIds'] = ids;
      stations.add(Station.fromJson(j));
    }
    final kept = {for (final s in stations) s.id};
    return Catalog._(
      lines,
      stations,
      [
        for (final e in metro['exits'] as List? ?? const [])
          if (kept.contains((e as Map<String, dynamic>)['stationId'])) StationExit.fromJson(e),
      ],
      [
        for (final p in placesRaw['places'] as List)
          if (kept.contains((p as Map<String, dynamic>)['stationId'])) Place.fromJson(p),
      ],
      attribution,
    );
  }
}
