import 'dart:math' as math;
import 'dart:ui' show FontFeature, PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../l10n.dart';
import 'tokens.dart';

// ───────────────────────── Motion helpers ─────────────────────────

/// Subtle press feedback (scale 0.97) + selection haptic. Transform only.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.semanticLabel});
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down ? 0.97 : 1,
          duration: DMotion.of(context, DMotion.quick),
          curve: DMotion.curve,
          child: widget.child,
        ),
      ),
    );
  }
}

/// One-shot entrance: fade + 12pt rise, staggered by [index] (capped).
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: DMotion.base);
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: DMotion.curve);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    if (DMotion.of(context, DMotion.base) == Duration.zero) {
      _c.value = 1;
      return;
    }
    Future.delayed(Duration(milliseconds: 40 * math.min(widget.index, 6)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(offset: Offset(0, 12 * (1 - _t.value)), child: child),
      ),
    );
  }
}

// ───────────────────────── Poster graphics ─────────────────────────

/// Parallel metro bands: run flat, bend 45°, run on — the poster motif.
/// Draws itself in once (path trim), then stays static (no repaint cost).
class PosterBands extends StatefulWidget {
  const PosterBands({super.key, required this.colors, this.height = 140, this.bendAt = 0.38, this.animate = true, this.thickness});
  final List<LineColor> colors;
  /// Band thickness; defaults to bolder bands when there are fewer lines.
  final double? thickness;
  final double height;
  final double bendAt;
  final bool animate;

  @override
  State<PosterBands> createState() => _PosterBandsState();
}

class _PosterBandsState extends State<PosterBands> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: DMotion.slow);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || DMotion.of(context, DMotion.slow) == Duration.zero) {
      _c.value = 1;
    } else if (!_c.isAnimating && !_c.isCompleted) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _BandsPainter(
                colors: widget.colors,
                progress: Curves.easeInOutCubic.transform(_c.value),
                bendAt: widget.bendAt,
                mirror: rtl,
                thickness: widget.thickness ?? (widget.colors.length <= 1 ? 30 : widget.colors.length == 2 ? 22 : DSize.band),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BandsPainter extends CustomPainter {
  _BandsPainter({required this.colors, required this.progress, required this.bendAt, required this.mirror, required this.thickness});
  final double thickness;
  final List<LineColor> colors;
  final double progress;
  final double bendAt;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.isEmpty) return;
    final w = thickness;
    const gap = 4.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final n = colors.length;
    for (var i = 0; i < n; i++) {
      final offset = i * (w + gap);
      final y0 = size.height - w / 2 - offset;
      // Inner (upper) bands bend earlier so all bands stay parallel through the 45° turn.
      final bendX = size.width * bendAt - offset * 0.414;
      final run = size.width + size.height;
      final path = Path()
        ..moveTo(-w, y0)
        ..lineTo(bendX, y0)
        ..lineTo(bendX + run, y0 - run);
      paint.color = colors[i].color;
      for (final PathMetric m in path.computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * progress), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BandsPainter old) => old.progress != progress || old.colors != colors || old.mirror != mirror;
}

// ───────────────────────── Line identity ─────────────────────────

/// Round line tile with its number — like a metro sign.
class LineBadge extends StatelessWidget {
  const LineBadge(this.line, {super.key, this.size = 28});
  final LineColor line;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Semantics(
      label: t.ar ? 'الخط ${line.nameAr}' : '${line.nameEn} line',
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: line.color, shape: BoxShape.circle),
        child: Text('${line.number}', style: DType.label.copyWith(color: line.on, fontSize: size * 0.5, fontWeight: FontWeight.w700, height: 1)),
      ),
    );
  }
}

class LineBadges extends StatelessWidget {
  const LineBadges(this.lines, {super.key, this.size = 28});
  final List<LineColor> lines;
  final double size;

  @override
  Widget build(BuildContext context) => Wrap(spacing: DSpace.xxs, children: [for (final l in lines) LineBadge(l, size: size)]);
}

// ───────────────────────── Surfaces & buttons ─────────────────────────

/// Light "paper" section on the night base.
class Paper extends StatelessWidget {
  const Paper({super.key, required this.child, this.padding = const EdgeInsets.all(DSpace.md)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle.merge(
      style: const TextStyle(color: DColors.paperInk),
      child: IconTheme.merge(
        data: const IconThemeData(color: DColors.paperInk),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(color: DColors.paper, borderRadius: BorderRadius.circular(DRadius.lg)),
          child: child,
        ),
      ),
    );
  }
}

/// The single orange action on a screen.
class ActionButton extends StatelessWidget {
  const ActionButton({super.key, required this.label, required this.onTap, this.icon});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: DSize.button,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: DColors.action, borderRadius: BorderRadius.circular(DRadius.md)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: DType.headline.copyWith(color: DColors.onAction, fontWeight: FontWeight.w700)),
            if (icon != null) ...[
              const SizedBox(width: DSpace.xs),
              Icon(icon, color: DColors.onAction, size: 22),
            ],
          ],
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, required this.onTap, this.icon, this.onPaper = false});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool onPaper;

  @override
  Widget build(BuildContext context) {
    final fg = onPaper ? DColors.paperInk : DColors.text;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: DSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: DSpace.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DRadius.pill),
          border: Border.all(color: onPaper ? DColors.paperInk : DColors.textMuted, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: DSpace.xs)],
            Text(label, style: DType.label.copyWith(color: fg, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

/// Filter / quick chip. Selected = paper on night (inverted), never orange.
class DChip extends StatelessWidget {
  const DChip({super.key, required this.label, this.icon, this.selected = false, this.onTap, this.trailing});
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? DColors.paperInk : DColors.text;
    return Semantics(
      selected: selected,
      child: Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: AnimatedContainer(
          duration: DMotion.of(context, DMotion.quick),
          height: DSize.chip,
          padding: const EdgeInsets.symmetric(horizontal: DSpace.sm + 2),
          decoration: BoxDecoration(
            color: selected ? DColors.paper : DColors.surfaceHigh,
            borderRadius: BorderRadius.circular(DRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: DSpace.xs - 2)],
              Text(label, style: DType.label.copyWith(color: fg, fontWeight: FontWeight.w600)),
              if (trailing != null) ...[const SizedBox(width: DSpace.xxs), Icon(trailing, size: 16, color: fg)],
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Semantics(header: true, child: Text(title, style: DType.title.copyWith(color: DColors.text)))),
          if (action != null)
            Pressable(
              onTap: onAction,
              semanticLabel: action,
              child: SizedBox(
                height: DSize.touch,
                child: Center(child: Text(action!, style: DType.label.copyWith(color: DColors.textMuted, fontWeight: FontWeight.w600))),
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Places ─────────────────────────

IconData categoryIcon(PlaceCategory c) => switch (c) {
      PlaceCategory.cafe => Icons.local_cafe_outlined,
      PlaceCategory.restaurant => Icons.restaurant_outlined,
      PlaceCategory.dessert => Icons.icecream_outlined,
      PlaceCategory.park => Icons.park_outlined,
      PlaceCategory.pharmacy => Icons.local_pharmacy_outlined,
      PlaceCategory.health => Icons.medical_services_outlined,
      PlaceCategory.grocery => Icons.shopping_basket_outlined,
      PlaceCategory.shopping => Icons.shopping_bag_outlined,
      PlaceCategory.gym => Icons.fitness_center_outlined,
    };

/// Clean, monochrome category icon on a quiet tile.
class CategoryTile extends StatelessWidget {
  const CategoryTile(this.category, {super.key, this.size = DSize.thumb});
  final PlaceCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: DColors.surfaceHigh, borderRadius: BorderRadius.circular(size * 0.26)),
      child: Icon(categoryIcon(category), color: DColors.text, size: size * 0.46),
    );
  }
}

/// Paper tile holding one of Dalil's SVG glyphs (categories, station, exit, walk…).
class GlyphTile extends StatelessWidget {
  const GlyphTile(this.asset, {super.key, this.size = DSize.thumb});
  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.18),
      decoration: BoxDecoration(color: DColors.paper, borderRadius: BorderRadius.circular(size * 0.24)),
      child: SvgPicture.asset(asset, excludeFromSemantics: true),
    );
  }
}

/// Standard place row: tile · name · "category · near station" · walk minutes.
class PlaceRow extends StatelessWidget {
  const PlaceRow(this.access, {super.key, required this.onTap, this.showStation = true});
  final PlaceAccess access;
  final VoidCallback onTap;
  final bool showStation;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final p = access.place;
    final ratings = AppScope.of(context).ratings;
    final avg = ratings.available ? ratings.average(p.id) : null;
    final base = showStation ? '${t.category(p.category)} · ${t.nearStation(access.station.name(t.ar))}' : t.category(p.category);
    final sub = avg == null ? base : '★ ${t.rating(avg)} · $base';
    return Pressable(
      onTap: onTap,
      semanticLabel: [p.name(t.ar), sub, t.min(access.minutes)].join(t.ar ? '، ' : ', '),
      child: Container(
        constraints: const BoxConstraints(minHeight: DSize.row),
        padding: const EdgeInsets.symmetric(horizontal: DSpace.sm, vertical: DSpace.sm),
        decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
        child: Row(
          children: [
            CategoryTile(p.category),
            const SizedBox(width: DSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(p.name(t.ar), maxLines: 2, overflow: TextOverflow.ellipsis, style: DType.headline.copyWith(color: DColors.text, fontSize: 17)),
                  const SizedBox(height: 2),
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: DType.label.copyWith(color: DColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: DSpace.sm),
            WalkPill(access.minutes),
          ],
        ),
      ),
    );
  }
}

/// "4 د" with a walker — the number Dalil exists for.
class WalkPill extends StatelessWidget {
  const WalkPill(this.minutes, {super.key, this.onPaper = false});
  final int minutes;
  final bool onPaper;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final fg = onPaper ? DColors.paperInk : DColors.text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.directions_walk_rounded, size: 18, color: onPaper ? DColors.paperMuted : DColors.textMuted),
        const SizedBox(width: 2),
        Text(t.min(minutes), style: DType.headline.copyWith(color: fg, fontSize: 17, fontFeatures: const [FontFeature.tabularFigures()])),
      ],
    );
  }
}

/// Brand mark: D whose counter is an arrow, rebuilt on 0°/45°/90°.
class DalilMark extends StatelessWidget {
  const DalilMark({super.key, this.size = 28, this.light = false});
  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        light ? 'assets/brand/dalil-mark-light.svg' : 'assets/brand/dalil-mark.svg',
        width: size,
        height: size,
        excludeFromSemantics: true,
      );
}

/// Empty / info message on night.
class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.icon = Icons.info_outline});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DSpace.md),
      decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: DColors.textMuted),
          const SizedBox(width: DSpace.sm),
          Expanded(child: Text(text, style: DType.body.copyWith(color: DColors.textMuted))),
        ],
      ),
    );
  }
}

// ───────────────────────── Station geography art ─────────────────────────

/// The real line geometry around one station (north-up, true angles), drawn
/// as poster bands. Every station looks different because it is its real
/// shape. Optional [destination] adds the walk from the station as dots.
class StationLineArt extends StatefulWidget {
  const StationLineArt({
    super.key,
    required this.station,
    required this.lines,
    required this.stops,
    this.destination,
    this.height = 140,
    this.spanMeters = 3200,
    this.anchor = const Offset(0.5, 0.58),
  });

  final Station station;
  final List<MetroLine> lines;
  /// Stations on [lines]; the ones in view are drawn as small stops.
  final List<Station> stops;
  final GeoPoint? destination;
  final double height;
  /// Real-world metres across the full width (zoom).
  final double spanMeters;
  /// Where the station sits in the box (fractions of width/height).
  final Offset anchor;

  @override
  State<StationLineArt> createState() => _StationLineArtState();
}

class _StationLineArtState extends State<StationLineArt> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (DMotion.of(context, DMotion.slow) == Duration.zero) {
      _c.value = 1;
    } else if (!_c.isAnimating && !_c.isCompleted) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lines.every((l) => l.path.length < 2)) {
      return PosterBands(colors: widget.station.colors, height: widget.height);
    }
    return ExcludeSemantics(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _GeoPainter(
                station: widget.station,
                lines: widget.lines,
                stops: widget.stops,
                destination: widget.destination,
                spanMeters: widget.spanMeters,
                anchor: widget.anchor,
                t: _c.value,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GeoPainter extends CustomPainter {
  _GeoPainter({
    required this.station,
    required this.lines,
    required this.stops,
    required this.destination,
    required this.spanMeters,
    required this.anchor,
    required this.t,
  });

  final Station station;
  final List<MetroLine> lines;
  final List<Station> stops;
  final GeoPoint? destination;
  final double spanMeters;
  final Offset anchor;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = station.point;
    final cosLat = math.cos(origin.lat * math.pi / 180);
    final center = Offset(size.width * anchor.dx, size.height * anchor.dy);

    // Zoom out if the destination would fall outside the box.
    var mpp = spanMeters / size.width;
    final dest = destination;
    if (dest != null) {
      final dx = (dest.lng - origin.lng) * cosLat * 111320;
      final dy = (dest.lat - origin.lat) * 110540;
      final room = math.min(math.min(center.dx, size.width - center.dx), math.min(center.dy, size.height - center.dy)) - 20;
      final need = math.max(dx.abs(), dy.abs()) / math.max(room, 1);
      mpp = math.max(mpp, need);
    }
    Offset project(GeoPoint p) => Offset(
          center.dx + (p.lng - origin.lng) * cosLat * 111320 / mpp,
          center.dy - (p.lat - origin.lat) * 110540 / mpp,
        );

    final w = lines.length <= 1 ? 22.0 : 14.0;
    final view = (Offset.zero & size).inflate(w);
    final bandT = Curves.easeInOutCubic.transform((t / 0.75).clamp(0, 1));

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // Bands
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      final pts = [for (final p in l.path) project(p)];
      final path = _clipPolyline(pts, view);
      if (path == null) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.butt
        ..strokeJoin = StrokeJoin.round
        ..color = l.color.color;
      for (final m in path.computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * bandT), paint);
      }
    }

    // Neighbouring stops (small notches), fade in with the bands.
    final stopPaint = Paint()..color = DColors.surface.withValues(alpha: bandT);
    for (final s in stops) {
      if (s.id == station.id) continue;
      final p = project(s.point);
      if (!view.contains(p)) continue;
      canvas.drawCircle(p, w * 0.22, stopPaint);
    }

    // Walk to destination (dots), after the bands.
    if (dest != null) {
      final walkT = ((t - 0.55) / 0.45).clamp(0.0, 1.0);
      final a = center;
      final b = project(dest);
      final len = (b - a).distance;
      final dot = Paint()..color = DColors.text;
      for (var d = w; d < len * walkT; d += 11) {
        canvas.drawCircle(Offset.lerp(a, b, d / len)!, 2.6, dot);
      }
      if (walkT >= 1) {
        canvas.drawCircle(b, 9, Paint()..color = DColors.text);
        canvas.drawCircle(b, 3.5, Paint()..color = DColors.surface);
      }
    }

    // The station itself.
    final pop = Curves.easeOutBack.transform(((t - 0.45) / 0.4).clamp(0.0, 1.0));
    if (pop > 0) {
      final r = (station.isInterchange ? w * 0.95 : w * 0.8) * pop;
      canvas.drawCircle(center, r, Paint()..color = DColors.surface);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = DColors.text,
      );
    }
    canvas.restore();
  }

  /// Keeps the parts of a polyline inside [r] (Liang–Barsky per segment).
  static Path? _clipPolyline(List<Offset> pts, Rect r) {
    final path = Path();
    var any = false;
    Offset? last;
    for (var i = 0; i < pts.length - 1; i++) {
      final seg = _clipSegment(pts[i], pts[i + 1], r);
      if (seg == null) continue;
      if (last == null || (last - seg.$1).distance > 0.5) {
        path.moveTo(seg.$1.dx, seg.$1.dy);
      }
      path.lineTo(seg.$2.dx, seg.$2.dy);
      last = seg.$2;
      any = true;
    }
    return any ? path : null;
  }

  static (Offset, Offset)? _clipSegment(Offset a, Offset b, Rect r) {
    var t0 = 0.0, t1 = 1.0;
    final dx = b.dx - a.dx, dy = b.dy - a.dy;
    final p = [-dx, dx, -dy, dy];
    final q = [a.dx - r.left, r.right - a.dx, a.dy - r.top, r.bottom - a.dy];
    for (var i = 0; i < 4; i++) {
      if (p[i] == 0) {
        if (q[i] < 0) return null;
      } else {
        final u = q[i] / p[i];
        if (p[i] < 0) {
          if (u > t1) return null;
          if (u > t0) t0 = u;
        } else {
          if (u < t0) return null;
          if (u < t1) t1 = u;
        }
      }
    }
    return (Offset(a.dx + t0 * dx, a.dy + t0 * dy), Offset(a.dx + t1 * dx, a.dy + t1 * dy));
  }

  @override
  bool shouldRepaint(_GeoPainter old) => old.t != t || old.station.id != station.id;
}
