import 'analytics_io.dart' if (dart.library.js_interop) 'analytics_web.dart' as impl;

/// Usage statistics for the website (Google Analytics 4, loaded in
/// web/index.html). Never sends names, saved places or coordinates — only
/// which station/place was opened and what was searched. No-op in the apps.
abstract final class Analytics {
  static void _log(String name, [Map<String, Object?> params = const {}]) => impl.logEvent(name, params);

  static void screen(String name) => _log('page_view', {'page_title': name, 'page_path': '/$name'});
  static void search(String term) {
    final q = term.trim();
    if (q.isNotEmpty) _log('search', {'search_term': q});
  }
  static void station(String id) => _log('view_station', {'station_id': id});
  static void place(String id, String stationId) => _log('view_place', {'place_id': id, 'station_id': stationId});
  static void planTrip(String stationId) => _log('plan_trip', {'station_id': stationId});
  static void report(String kind, String id) => _log('report_mistake', {'item_type': kind, 'item_id': id});
  static void location(String result) => _log('location_permission', {'result': result});
}
