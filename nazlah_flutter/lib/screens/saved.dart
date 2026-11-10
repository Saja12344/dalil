import 'package:flutter/material.dart';

import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'nav.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final places = [
      for (final id in state.savedPlaceIds)
        if (state.catalog.access(id) != null) state.catalog.access(id)!,
    ]..sort((a, b) => a.minutes.compareTo(b.minutes));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.md, DSpace.md, DSpace.xxl),
        children: [
          Semantics(header: true, child: Text(t('saved.title'), style: DType.display.copyWith(color: DColors.text))),
          const SizedBox(height: DSpace.lg),
          SectionHeader(t('saved.locations')),
          LocationList(state: state),
          const SizedBox(height: DSpace.xl),
          SectionHeader(t('saved.places')),
          if (places.isEmpty) Note(t('saved.placesEmpty'), icon: Icons.bookmark_outline_rounded),
          for (var i = 0; i < places.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: DSpace.xs),
              child: Dismissible(
                key: ValueKey(places[i].place.id),
                direction: DismissDirection.endToStart,
                background: const _DeleteBackground(),
                onDismissed: (_) {
                  state.toggleSaved(places[i].place.id);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('saved.removed'))));
                },
                child: Reveal(index: i, child: PlaceRow(places[i], onTap: () => Nav.place(context, places[i].place.id))),
              ),
            ),
        ],
      ),
    );
  }
}

/// Home, work and custom locations, each with its nearest station.
/// Tap = plan a trip there; long-press / swipe = move or delete.
class LocationList extends StatelessWidget {
  const LocationList({super.key, required this.state, this.editMode = false});
  final AppState state;
  /// In settings, tapping edits the location instead of planning a trip.
  final bool editMode;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final rows = <Widget>[];

    Widget row(SavedLocation l, IconData icon) {
      final station = state.catalog.nearestStation(l.point);
      final title = t.savedTitle(l);
      return Padding(
        padding: const EdgeInsets.only(bottom: DSpace.xs),
        child: Dismissible(
          key: ValueKey(l.id),
          direction: DismissDirection.endToStart,
          background: const _DeleteBackground(),
          onDismissed: (_) => state.removeLocation(l.id),
          child: Pressable(
            onTap: () => editMode
                ? Nav.pick(context, l.kind, replaceId: l.id)
                : Nav.trip(context, TripTarget.saved(state.catalog, l, title)),
            semanticLabel: '$title${t.ar ? '، ' : ', '}${t('saved.nearest')} ${station.name(t.ar)}',
            child: Container(
              constraints: const BoxConstraints(minHeight: DSize.row),
              padding: const EdgeInsets.all(DSpace.sm),
              decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
              child: Row(
                children: [
                  Container(
                    width: DSize.thumb,
                    height: DSize.thumb,
                    decoration: BoxDecoration(color: DColors.surfaceHigh, borderRadius: BorderRadius.circular(DRadius.sm + 2)),
                    child: Icon(icon, color: DColors.text),
                  ),
                  const SizedBox(width: DSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: DType.headline.copyWith(color: DColors.text, fontSize: 17)),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            LineBadges(station.colors, size: 18),
                            const SizedBox(width: DSpace.xxs),
                            Flexible(
                              child: Text(
                                station.name(t.ar),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DType.label.copyWith(color: DColors.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(editMode ? Icons.edit_location_alt_outlined : Icons.arrow_forward_rounded, color: DColors.textMuted, size: 20),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget add(String label, SavedKind kind) => Padding(
          padding: const EdgeInsets.only(bottom: DSpace.xs),
          child: Pressable(
            onTap: () => Nav.pick(context, kind),
            semanticLabel: label,
            child: Container(
              height: DSize.row - 16,
              padding: const EdgeInsets.symmetric(horizontal: DSpace.sm),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(DRadius.md),
                border: Border.all(color: DColors.hairline, width: 1.2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add_rounded, color: DColors.text),
                  const SizedBox(width: DSpace.sm),
                  Text(label, style: DType.headline.copyWith(color: DColors.text, fontSize: 17, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        );

    final home = state.slot(SavedKind.home);
    final work = state.slot(SavedKind.work);
    rows.add(home == null ? add(t('saved.addHome'), SavedKind.home) : row(home, Icons.home_outlined));
    rows.add(work == null ? add(t('saved.addWork'), SavedKind.work) : row(work, Icons.work_outline_rounded));
    for (final l in state.customLocations) {
      rows.add(row(l, Icons.place_outlined));
    }
    rows.add(add(t('saved.add'), SavedKind.custom));
    return Column(children: rows);
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Container(
      alignment: AlignmentDirectional.centerEnd,
      padding: const EdgeInsets.symmetric(horizontal: DSpace.lg),
      decoration: BoxDecoration(color: DColors.danger, borderRadius: BorderRadius.circular(DRadius.md)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.delete_outline_rounded, color: DColors.text),
          const SizedBox(width: DSpace.xxs),
          Text(t('common.delete'), style: DType.label.copyWith(color: DColors.text, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
