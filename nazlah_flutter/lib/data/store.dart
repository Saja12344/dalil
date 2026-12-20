import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics/analytics.dart';
import 'models.dart';
import 'ratings.dart';

enum SavedKind { home, work, custom }

class SavedLocation {
  SavedLocation({required this.id, required this.kind, required this.name, required this.point});
  final String id;
  final SavedKind kind;
  final String name;
  final GeoPoint point;

  Map<String, dynamic> toJson() => {'id': id, 'kind': kind.name, 'name': name, 'lat': point.lat, 'lng': point.lng};

  factory SavedLocation.fromJson(Map<String, dynamic> j) => SavedLocation(
        id: j['id'] as String,
        kind: SavedKind.values.firstWhere((k) => k.name == j['kind'], orElse: () => SavedKind.custom),
        name: (j['name'] ?? '') as String,
        point: GeoPoint((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble()),
      );
}

/// unknown: not asked yet · off: location services disabled ·
/// denied / blocked: permission refused (blocked = only fixable in Settings) ·
/// live: we have a real position.
enum LocationState { unknown, off, denied, blocked, live }

/// App-wide state. Everything is stored on the device only.
class AppState extends ChangeNotifier {
  AppState(this.catalog, this._prefs) : ratings = Ratings(_prefs) {
    language = _prefs.getString('language') ?? 'ar';
    onboarded = _prefs.getBool('onboarded') ?? false;
    ratings.addListener(notifyListeners);
    savedPlaceIds = (_prefs.getStringList('savedPlaces') ?? const []).toSet();
    final raw = _prefs.getString('savedLocations');
    if (raw != null) {
      try {
        savedLocations = [
          for (final j in json.decode(raw) as List) SavedLocation.fromJson(j as Map<String, dynamic>),
        ];
      } catch (_) {
        savedLocations = [];
      }
    }
  }

  final Catalog catalog;
  final SharedPreferences _prefs;
  final Ratings ratings;
  late bool onboarded;

  /// Fallback until the user shares location: KAFD area.
  static const fallback = GeoPoint(24.6965, 46.6837);

  late String language;
  late Set<String> savedPlaceIds;
  List<SavedLocation> savedLocations = [];
  GeoPoint anchor = fallback;
  LocationState locationState = LocationState.unknown;

  bool get isAr => language == 'ar';
  bool get hasLiveLocation => locationState == LocationState.live;
  Station get nearestStation => catalog.nearestStation(anchor);

  static Future<AppState> open() async {
    final results = await Future.wait([Catalog.load(), SharedPreferences.getInstance()]);
    return AppState(results[0] as Catalog, results[1] as SharedPreferences);
  }

  Future<void> finishOnboarding() async {
    onboarded = true;
    notifyListeners();
    await _prefs.setBool('onboarded', true);
  }

  Future<void> setLanguage(String v) async {
    language = v;
    notifyListeners();
    await _prefs.setString('language', v);
  }

  bool isSaved(String placeId) => savedPlaceIds.contains(placeId);

  Future<void> toggleSaved(String placeId) async {
    if (!savedPlaceIds.add(placeId)) savedPlaceIds.remove(placeId);
    notifyListeners();
    await _prefs.setStringList('savedPlaces', savedPlaceIds.toList());
  }

  SavedLocation? slot(SavedKind kind) {
    for (final l in savedLocations) {
      if (l.kind == kind) return l;
    }
    return null;
  }

  List<SavedLocation> get customLocations => savedLocations.where((l) => l.kind == SavedKind.custom).toList();

  Future<void> saveLocation(SavedKind kind, GeoPoint point, {String name = '', String? replaceId}) async {
    savedLocations = [
      for (final l in savedLocations)
        if (l.id != replaceId && (kind == SavedKind.custom || l.kind != kind)) l,
      SavedLocation(
        id: replaceId ?? '${kind.name}-${DateTime.now().millisecondsSinceEpoch}',
        kind: kind,
        name: name,
        point: point,
      ),
    ];
    notifyListeners();
    await _persistLocations();
  }

  Future<void> removeLocation(String id) async {
    savedLocations = savedLocations.where((l) => l.id != id).toList();
    notifyListeners();
    await _persistLocations();
  }

  Future<void> _persistLocations() =>
      _prefs.setString('savedLocations', json.encode([for (final l in savedLocations) l.toJson()]));

  /// Reads the location. With [ask] the system permission prompt may show;
  /// without it (e.g. returning from Settings) nothing is prompted.
  Future<void> refreshLocation({bool ask = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _setLocation(LocationState.off);
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && ask) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _setLocation(LocationState.blocked);
        return;
      }
      if (permission == LocationPermission.denied) {
        _setLocation(LocationState.denied);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 10)),
      );
      updatePosition(GeoPoint(pos.latitude, pos.longitude));
    } catch (_) {
      if (locationState != LocationState.live) _setLocation(LocationState.denied);
    }
  }

  void updatePosition(GeoPoint p) {
    if (locationState != LocationState.live) Analytics.location('granted');
    anchor = p;
    locationState = LocationState.live;
    notifyListeners();
  }

  /// Sends the user where they can turn location on.
  Future<void> openLocationFix() async {
    // Browsers have no settings page to open: ask again instead.
    if (kIsWeb) return refreshLocation();
    switch (locationState) {
      case LocationState.off:
        await Geolocator.openLocationSettings();
      case LocationState.blocked:
        await Geolocator.openAppSettings();
      default:
        await refreshLocation();
    }
  }

  void _setLocation(LocationState s) {
    if (s != locationState) Analytics.location(s.name);
    locationState = s;
    notifyListeners();
  }
}

/// Makes [AppState] available to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
