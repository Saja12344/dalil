import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';
import 'models.dart';

/// Shared user ratings (1–5 stars) for food places, stored in Firestore:
///   placeRatings/{placeId}            { sum, count, updatedAt }
///   placeRatings/{placeId}/votes/{uid} { stars, at }
/// Users sign in anonymously; nothing personal is stored.
/// When Firebase is not configured the feature hides itself.
class Ratings extends ChangeNotifier {
  Ratings(this._prefs) {
    _readCache();
  }

  final SharedPreferences _prefs;
  final _sum = <String, int>{};
  final _count = <String, int>{};
  final _mine = <String, int>{};
  bool available = false;
  /// Bumps on every change; lets listeners skip work when nothing changed.
  int version = 0;

  void _changed() {
    version++;
    notifyListeners();
  }

  static const _cacheKey = 'ratingsCache';
  static const _mineKey = 'myRatings';

  /// Ratings apply to places you eat or drink at.
  static bool ratable(PlaceCategory c) =>
      c == PlaceCategory.restaurant || c == PlaceCategory.cafe || c == PlaceCategory.dessert;

  int count(String placeId) => _count[placeId] ?? 0;
  double? average(String placeId) {
    final n = count(placeId);
    return n == 0 ? null : (_sum[placeId] ?? 0) / n;
  }

  int? mine(String placeId) => _mine[placeId];

  /// Bayesian score so one 5★ vote doesn't beat fifty 4.6★ votes.
  double score(String placeId) {
    const prior = 3.5;
    const weight = 3;
    return ((_sum[placeId] ?? 0) + prior * weight) / (count(placeId) + weight);
  }

  Future<void> init() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      }
      available = true;
      _changed();
      await refresh();
    } catch (e) {
      debugPrint('Ratings unavailable: $e');
    }
  }

  Future<void> refresh() async {
    if (!available) return;
    try {
      final snap = await FirebaseFirestore.instance.collection('placeRatings').get();
      _sum.clear();
      _count.clear();
      for (final d in snap.docs) {
        _sum[d.id] = (d.data()['sum'] as num?)?.toInt() ?? 0;
        _count[d.id] = (d.data()['count'] as num?)?.toInt() ?? 0;
      }
      _writeCache();
      _changed();
    } catch (e) {
      debugPrint('Ratings refresh failed: $e');
    }
  }

  /// Saves (or changes) the user's rating. Returns false on failure.
  Future<bool> rate(String placeId, int stars) async {
    if (!available || stars < 1 || stars > 5) return false;
    try {
      final auth = FirebaseAuth.instance;
      final uid = auth.currentUser?.uid ?? (await auth.signInAnonymously()).user!.uid;
      final db = FirebaseFirestore.instance;
      final aggRef = db.collection('placeRatings').doc(placeId);
      final voteRef = aggRef.collection('votes').doc(uid);
      late int newSum;
      late int newCount;
      await db.runTransaction((tx) async {
        final agg = await tx.get(aggRef);
        final vote = await tx.get(voteRef);
        final before = (vote.data()?['stars'] as num?)?.toInt();
        final sum = (agg.data()?['sum'] as num?)?.toInt() ?? 0;
        final count = (agg.data()?['count'] as num?)?.toInt() ?? 0;
        newSum = sum - (before ?? 0) + stars;
        newCount = count + (before == null ? 1 : 0);
        tx.set(voteRef, {'stars': stars, 'at': FieldValue.serverTimestamp()});
        tx.set(aggRef, {'sum': newSum, 'count': newCount, 'updatedAt': FieldValue.serverTimestamp()});
      });
      _sum[placeId] = newSum;
      _count[placeId] = newCount;
      _mine[placeId] = stars;
      _writeCache();
      await _prefs.setString(_mineKey, json.encode(_mine));
      _changed();
      return true;
    } catch (e) {
      debugPrint('Rating failed: $e');
      return false;
    }
  }

  void _readCache() {
    try {
      final c = json.decode(_prefs.getString(_cacheKey) ?? '{}') as Map<String, dynamic>;
      c.forEach((id, v) {
        _sum[id] = (v[0] as num).toInt();
        _count[id] = (v[1] as num).toInt();
      });
      final m = json.decode(_prefs.getString(_mineKey) ?? '{}') as Map<String, dynamic>;
      m.forEach((id, v) => _mine[id] = (v as num).toInt());
    } catch (_) {}
  }

  void _writeCache() {
    _prefs.setString(_cacheKey, json.encode({for (final id in _count.keys) id: [_sum[id] ?? 0, _count[id]]}));
  }
}
