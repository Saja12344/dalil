import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'nav.dart';
import 'place.dart' show BottomActionBar;

// ───────────────────────── Model ─────────────────────────

sealed class Rail {
  const Rail();
}

class NoRail extends Rail {
  const NoRail();
}

class WalkRail extends Rail {
  const WalkRail();
}

class RideRail extends Rail {
  const RideRail(this.line);
  final LineColor line;
}

enum Marker { origin, station, transfer, destination }

class TripPlan {
  TripPlan(this.origin, this.originMeters, this.rides, this.target);
  final Station origin;
  final int originMeters;
  final List<Ride> rides;
  final TripTarget target;

  int get walkMinutes => Walk.minutes(originMeters) + target.walkMinutes;
  int get stops => rides.fold(0, (sum, r) => sum + r.stops);
  int get changes => math.max(0, rides.length - 1);

  static TripPlan build(AppState s, TripTarget target) {
    final origin = s.nearestStation;
    return TripPlan(origin, Walk.meters(s.anchor, origin.point), s.catalog.route(origin, target.station), target);
  }
}

/// One instruction, used by both the board and live guidance.
class TripStep {
  TripStep({required this.title, required this.detail, required this.rail, required this.target, required this.arriveWithin, this.line});
  final String title;
  final String detail;
  final Rail rail;
  final LineColor? line;
  /// Where this step ends; reaching it moves guidance to the next step.
  final GeoPoint target;
  /// How close (metres) counts as arrived. Wider for stations (GPS is weak underground).
  final double arriveWithin;
}

List<TripStep> tripSteps(TripPlan plan, T t) {
  final steps = <TripStep>[
    TripStep(
      title: '${t('trip.walkTo')} ${plan.origin.name(t.ar)}',
      detail: t.walk(Walk.minutes(plan.originMeters), plan.originMeters),
      rail: const WalkRail(),
      target: plan.origin.point,
      arriveWithin: 60,
    ),
  ];
  for (final r in plan.rides) {
    steps.add(TripStep(
      title: '${t('trip.rideTo')} ${r.to.name(t.ar)}',
      detail: '${r.line.name(t.ar)} · ${t.toward(r.toward.name(t.ar))} · ${t.stops(r.stops)}',
      rail: RideRail(r.line.color),
      line: r.line.color,
      target: r.to.point,
      arriveWithin: 180,
    ));
  }
  final exit = plan.target.exit;
  steps.add(TripStep(
    title: '${t('trip.walkTo')} ${plan.target.title}',
    detail: [if (exit != null) t.exit(exit.number), t.walk(plan.target.walkMinutes, plan.target.walkMeters)].join(' · '),
    rail: const WalkRail(),
    target: plan.target.point,
    arriveWithin: 40,
  ));
  return steps;
}

// ───────────────────────── Plan screen ─────────────────────────

class TripScreen extends StatelessWidget {
  const TripScreen({super.key, required this.target});
  final TripTarget target;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final plan = TripPlan.build(state, target);
    final changesKey = 'trip.changes${math.min(plan.changes, 2)}';

    return Scaffold(
      appBar: AppBar(title: Text(t('trip.title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.xs, DSpace.md, DSpace.xl),
        children: [
          Text(target.title, style: DType.display.copyWith(color: DColors.text)),
          const SizedBox(height: DSpace.xs),
          Wrap(
            spacing: DSpace.md,
            runSpacing: DSpace.xxs,
            children: [
              _Fact(icon: Icons.directions_walk_rounded, text: t.min(plan.walkMinutes)),
              if (plan.rides.isNotEmpty) _Fact(icon: Icons.subway_outlined, text: t.stops(plan.stops)),
              if (plan.rides.isNotEmpty) _Fact(icon: Icons.swap_horiz_rounded, text: t(changesKey)),
            ],
          ),
          const SizedBox(height: DSpace.lg),
          if (plan.rides.isEmpty) ...[
            Note(t('trip.sameStation'), icon: Icons.directions_walk_rounded),
            const SizedBox(height: DSpace.sm),
          ],
          Reveal(child: Paper(padding: const EdgeInsets.fromLTRB(DSpace.sm, DSpace.md, DSpace.md, DSpace.md), child: _Board(plan: plan))),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: ActionButton(
          label: t('trip.start'),
          icon: Icons.arrow_forward_rounded,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => GuidanceScreen(plan: plan))),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: DColors.textMuted),
          const SizedBox(width: DSpace.xxs),
          Text(text, style: DType.label.copyWith(color: DColors.text, fontWeight: FontWeight.w600)),
        ],
      );
}

/// Vertical metro-style timeline on paper.
class _Board extends StatelessWidget {
  const _Board({required this.plan});
  final TripPlan plan;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final rides = plan.rides;
    final rows = <Widget>[
      _Node(marker: Marker.origin, above: const NoRail(), below: const WalkRail(), title: t('trip.you')),
      _Segment(rail: const WalkRail(), child: _WalkLabel(Walk.minutes(plan.originMeters), plan.originMeters)),
      _Node(
        marker: Marker.station,
        color: rides.isEmpty ? plan.origin.colors.first : rides.first.line.color,
        above: const WalkRail(),
        below: rides.isEmpty ? const WalkRail() : RideRail(rides.first.line.color),
        title: plan.origin.name(t.ar),
        subtitle: rides.isEmpty ? null : t('trip.board'),
      ),
    ];
    for (var i = 0; i < rides.length; i++) {
      final r = rides[i];
      final last = i == rides.length - 1;
      rows
        ..add(_Segment(rail: RideRail(r.line.color), child: _RideLabel(r)))
        ..add(_Node(
          marker: last ? Marker.station : Marker.transfer,
          color: r.line.color,
          above: RideRail(r.line.color),
          below: last ? const WalkRail() : RideRail(rides[i + 1].line.color),
          title: r.to.name(t.ar),
          subtitle: t(last ? 'trip.alight' : 'trip.change'),
        ));
    }
    final exit = plan.target.exit;
    rows
      ..add(_Segment(
        rail: const WalkRail(),
        child: _WalkLabel(plan.target.walkMinutes, plan.target.walkMeters, exit: exit == null ? null : t.exit(exit.number)),
      ))
      ..add(_Node(marker: Marker.destination, above: const WalkRail(), below: const NoRail(), title: plan.target.title));
    return Column(children: rows);
  }
}

const _railWidth = 40.0;
const _markerY = 20.0;

class _Node extends StatelessWidget {
  const _Node({required this.marker, required this.above, required this.below, required this.title, this.subtitle, this.color});
  final Marker marker;
  final Rail above;
  final Rail below;
  final String title;
  final String? subtitle;
  final LineColor? color;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _railWidth,
              child: CustomPaint(painter: _RailPainter(above: above, below: below, marker: marker, color: color)),
            ),
            const SizedBox(width: DSpace.xs),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: DSpace.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: DType.title.copyWith(color: DColors.paperInk, fontSize: 21, height: 1.2)),
                    if (subtitle != null) Text(subtitle!, style: DType.body.copyWith(color: DColors.paperMuted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.rail, required this.child});
  final Rail rail;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: _railWidth, child: CustomPaint(painter: _RailPainter(above: rail, below: rail))),
            const SizedBox(width: DSpace.xs),
            Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: DSpace.sm), child: child)),
          ],
        ),
      ),
    );
  }
}

class _WalkLabel extends StatelessWidget {
  const _WalkLabel(this.minutes, this.meters, {this.exit});
  final int minutes;
  final int meters;
  final String? exit;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Row(
      children: [
        const Icon(Icons.directions_walk_rounded, size: 20, color: DColors.paperMuted),
        const SizedBox(width: DSpace.xxs),
        Expanded(
          child: Text(
            [?exit, t.walk(minutes, meters)].join(' · '),
            style: DType.body.copyWith(color: DColors.paperMuted),
          ),
        ),
      ],
    );
  }
}

class _RideLabel extends StatelessWidget {
  const _RideLabel(this.ride);
  final Ride ride;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            LineBadge(ride.line.color, size: 24),
            const SizedBox(width: DSpace.xs),
            Text(ride.line.name(t.ar), style: DType.headline.copyWith(color: DColors.paperInk)),
          ],
        ),
        const SizedBox(height: DSpace.xxs),
        Text(t.toward(ride.toward.name(t.ar)), style: DType.body.copyWith(color: DColors.paperMuted)),
        Text(t.stops(ride.stops), style: DType.body.copyWith(color: DColors.paperMuted)),
      ],
    );
  }
}

class _RailPainter extends CustomPainter {
  _RailPainter({required this.above, required this.below, this.marker, this.color});
  final Rail above;
  final Rail below;
  final Marker? marker;
  final LineColor? color;

  void _segment(Canvas canvas, Rail rail, double x, double y0, double y1) {
    if (y1 <= y0) return;
    switch (rail) {
      case NoRail():
        return;
      case RideRail(:final line):
        canvas.drawRect(Rect.fromLTRB(x - 4, y0, x + 4, y1), Paint()..color = line.color);
      case WalkRail():
        final dot = Paint()..color = DColors.paperMuted;
        for (var y = y0 + 4; y < y1; y += 9) {
          canvas.drawCircle(Offset(x, y), 2, dot);
        }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    if (marker == null) {
      _segment(canvas, above, x, 0, size.height);
      return;
    }
    _segment(canvas, above, x, 0, _markerY);
    _segment(canvas, below, x, _markerY, size.height);
    final c = Offset(x, _markerY);
    final ink = Paint()..color = DColors.paperInk;
    final paper = Paint()..color = DColors.paper;
    switch (marker!) {
      case Marker.origin:
        canvas.drawCircle(c, 9, paper);
        canvas.drawCircle(c, 7, ink);
      case Marker.station:
        canvas.drawCircle(c, 10, Paint()..color = (color ?? LineColor.blue).color);
        canvas.drawCircle(c, 5.5, paper);
      case Marker.transfer:
        canvas.drawCircle(c, 13, ink);
        canvas.drawCircle(c, 8, paper);
      case Marker.destination:
        canvas.drawCircle(c, 13, ink);
        canvas.drawCircle(c, 4.5, paper);
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) => false;
}

// ───────────────────────── Guidance ─────────────────────────

/// Step-by-step: one big instruction at a time, poster-sized.
class GuidanceScreen extends StatefulWidget {
  const GuidanceScreen({super.key, required this.plan});
  final TripPlan plan;

  @override
  State<GuidanceScreen> createState() => _GuidanceScreenState();
}

class _GuidanceScreenState extends State<GuidanceScreen> {
  int _i = 0;
  StreamSubscription<Position>? _gps;
  int? _metersLeft;

  @override
  void initState() {
    super.initState();
    // Follow the user: live distance to the end of the step, auto-advance on arrival.
    _gps = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen(_onPosition, onError: (_) {});
  }

  @override
  void dispose() {
    _gps?.cancel();
    super.dispose();
  }

  void _onPosition(Position pos) {
    if (!mounted) return;
    final here = GeoPoint(pos.latitude, pos.longitude);
    AppScope.read(context).updatePosition(here);
    final steps = tripSteps(widget.plan, T(AppScope.read(context).isAr));
    final step = steps[_i];
    final left = here.metersTo(step.target).round();
    if (left <= step.arriveWithin && _i < steps.length - 1) {
      HapticFeedback.heavyImpact();
      setState(() {
        _i++;
        _metersLeft = null;
      });
    } else {
      setState(() => _metersLeft = left);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final steps = tripSteps(widget.plan, t);
    final step = steps[_i];
    final last = _i == steps.length - 1;
    final bg = step.line?.color ?? DColors.night;
    final fg = step.line?.on ?? DColors.text;

    return AnimatedContainer(
      duration: DMotion.of(context, DMotion.base),
      curve: DMotion.curve,
      color: bg,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: fg,
          title: Text('${t('trip.step')} ${_i + 1}/${steps.length}', style: DType.label.copyWith(color: fg)),
        ),
        body: Padding(
          padding: const EdgeInsets.all(DSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (var k = 0; k < steps.length; k++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: DMotion.of(context, DMotion.base),
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: fg.withValues(alpha: k <= _i ? 1 : 0.25),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: DMotion.of(context, DMotion.base),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(anim), child: child),
                ),
                child: Column(
                  key: ValueKey(_i),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (step.line != null) LineBadge(step.line!, size: 44),
                    if (step.line == null) Icon(Icons.directions_walk_rounded, size: 44, color: fg),
                    const SizedBox(height: DSpace.md),
                    Semantics(liveRegion: true, child: Text(step.title, style: DType.poster.copyWith(color: fg))),
                    const SizedBox(height: DSpace.sm),
                    Text(step.detail, style: DType.headline.copyWith(color: fg.withValues(alpha: 0.8))),
                    if (_metersLeft != null && step.line == null) ...[
                      const SizedBox(height: DSpace.md),
                      Text(
                        '${t('trip.left')} ${t.distance(_metersLeft!)}',
                        style: DType.title.copyWith(color: fg, fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(flex: 2),
              Row(
                children: [
                  if (_i > 0)
                    Expanded(
                      child: _GuideButton(label: t('trip.back'), fg: fg, filled: false, onTap: () => setState(() {
                        _i--;
                        _metersLeft = null;
                      })),
                    ),
                  if (_i > 0) const SizedBox(width: DSpace.sm),
                  Expanded(
                    flex: 2,
                    child: _GuideButton(
                      label: t(last ? 'trip.end' : 'trip.next'),
                      fg: fg,
                      filled: true,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        if (last) {
                          Navigator.of(context).popUntil((r) => r.isFirst);
                        } else {
                          setState(() {
                            _i++;
                            _metersLeft = null;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: MediaQuery.paddingOf(context).bottom),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideButton extends StatelessWidget {
  const _GuideButton({required this.label, required this.fg, required this.filled, required this.onTap});
  final String label;
  final Color fg;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = filled ? fg : Colors.transparent;
    final textColor = filled ? (fg == DColors.text ? DColors.night : DColors.paper) : fg;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: DSize.button,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(DRadius.md),
          border: Border.all(color: fg, width: 1.5),
        ),
        child: Text(label, style: DType.headline.copyWith(color: textColor, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
