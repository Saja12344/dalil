import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../l10n.dart';
import 'models.dart';
import 'ratings.dart';
import 'store.dart';

/// Feeds the three Android home-screen widgets (nearest station, discover,
/// top rated). Text is prepared here so it follows the app language.
/// Widgets refresh whenever the app updates location, language or ratings.
abstract final class WidgetSync {
  static const _providers = ['NearestWidget', 'DiscoverWidget', 'TopRatedWidget'];
  static final _random = math.Random();
  static String? _discoverId;
  static String _lastSignature = '';

  static void attach(AppState state) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    state.addListener(() => push(state));
    push(state);
  }

  static Future<void> push(AppState s) async {
    final t = T(s.isAr);
    final station = s.nearestStation;
    final signature = '${s.language}|${station.id}|${(Walk.meters(s.anchor, station.point) / 50).round()}|${s.ratings.available}|${s.ratings.version}|${s.locationState}';
    if (signature == _lastSignature) return;
    _lastSignature = signature;

    try {
      // Nearest station
      final meters = Walk.meters(s.anchor, station.point);
      await _save('nearest', t('widget.nearest'), station.name(t.ar),
          '${station.colors.map((c) => c.name(t.ar)).join(' · ')}  ·  ${t.walk(Walk.minutes(meters), meters)}');

      // Discover: a random place you can reach in ≤ 10 minutes from a station
      final pool = s.catalog.allAccess.where((a) => a.minutes <= 10).toList();
      if (pool.isNotEmpty) {
        _discoverId ??= pool[_random.nextInt(pool.length)].place.id;
        final a = s.catalog.access(_discoverId!) ?? pool.first;
        await _save('discover', t('widget.discover'), a.place.name(t.ar),
            '${t.category(a.place.category)} · ${t.nearStation(a.station.name(t.ar))} · ${t.min(a.minutes)}');
      }

      // Top rated (shared user ratings)
      final rated = s.catalog.allAccess
          .where((a) => Ratings.ratable(a.place.category) && s.ratings.count(a.place.id) > 0)
          .toList()
        ..sort((a, b) => s.ratings.score(b.place.id).compareTo(s.ratings.score(a.place.id)));
      if (rated.isEmpty) {
        await _save('top', t('widget.top'), t('widget.topEmpty'), t('widget.topEmptySub'));
      } else {
        final a = rated.first;
        await _save('top', t('widget.top'), a.place.name(t.ar),
            '★ ${t.rating(s.ratings.average(a.place.id)!)} · ${t.nearStation(a.station.name(t.ar))}');
      }

      for (final p in _providers) {
        await HomeWidget.updateWidget(qualifiedAndroidName: 'sa.nazlah.nazlah.$p');
      }
    } catch (e) {
      debugPrint('Widget sync failed: $e');
    }
  }

  static Future<void> _save(String key, String label, String title, String sub) async {
    await HomeWidget.saveWidgetData<String>('${key}_label', label);
    await HomeWidget.saveWidgetData<String>('${key}_title', title);
    await HomeWidget.saveWidgetData<String>('${key}_sub', sub);
  }
}
