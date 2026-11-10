import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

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

enum LocationState { unknown, approximate, live }

/// App-wide state. Everything is stored on the device only.
class AppState extends ChangeNotifier {
  AppState(this.catalog, this._prefs) {
    language = _prefs.getString('language') ?? 'ar';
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

  /// Fallback until the user shares location: KAFD area.
  static const fallback = GeoPoint(24.6965, 46.6837);

  late String language;
  late Set<String> savedPlaceIds;
  List<SavedLocation> savedLocations = [];
  GeoPoint anchor = fallback;
  LocationState locationState = LocationState.unknown;

  bool get isAr => language == 'ar';
  Station get nearestStation => catalog.nearestStation(anchor);

  static Future<AppState> open() async {
    final results = await Future.wait([Catalog.load(), SharedPreferences.getInstance()]);
    return AppState(results[0] as Catalog, results[1] as SharedPreferences);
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

  /// Asks for location once; keeps the fallback when denied.
  Future<void> refreshLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        locationState = LocationState.approximate;
        notifyListeners();
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        locationState = LocationState.approximate;
        notifyListeners();
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 8)),
      );
      anchor = GeoPoint(pos.latitude, pos.longitude);
      locationState = LocationState.live;
    } catch (_) {
      locationState = LocationState.approximate;
    }
    notifyListeners();
  }
}

/// Makes [AppState] available to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
