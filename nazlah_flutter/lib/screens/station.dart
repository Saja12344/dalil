import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/report.dart';
import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'nav.dart';

class StationScreen extends StatefulWidget {
  const StationScreen({super.key, required this.station, this.initialTab = 0});
  final Station station;
  final int initialTab;

  @override
  State<StationScreen> createState() => _StationScreenState();
}

class _StationScreenState extends State<StationScreen> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final s = widget.station;
    final tabs = [t('station.directions'), t('station.exits'), t('station.nearby')];

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: DSpace.xxl),
        children: [
          StationLineArt(
            station: s,
            lines: state.catalog.linesFor(s),
            stops: state.catalog.stopsOn(state.catalog.linesFor(s)),
            height: 180,
            spanMeters: 4200,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.sm, DSpace.md, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(s.name(t.ar), style: DType.poster.copyWith(color: DColors.text))),
                const SizedBox(height: DSpace.xs),
                Row(
                  children: [
                    LineBadges(s.colors),
                    const SizedBox(width: DSpace.sm),
                    Text(
                      s.isInterchange ? t('station.interchange') : s.colors.first.name(t.ar),
                      style: DType.label.copyWith(color: DColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: DSpace.lg),
                SizedBox(
                  height: DSize.chip,
                  child: Row(
                    children: [
                      for (var i = 0; i < tabs.length; i++) ...[
                        DChip(label: tabs[i], selected: i == _tab, onTap: () => setState(() => _tab = i)),
                        const SizedBox(width: DSpace.xs),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: DSpace.md),
                AnimatedSwitcher(
                  duration: DMotion.of(context, DMotion.base),
                  switchInCurve: DMotion.curve,
                  child: KeyedSubtree(
                    key: ValueKey(_tab),
                    child: switch (_tab) {
                      0 => _Directions(station: s, catalog: state.catalog),
                      1 => _Exits(station: s, catalog: state.catalog),
                      _ => _Nearby(station: s, catalog: state.catalog),
                    },
                  ),
                ),
                const SizedBox(height: DSpace.lg),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: GhostButton(
                    label: t('report.button'),
                    icon: Icons.flag_outlined,
                    onTap: () => Report.send(ar: t.ar, kind: t('report.station'), id: s.id, name: s.name(t.ar)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Directions extends StatelessWidget {
  const _Directions({required this.station, required this.catalog});
  final Station station;
  final Catalog catalog;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final l in catalog.linesFor(station)) ...[
          Paper(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LineBadge(l.color),
                    const SizedBox(width: DSpace.xs),
                    Text(l.name(t.ar), style: DType.headline.copyWith(color: DColors.paperInk)),
                  ],
                ),
                const SizedBox(height: DSpace.xs),
                for (final terminal in catalog.terminalsFrom(station, l)) ...[
                  const Divider(color: DColors.paperRule, height: DSpace.md),
                  Row(
                    children: [
                      const Icon(Icons.arrow_forward_rounded, size: 20, color: DColors.paperMuted),
                      const SizedBox(width: DSpace.xs),
                      Expanded(child: Text(t.toward(terminal.name(t.ar)), style: DType.title.copyWith(color: DColors.paperInk, fontSize: 21))),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: DSpace.sm),
        ],
        Note(t('station.hoursNote'), icon: Icons.schedule_rounded),
      ],
    );
  }
}

class _Exits extends StatelessWidget {
  const _Exits({required this.station, required this.catalog});
  final Station station;
  final Catalog catalog;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final exits = catalog.exitsFor(station.id);
    if (exits.isEmpty) return Note(t('station.exitsEmpty'));
    return Column(
      children: [
        for (final e in exits)
          Padding(
            padding: const EdgeInsets.only(bottom: DSpace.xs),
            child: Container(
              padding: const EdgeInsets.all(DSpace.sm),
              decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: DColors.paper, borderRadius: BorderRadius.circular(DRadius.sm)),
                    child: Text(e.number, style: DType.title.copyWith(color: DColors.paperInk, height: 1)),
                  ),
                  const SizedBox(width: DSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.direction(t.ar), style: DType.headline.copyWith(color: DColors.text, fontSize: 17)),
                        if (e.landmark(t.ar).isNotEmpty)
                          Text(e.landmark(t.ar), style: DType.label.copyWith(color: DColors.textMuted)),
                        const SizedBox(height: DSpace.xxs),
                        Row(
                          children: [
                            Icon(e.verified ? Icons.verified_outlined : Icons.help_outline_rounded, size: 16, color: DColors.textMuted),
                            const SizedBox(width: DSpace.xxs),
                            Flexible(
                              child: Text(
                                e.verified && e.verifiedAt != null
                                    ? '${t('station.exitVerified')} · ${t.verifiedOn(e.verifiedAt!)}'
                                    : t(e.verified ? 'station.exitVerified' : 'station.exitPending'),
                                style: DType.caption.copyWith(color: DColors.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Places around the station, sorted by walk (default) or by user rating.
class _Nearby extends StatefulWidget {
  const _Nearby({required this.station, required this.catalog});
  final Station station;
  final Catalog catalog;

  @override
  State<_Nearby> createState() => _NearbyState();
}

class _NearbyState extends State<_Nearby> {
  bool _byRating = false;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final ratings = AppScope.of(context).ratings;
    final items = [...widget.catalog.placesAt(widget.station.id)];
    if (items.isEmpty) return Note(t('home.empty'));
    final canRate = ratings.available;
    if (canRate && _byRating) {
      // Rated places first (best score), then the rest by walk.
      items.sort((a, b) {
        final ra = ratings.count(a.place.id) > 0, rb = ratings.count(b.place.id) > 0;
        if (ra != rb) return ra ? -1 : 1;
        if (ra) return ratings.score(b.place.id).compareTo(ratings.score(a.place.id));
        return a.minutes.compareTo(b.minutes);
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (canRate) ...[
          Row(
            children: [
              DChip(
                label: t('sort.nearest'),
                icon: Icons.directions_walk_rounded,
                selected: !_byRating,
                onTap: () => setState(() => _byRating = false),
              ),
              const SizedBox(width: DSpace.xs),
              DChip(
                label: t('sort.topRated'),
                icon: Icons.star_outline_rounded,
                selected: _byRating,
                onTap: () => setState(() => _byRating = true),
              ),
            ],
          ),
          const SizedBox(height: DSpace.sm),
        ],
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: DSpace.xs),
            child: PlaceRow(items[i], showStation: false, onTap: () => Nav.place(context, items[i].place.id)),
          ),
      ],
    );
  }
}
