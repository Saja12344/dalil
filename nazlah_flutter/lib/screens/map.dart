import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'nav.dart';

/// Opening the map to set home / work / a custom place.
class PickRequest {
  const PickRequest({required this.kind, this.replaceId});
  final SavedKind kind;
  final String? replaceId;
}

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.pick});
  final PickRequest? pick;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  WebViewController? _web;
  bool _initialized = false;
  String? _focusLine;
  Station? _selected;
  GeoPoint? _center;
  final _name = TextEditingController();

  bool get _picking => widget.pick != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _web ??= WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(DColors.night)
      ..addJavaScriptChannel('Dalil', onMessageReceived: _onMessage)
      ..loadFlutterAsset('assets/map/map.html');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  GeoPoint _startPoint(AppState s) {
    final id = widget.pick?.replaceId;
    if (id != null) {
      for (final l in s.savedLocations) {
        if (l.id == id) return l.point;
      }
    }
    return s.anchor;
  }

  void _onMessage(JavaScriptMessage m) {
    final s = AppScope.read(context);
    final msg = json.decode(m.message) as Map<String, dynamic>;
    switch (msg['t']) {
      case 'ready':
        if (_initialized) return;
        _initialized = true;
        final ar = s.isAr;
        final start = _startPoint(s);
        final payload = {
          'ar': ar,
          'pick': _picking,
          'zoom': _picking ? 15 : 13,
          'center': start.toJson(),
          'user': s.locationState == LocationState.live ? s.anchor.toJson() : null,
          'lines': [
            for (final l in s.catalog.lines)
              {
                'id': l.id,
                'color': _hex(l.color.color),
                'path': [for (final p in l.path) [p.lng, p.lat]],
              },
          ],
          'stations': [
            for (final st in s.catalog.stations)
              {
                'id': st.id,
                'name': st.name(ar),
                'lat': st.point.lat,
                'lng': st.point.lng,
                'color': _hex(st.colors.first.color),
                'swap': st.isInterchange,
                'lines': st.lineIds,
              },
          ],
        };
        _web!.runJavaScript('dalil.init(${json.encode(payload)})');
      case 'station':
        final st = s.catalog.station(msg['id'] as String);
        if (st != null && !_picking) setState(() => _selected = st);
      case 'center':
        setState(() => _center = GeoPoint((msg['lat'] as num).toDouble(), (msg['lng'] as num).toDouble()));
    }
  }

  void _focus(String? lineId) {
    setState(() => _focusLine = lineId);
    _web?.runJavaScript('dalil.focusLine(${lineId == null ? 'null' : "'$lineId'"})');
  }

  Future<void> _locate(AppState s) async {
    await s.refreshLocation();
    if (!mounted) return;
    _web?.runJavaScript('dalil.setUser(${s.anchor.lat},${s.anchor.lng}); dalil.flyTo(${s.anchor.lat},${s.anchor.lng},15)');
    if (!_picking) setState(() => _selected = s.nearestStation);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final t = T.of(context);
    final map = WebViewWidget(controller: _web!);

    if (_picking) return _pickScaffold(s, t, map);

    final station = _selected ?? s.nearestStation;
    return Stack(
      children: [
        Positioned.fill(child: map),
        SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.xs, DSpace.md, 0),
                child: Pressable(
                  onTap: () => Nav.search(context),
                  semanticLabel: t('search.hint'),
                  child: Container(
                    height: DSize.field,
                    padding: const EdgeInsets.symmetric(horizontal: DSpace.md),
                    decoration: BoxDecoration(
                      color: DColors.surface,
                      borderRadius: BorderRadius.circular(DRadius.pill),
                      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 6))],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: DColors.text),
                        const SizedBox(width: DSpace.sm),
                        Text(t('search.hint'), style: DType.headline.copyWith(color: DColors.textMuted, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: DSize.chip + DSpace.md,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: DSpace.md, vertical: DSpace.xs),
                  children: [
                    DChip(label: t('map.allLines'), selected: _focusLine == null, onTap: () => _focus(null)),
                    for (final l in s.catalog.lines) ...[
                      const SizedBox(width: DSpace.xs),
                      _LineChip(line: l, selected: _focusLine == l.id, onTap: () => _focus(_focusLine == l.id ? null : l.id)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        PositionedDirectional(
          end: DSpace.md,
          bottom: 200,
          child: _RoundButton(icon: Icons.near_me_rounded, label: t('map.locate'), onTap: () => _locate(s)),
        ),
        Positioned(
          left: DSpace.md,
          right: DSpace.md,
          bottom: DSpace.md,
          child: AnimatedSwitcher(
            duration: DMotion.of(context, DMotion.base),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(anim), child: child),
            ),
            child: _StationSheet(key: ValueKey(station.id), station: station),
          ),
        ),
      ],
    );
  }

  Widget _pickScaffold(AppState s, T t, Widget map) {
    final kind = widget.pick!.kind;
    final point = _center ?? _startPoint(s);
    final station = s.catalog.nearestStation(point);
    final meters = Walk.meters(point, station.point);

    return Scaffold(
      appBar: AppBar(title: Text(t('map.pickTitle.${kind.name}'))),
      body: Stack(
        children: [
          Positioned.fill(child: map),
          // Crosshair pin: its tip sits on the map centre.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -22),
                child: const Icon(Icons.location_on_rounded, size: 48, color: DColors.text, shadows: [Shadow(color: Color(0xAA000000), blurRadius: 8)]),
              ),
            ),
          ),
          Positioned(
            top: DSpace.sm,
            left: DSpace.md,
            right: DSpace.md,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: DSpace.md, vertical: DSpace.xs),
              decoration: BoxDecoration(color: DColors.surface.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(DRadius.pill)),
              child: Text(t('map.pickHint'), textAlign: TextAlign.center, style: DType.label.copyWith(color: DColors.text)),
            ),
          ),
          PositionedDirectional(
            end: DSpace.md,
            bottom: DSpace.md,
            child: _RoundButton(icon: Icons.near_me_rounded, label: t('map.locate'), onTap: () => _locate(s)),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        color: DColors.night,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.md, DSpace.md, DSpace.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('map.nearestHere'), style: DType.caption.copyWith(color: DColors.textMuted)),
                const SizedBox(height: DSpace.xxs),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      LineBadges(station.colors),
                      const SizedBox(width: DSpace.xs),
                      Expanded(child: Text(station.name(t.ar), style: DType.title.copyWith(color: DColors.text))),
                      Text(t.walk(Walk.minutes(meters), meters), style: DType.label.copyWith(color: DColors.textMuted)),
                    ],
                  ),
                ),
                if (kind == SavedKind.custom) ...[
                  const SizedBox(height: DSpace.sm),
                  Container(
                    height: DSize.field - 4,
                    padding: const EdgeInsets.symmetric(horizontal: DSpace.md),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: DColors.surfaceHigh, borderRadius: BorderRadius.circular(DRadius.md)),
                    child: TextField(
                      controller: _name,
                      style: DType.body.copyWith(color: DColors.text),
                      decoration: InputDecoration.collapsed(hintText: t('map.nameHint'), hintStyle: DType.body.copyWith(color: DColors.textMuted)),
                    ),
                  ),
                ],
                const SizedBox(height: DSpace.sm),
                ActionButton(
                  label: t('map.saveHere'),
                  onTap: () async {
                    await s.saveLocation(kind, point, name: _name.text, replaceId: widget.pick!.replaceId);
                    if (mounted) Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LineChip extends StatelessWidget {
  const _LineChip({required this.line, required this.selected, required this.onTap});
  final MetroLine line;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Semantics(
      selected: selected,
      child: Pressable(
        onTap: onTap,
        semanticLabel: line.name(t.ar),
        child: AnimatedContainer(
          duration: DMotion.of(context, DMotion.quick),
          height: DSize.chip,
          padding: const EdgeInsetsDirectional.only(start: DSpace.xxs + 2, end: DSpace.sm),
          decoration: BoxDecoration(
            color: selected ? DColors.paper : DColors.surface,
            borderRadius: BorderRadius.circular(DRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LineBadge(line.color, size: 28),
              const SizedBox(width: DSpace.xs - 2),
              Text(line.name(t.ar), style: DType.label.copyWith(color: selected ? DColors.paperInk : DColors.text, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: Container(
          width: DSize.field,
          height: DSize.field,
          decoration: const BoxDecoration(
            color: DColors.surface,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 6))],
          ),
          child: Icon(icon, color: DColors.text),
        ),
      );
}

class _StationSheet extends StatelessWidget {
  const _StationSheet({super.key, required this.station});
  final Station station;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final t = T.of(context);
    final meters = Walk.meters(s.anchor, station.point);
    final count = s.catalog.placesAt(station.id).length;
    return Container(
      padding: const EdgeInsets.all(DSpace.md),
      decoration: BoxDecoration(
        color: DColors.surface,
        borderRadius: BorderRadius.circular(DRadius.lg),
        boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LineBadges(station.colors),
              const SizedBox(width: DSpace.xs),
              Expanded(
                child: Text(station.name(t.ar), maxLines: 1, overflow: TextOverflow.ellipsis, style: DType.title.copyWith(color: DColors.text)),
              ),
            ],
          ),
          const SizedBox(height: DSpace.xxs),
          Text(
            '${t.walk(Walk.minutes(meters), meters)}  ·  ${t.results(count)}',
            style: DType.label.copyWith(color: DColors.textMuted),
          ),
          const SizedBox(height: DSpace.sm),
          GhostButton(label: t('common.details'), onTap: () => Nav.station(context, station)),
        ],
      ),
    );
  }
}
