import 'package:flutter/material.dart';

import '../data/analytics/analytics.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'nav.dart';

/// Full-screen search with the keyboard up. Stations first, then places.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[ً-ْ]'), '')
      .trim();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final q = _norm(_q);
    final stations = q.isEmpty
        ? <Station>[]
        : state.catalog.stations.where((s) => _norm(s.nameAr).contains(q) || _norm(s.nameEn).contains(q)).take(6).toList();
    final places = q.isEmpty
        ? <PlaceAccess>[]
        : (state.catalog.allAccess
              .where((a) => _norm(a.place.nameAr).contains(q) || _norm(a.place.nameEn).contains(q))
              .toList()
            ..sort((a, b) => a.minutes.compareTo(b.minutes)))
            .take(30)
            .toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(DSpace.xs, DSpace.xs, DSpace.md, DSpace.xs),
              child: Row(
                children: [
                  const BackButton(color: DColors.text),
                  Expanded(
                    child: Container(
                      height: DSize.field,
                      padding: const EdgeInsets.symmetric(horizontal: DSpace.md),
                      decoration: BoxDecoration(color: DColors.surfaceHigh, borderRadius: BorderRadius.circular(DRadius.pill)),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded, color: DColors.text),
                          const SizedBox(width: DSpace.xs),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              autofocus: true,
                              textInputAction: TextInputAction.search,
                              style: DType.headline.copyWith(color: DColors.text, fontWeight: FontWeight.w500),
                              decoration: InputDecoration.collapsed(
                                hintText: t('search.hint'),
                                hintStyle: DType.headline.copyWith(color: DColors.textMuted, fontWeight: FontWeight.w500),
                              ),
                              onChanged: (v) => setState(() => _q = v),
                            ),
                          ),
                          if (_q.isNotEmpty)
                            IconButton(
                              tooltip: t('common.cancel'),
                              icon: const Icon(Icons.close_rounded, color: DColors.textMuted),
                              onPressed: () {
                                _controller.clear();
                                setState(() => _q = '');
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.sm, DSpace.md, DSpace.xxl),
                children: [
                  if (q.isEmpty) Note(t('search.start'), icon: Icons.search_rounded),
                  if (q.isNotEmpty && stations.isEmpty && places.isEmpty) Note(t('search.empty')),
                  if (stations.isNotEmpty) ...[
                    SectionHeader(t('search.stations')),
                    for (final s in stations)
                      Padding(
                        padding: const EdgeInsets.only(bottom: DSpace.xs),
                        child: Pressable(
                          onTap: () {
                            Analytics.search(_q);
                            Nav.station(context, s);
                          },
                          semanticLabel: s.name(t.ar),
                          child: Container(
                            height: 64,
                            padding: const EdgeInsets.symmetric(horizontal: DSpace.sm),
                            decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
                            child: Row(
                              children: [
                                LineBadges(s.colors),
                                const SizedBox(width: DSpace.sm),
                                Expanded(child: Text(s.name(t.ar), style: DType.headline.copyWith(color: DColors.text, fontSize: 17))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: DSpace.md),
                  ],
                  if (places.isNotEmpty) ...[
                    SectionHeader(t('search.places')),
                    for (final a in places)
                      Padding(
                        padding: const EdgeInsets.only(bottom: DSpace.xs),
                        child: PlaceRow(a, onTap: () {
                          Analytics.search(_q);
                          Nav.place(context, a.place.id);
                        }),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
