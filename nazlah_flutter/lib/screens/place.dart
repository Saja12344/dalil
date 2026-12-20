import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models.dart';
import '../data/ratings.dart';
import '../data/report.dart';
import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'nav.dart';

class PlaceScreen extends StatelessWidget {
  const PlaceScreen({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final a = state.catalog.access(placeId);
    if (a == null) return Scaffold(appBar: AppBar());
    final p = a.place;
    final saved = state.isSaved(p.id);
    final exit = state.catalog.exit(a.station.id, p.exit);
    final note = p.note(t.ar);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: t(saved ? 'place.saved' : 'place.save'),
            onPressed: () => state.toggleSaved(p.id),
            icon: AnimatedSwitcher(
              duration: DMotion.of(context, DMotion.quick),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: Icon(
                saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                key: ValueKey(saved),
                color: DColors.text,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: DSpace.xl),
        children: [
          _Hero(access: a),
          Padding(
            padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.md, DSpace.md, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(categoryIcon(p.category), size: 18, color: DColors.textMuted),
                    const SizedBox(width: DSpace.xxs),
                    Text(t.category(p.category), style: DType.label.copyWith(color: DColors.textMuted)),
                    if (p.editorial) ...[
                      Text('  ·  ', style: DType.label.copyWith(color: DColors.textFaint)),
                      Text(t('place.curated'), style: DType.label.copyWith(color: DColors.text, fontWeight: FontWeight.w600)),
                    ],
                  ],
                ),
                const SizedBox(height: DSpace.xxs),
                Semantics(header: true, child: Text(p.name(t.ar), style: DType.display.copyWith(color: DColors.text))),
                if (note != null && note.isNotEmpty) ...[
                  const SizedBox(height: DSpace.xs),
                  Text(note, style: DType.body.copyWith(color: DColors.textMuted)),
                ],
                const SizedBox(height: DSpace.lg),
                _Summary(access: a),
                const SizedBox(height: DSpace.sm),
                if (p.insideStation)
                  Note(t('place.insideStation'), icon: Icons.subway_outlined)
                else if (exit != null)
                  _ExitCard(exit: exit),
                if (state.ratings.available && Ratings.ratable(p.category)) ...[
                  const SizedBox(height: DSpace.sm),
                  _RatingCard(placeId: p.id),
                ],
                if (p.tags.isNotEmpty) ...[
                  const SizedBox(height: DSpace.md),
                  Wrap(
                    spacing: DSpace.xs,
                    runSpacing: DSpace.xs,
                    children: [
                      for (final tag in p.tags)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: DSpace.sm, vertical: DSpace.xxs + 2),
                          decoration: BoxDecoration(
                            border: Border.all(color: DColors.hairline),
                            borderRadius: BorderRadius.circular(DRadius.pill),
                          ),
                          child: Text(t.tag(tag), style: DType.label.copyWith(color: DColors.text)),
                        ),
                    ],
                  ),
                ],
                if (p.mapsUrl != null) ...[
                  const SizedBox(height: DSpace.lg),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: GhostButton(
                      label: t('place.openMaps'),
                      icon: Icons.open_in_new_rounded,
                      onTap: () => launchUrl(Uri.parse(p.mapsUrl!), mode: LaunchMode.externalApplication),
                    ),
                  ),
                ],
                const SizedBox(height: DSpace.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: GhostButton(
                    label: t('report.button'),
                    icon: Icons.flag_outlined,
                    onTap: () => Report.send(ar: t.ar, kind: t('report.place'), id: p.id, name: p.name(t.ar)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: ActionButton(
          label: t('place.plan'),
          icon: Icons.arrow_forward_rounded,
          onTap: () => Nav.trip(context, TripTarget.place(state.catalog, a, t.ar)),
        ),
      ),
    );
  }
}

/// Poster hero: the walk as a giant number over the station's line bands.
class _Hero extends StatelessWidget {
  const _Hero({required this.access});
  final PlaceAccess access;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Semantics(
      label: t.walk(access.minutes, access.meters),
      excludeSemantics: true,
      child: SizedBox(
        height: DSize.hero,
        child: Stack(
          children: [
            Positioned.fill(
              top: 90,
              child: Builder(builder: (context) {
                final c = AppScope.of(context).catalog;
                final ls = c.linesFor(access.station);
                return StationLineArt(
                  station: access.station,
                  lines: ls,
                  stops: c.stopsOn(ls),
                  destination: access.place.point,
                  height: DSize.hero - 90,
                  spanMeters: 2200,
                  anchor: const Offset(0.62, 0.5),
                );
              }),
            ),
            PositionedDirectional(
              top: DSpace.xs,
              end: DSpace.md,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${access.minutes}', style: DType.number.copyWith(color: DColors.text, fontSize: 88)),
                  Text(t.ar ? 'دقيقة مشي' : 'min walk', style: DType.label.copyWith(color: DColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.access});
  final PlaceAccess access;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    Widget cell(String label, Widget value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: DType.caption.copyWith(color: DColors.paperMuted)),
              const SizedBox(height: DSpace.xxs),
              value,
            ],
          ),
        );
    final valueStyle = DType.headline.copyWith(color: DColors.paperInk, fontSize: 17);
    return Paper(
      child: IntrinsicHeight(
        child: Row(
          children: [
            cell(
              t('place.station'),
              Pressable(
                onTap: () => Nav.station(context, access.station),
                semanticLabel: access.station.name(t.ar),
                child: Row(
                  children: [
                    LineBadge(access.station.colors.first, size: 20),
                    const SizedBox(width: DSpace.xxs),
                    Flexible(child: Text(access.station.name(t.ar), maxLines: 2, overflow: TextOverflow.ellipsis, style: valueStyle)),
                  ],
                ),
              ),
            ),
            const VerticalDivider(color: DColors.paperRule, width: DSpace.lg),
            cell(t('place.walk'), Text(t.min(access.minutes), style: valueStyle)),
            const VerticalDivider(color: DColors.paperRule, width: DSpace.lg),
            cell(t('place.distance'), Text(t.distance(access.meters), style: valueStyle)),
          ],
        ),
      ),
    );
  }
}

class _ExitCard extends StatelessWidget {
  const _ExitCard({required this.exit});
  final StationExit exit;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Container(
      padding: const EdgeInsets.all(DSpace.sm),
      decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: DColors.paper, borderRadius: BorderRadius.circular(DRadius.sm)),
            child: Text(exit.number, style: DType.title.copyWith(color: DColors.paperInk, height: 1)),
          ),
          const SizedBox(width: DSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${t('place.useExit')} ${t.exit(exit.number)}', style: DType.headline.copyWith(color: DColors.text, fontSize: 17)),
                if (exit.direction(t.ar).isNotEmpty) Text(exit.direction(t.ar), style: DType.label.copyWith(color: DColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom bar that holds a screen's single action.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: DColors.night, border: Border(top: BorderSide(color: DColors.hairline))),
      child: SafeArea(
        top: false,
        child: Padding(padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.sm, DSpace.md, DSpace.sm), child: child),
      ),
    );
  }
}


/// Shared rating: average + count, and the user's own stars (tap to rate/change).
class _RatingCard extends StatefulWidget {
  const _RatingCard({required this.placeId});
  final String placeId;

  @override
  State<_RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends State<_RatingCard> {
  bool _saving = false;

  Future<void> _rate(int stars) async {
    final state = AppScope.read(context);
    final t = T(state.isAr);
    setState(() => _saving = true);
    final ok = await state.ratings.rate(widget.placeId, stars);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(ok ? 'rate.thanks' : 'rate.failed'))));
  }

  @override
  Widget build(BuildContext context) {
    final r = AppScope.of(context).ratings;
    final t = T.of(context);
    final avg = r.average(widget.placeId);
    final n = r.count(widget.placeId);
    final mine = r.mine(widget.placeId) ?? 0;
    return Container(
      padding: const EdgeInsets.all(DSpace.md),
      decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                avg == null ? '—' : t.rating(avg),
                style: DType.display.copyWith(color: DColors.text, height: 1, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
              const SizedBox(width: DSpace.xs),
              Expanded(
                child: Text(
                  avg == null ? t('rate.none') : t.ratingsCount(n),
                  style: DType.label.copyWith(color: DColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: DSpace.sm),
          Text(t(mine == 0 ? 'rate.prompt' : 'rate.yours'), style: DType.label.copyWith(color: DColors.text, fontWeight: FontWeight.w600)),
          const SizedBox(height: DSpace.xxs),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Semantics(
                  button: true,
                  selected: i <= mine,
                  label: t.starsLabel(i),
                  excludeSemantics: true,
                  child: IconButton(
                    onPressed: _saving ? null : () => _rate(i),
                    iconSize: 32,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: DSize.touch, minHeight: DSize.touch),
                    icon: Icon(
                      i <= mine ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i <= mine ? DColors.text : DColors.textMuted,
                    ),
                  ),
                ),
              if (_saving) ...[
                const SizedBox(width: DSpace.xs),
                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: DColors.textMuted)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
