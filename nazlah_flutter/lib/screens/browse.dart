import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/ratings.dart';
import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'nav.dart';

enum _Sort { walk, nearMe, rating }

/// Category list. The category is chosen outside; inside you narrow by
/// walk time and station, and sort — filters Dalil's data can actually back.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, required this.category});
  final PlaceCategory category;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  _Sort _sort = _Sort.walk;
  int? _walkLimit;
  bool _myStation = false;

  bool _matches(PlaceCategory c) => switch (widget.category) {
        PlaceCategory.cafe => c == PlaceCategory.cafe,
        PlaceCategory.restaurant => c == PlaceCategory.restaurant || c == PlaceCategory.dessert,
        PlaceCategory.pharmacy => c == PlaceCategory.pharmacy,
        _ => c == widget.category,
      };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final mine = state.nearestStation;

    var items = state.catalog.allAccess.where((a) => _matches(a.place.category)).toList();
    final total = items.length;
    if (_walkLimit != null) items = items.where((a) => a.minutes <= _walkLimit!).toList();
    if (_myStation) items = items.where((a) => a.station.id == mine.id).toList();
    final ratings = state.ratings;
    switch (_sort) {
      case _Sort.walk:
        items.sort((a, b) => a.minutes.compareTo(b.minutes));
      case _Sort.nearMe:
        items.sort((a, b) => a.place.point.metersTo(state.anchor).compareTo(b.place.point.metersTo(state.anchor)));
      case _Sort.rating:
        items.sort((a, b) {
          final ra = ratings.count(a.place.id) > 0, rb = ratings.count(b.place.id) > 0;
          if (ra != rb) return ra ? -1 : 1;
          if (ra) return ratings.score(b.place.id).compareTo(ratings.score(a.place.id));
          return a.minutes.compareTo(b.minutes);
        });
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.categoryPlural(widget.category))),
      body: CustomScrollView(
        slivers: [
          SliverPersistentHeader(pinned: true, delegate: _FilterBar(child: _filters(t, mine))),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.xxs, DSpace.md, DSpace.xs),
            sliver: SliverToBoxAdapter(
              child: Text(t.results(items.length), style: DType.label.copyWith(color: DColors.textMuted)),
            ),
          ),
          if (items.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.all(DSpace.md),
              sliver: SliverToBoxAdapter(child: Note(total == 0 ? t('home.empty') : t('browse.empty'))),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(DSpace.md, 0, DSpace.md, DSpace.xxl),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.only(bottom: DSpace.xs),
                child: Reveal(
                  index: i,
                  child: PlaceRow(items[i], onTap: () => Nav.place(context, items[i].place.id)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(T t, Station mine) {
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: DSpace.md, vertical: DSpace.xs),
      children: [
        PopupMenuButton<_Sort>(
          tooltip: t('browse.sort'),
          color: DColors.surfaceHigh,
          initialValue: _sort,
          onSelected: (v) => setState(() => _sort = v),
          itemBuilder: (_) => [
            PopupMenuItem(value: _Sort.walk, child: Text(t('browse.sort.walk'), style: DType.body.copyWith(color: DColors.text))),
            PopupMenuItem(value: _Sort.nearMe, child: Text(t('browse.sort.me'), style: DType.body.copyWith(color: DColors.text))),
            if (AppScope.read(context).ratings.available && Ratings.ratable(widget.category))
              PopupMenuItem(value: _Sort.rating, child: Text(t('sort.topRated'), style: DType.body.copyWith(color: DColors.text))),
          ],
          child: IgnorePointer(
            child: DChip(
              label: t(switch (_sort) {
                _Sort.walk => 'browse.sort.walk',
                _Sort.nearMe => 'browse.sort.me',
                _Sort.rating => 'sort.topRated',
              }),
              icon: Icons.swap_vert_rounded,
              trailing: Icons.expand_more_rounded,
              onTap: () {},
            ),
          ),
        ),
        const SizedBox(width: DSpace.xs),
        for (final m in const [5, 10, 15]) ...[
          DChip(
            label: t.walkUpTo(m),
            icon: Icons.directions_walk_rounded,
            selected: _walkLimit == m,
            onTap: () => setState(() => _walkLimit = _walkLimit == m ? null : m),
          ),
          const SizedBox(width: DSpace.xs),
        ],
        DChip(
          label: mine.name(t.ar),
          icon: Icons.subway_outlined,
          selected: _myStation,
          onTap: () => setState(() => _myStation = !_myStation),
        ),
      ],
    );
  }
}

class _FilterBar extends SliverPersistentHeaderDelegate {
  _FilterBar({required this.child});
  final Widget child;

  static const _h = DSize.chip + DSpace.xs * 2;

  @override
  double get minExtent => _h;
  @override
  double get maxExtent => _h;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      ColoredBox(color: DColors.night, child: child);

  @override
  bool shouldRebuild(_FilterBar old) => true;
}
