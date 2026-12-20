import 'package:flutter/material.dart';

import '../data/analytics/analytics.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'browse.dart';
import 'location_gate.dart';
import 'map.dart';
import 'place.dart';
import 'search.dart';
import 'station.dart';
import 'trip.dart';

/// Where a trip ends: a place (with its station walk) or a saved location.
class TripTarget {
  TripTarget({required this.title, required this.point, required this.station, required this.walkMeters, this.exit});
  final String title;
  final GeoPoint point;
  final Station station;
  final int walkMeters;
  final StationExit? exit;

  int get walkMinutes => Walk.minutes(walkMeters);

  factory TripTarget.place(Catalog c, PlaceAccess a, bool ar) => TripTarget(
        title: a.place.name(ar),
        point: a.place.point,
        station: a.station,
        walkMeters: a.meters,
        exit: c.exit(a.station.id, a.place.exit),
      );

  factory TripTarget.saved(Catalog c, SavedLocation l, String title) {
    final s = c.nearestStation(l.point);
    return TripTarget(title: title, point: l.point, station: s, walkMeters: Walk.meters(s.point, l.point));
  }
}

abstract final class Nav {
  static Future<T?> _push<T>(BuildContext context, Widget page) =>
      Navigator.of(context, rootNavigator: true).push<T>(MaterialPageRoute(builder: (_) => page));

  static void station(BuildContext context, Station s, {int tab = 0}) {
    Analytics.station(s.id);
    _push(context, StationScreen(station: s, initialTab: tab));
  }

  static void place(BuildContext context, String placeId) {
    Analytics.place(placeId, AppScope.read(context).catalog.access(placeId)?.station.id ?? '');
    _push(context, PlaceScreen(placeId: placeId));
  }

  /// Trips start from where you are, so location must be on first.
  static Future<void> trip(BuildContext context, TripTarget target) async {
    Analytics.planTrip(target.station.id);
    if (!await ensureLiveLocation(context)) return;
    if (context.mounted) await _push(context, TripScreen(target: target));
  }
  static void browse(BuildContext context, PlaceCategory c) => _push(context, BrowseScreen(category: c));
  static void search(BuildContext context) => _push(context, const SearchScreen());

  static void pick(BuildContext context, SavedKind kind, {String? replaceId}) =>
      _push(context, MapScreen(pick: PickRequest(kind: kind, replaceId: replaceId)));
}
