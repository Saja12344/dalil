import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'nav.dart';

const browseCategories = [
  PlaceCategory.cafe,
  PlaceCategory.restaurant,
  PlaceCategory.grocery,
  PlaceCategory.pharmacy,
  PlaceCategory.health,
  PlaceCategory.shopping,
  PlaceCategory.gym,
  PlaceCategory.park,
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final station = state.nearestStation;
    final nearby = state.catalog.placesAt(station.id).take(5).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.xs, DSpace.md, DSpace.xxl),
        children: [
          _Header(state: state),
          const SizedBox(height: DSpace.md),
          _SearchBar(onTap: () => Nav.search(context)),
          const SizedBox(height: DSpace.sm),
          const _QuickDestinations(),
          const SizedBox(height: DSpace.lg),
          Reveal(child: _NearestStation(station: station)),
          const SizedBox(height: DSpace.xl),
          SectionHeader(t('home.browse')),
          const _CategoryGrid(),
          const SizedBox(height: DSpace.xl),
          SectionHeader(
            t('home.nearby'),
            action: nearby.isEmpty ? null : t('home.seeAll'),
            onAction: () => Nav.station(context, station, tab: 2),
          ),
          if (nearby.isEmpty) Note(t('home.empty')),
          for (var i = 0; i < nearby.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: DSpace.xs),
              child: Reveal(
                index: i,
                child: PlaceRow(nearby[i], showStation: false, onTap: () => Nav.place(context, nearby[i].place.id)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final approximate = !state.hasLiveLocation;
    return SizedBox(
      height: DSize.touch,
      child: Row(
        children: [
          // The website shows the brand in its top bar already.
          if (!kIsWeb) ...[
            const DalilMark(size: 30),
            const SizedBox(width: DSpace.xs),
            Text(t('brand'), style: DType.title.copyWith(color: DColors.text)),
          ],
          const Spacer(),
          if (approximate)
            DChip(
              label: t('home.enableLocation'),
              icon: Icons.near_me_outlined,
              onTap: state.openLocationFix,
            ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: t('search.hint'),
      child: Container(
        height: DSize.field,
        padding: const EdgeInsets.symmetric(horizontal: DSpace.md),
        decoration: BoxDecoration(color: DColors.surfaceHigh, borderRadius: BorderRadius.circular(DRadius.pill)),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: DColors.text, size: 24),
            const SizedBox(width: DSpace.sm),
            Text(t('search.hint'), style: DType.headline.copyWith(color: DColors.textMuted, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _QuickDestinations extends StatelessWidget {
  const _QuickDestinations();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    Widget slot(SavedKind kind, IconData icon, String addKey) {
      final loc = state.slot(kind);
      return DChip(
        label: loc == null ? t(addKey) : t.savedTitle(loc),
        icon: icon,
        onTap: () => loc == null
            ? Nav.pick(context, kind)
            : Nav.trip(context, TripTarget.saved(state.catalog, loc, t.savedTitle(loc))),
      );
    }

    return SizedBox(
      height: DSize.chip,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          slot(SavedKind.home, Icons.home_outlined, 'saved.addHome'),
          const SizedBox(width: DSpace.xs),
          slot(SavedKind.work, Icons.work_outline_rounded, 'saved.addWork'),
          for (final l in state.customLocations) ...[
            const SizedBox(width: DSpace.xs),
            DChip(
              label: t.savedTitle(l),
              icon: Icons.place_outlined,
              onTap: () => Nav.trip(context, TripTarget.saved(state.catalog, l, t.savedTitle(l))),
            ),
          ],
          const SizedBox(width: DSpace.xs),
          DChip(label: t('saved.add'), icon: Icons.add_rounded, onTap: () => Nav.pick(context, SavedKind.custom)),
        ],
      ),
    );
  }
}

/// The hero: poster bands in the station's line colours, big name,
/// your walk, and a paper "departure board" of directions.
class _NearestStation extends StatelessWidget {
  const _NearestStation({required this.station});
  final Station station;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final c = state.catalog;
    final meters = Walk.meters(state.anchor, station.point);
    final lines = c.linesFor(station);

    return Pressable(
      onTap: () => Nav.station(context, station),
      semanticLabel: '${t('home.nearest')}: ${station.name(t.ar)}',
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.lg)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                StationLineArt(
                  key: ValueKey(station.id),
                  station: station,
                  lines: lines,
                  stops: c.stopsOn(lines),
                  height: 150,
                  anchor: const Offset(0.5, 0.6),
                ),
                PositionedDirectional(
                  top: DSpace.md,
                  start: DSpace.md,
                  child: Text(t('home.nearest'), style: DType.label.copyWith(color: DColors.textMuted)),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.xs, DSpace.md, DSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(station.name(t.ar), style: DType.poster.copyWith(color: DColors.text)),
                  const SizedBox(height: DSpace.xs),
                  Row(
                    children: [
                      LineBadges(station.colors),
                      const SizedBox(width: DSpace.sm),
                      Expanded(
                        child: Text(
                          t.walk(Walk.minutes(meters), meters),
                          style: DType.label.copyWith(color: DColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                  if (!state.hasLiveLocation) ...[
                    const SizedBox(height: DSpace.xxs),
                    Text(t('home.approximate'), style: DType.caption.copyWith(color: DColors.textMuted)),
                  ],
                  const SizedBox(height: DSpace.md),
                  Paper(
                    padding: const EdgeInsets.symmetric(horizontal: DSpace.md, vertical: DSpace.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t('home.trains'), style: DType.caption.copyWith(color: DColors.paperMuted)),
                        const SizedBox(height: DSpace.xxs),
                        for (final l in lines)
                          for (final terminal in c.terminalsFrom(station, l))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: DSpace.xxs + 2),
                              child: Row(
                                children: [
                                  LineBadge(l.color, size: 24),
                                  const SizedBox(width: DSpace.sm),
                                  Expanded(
                                    child: Text(
                                      t.toward(terminal.name(t.ar)),
                                      style: DType.headline.copyWith(color: DColors.paperInk, fontSize: 17),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid();

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: DSpace.xs,
      crossAxisSpacing: DSpace.xs,
      childAspectRatio: 0.95,
      children: [
        for (final c in browseCategories)
          Pressable(
            onTap: () => Nav.browse(context, c),
            semanticLabel: t.categoryPlural(c),
            child: Container(
              decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
              padding: const EdgeInsets.all(DSpace.xs),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(categoryIcon(c), color: DColors.text, size: 28),
                  const SizedBox(height: DSpace.xs),
                  Text(
                    t.categoryPlural(c),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DType.label.copyWith(color: DColors.text, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
