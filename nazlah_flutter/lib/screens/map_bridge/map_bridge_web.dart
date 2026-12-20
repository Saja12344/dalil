import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// Web: map page inside an iframe, talking over window.postMessage.
class MapBridge {
  MapBridge({required void Function(String message) onMessage}) {
    _viewType = 'dalil-map-${_count++}';
    _iframe = web.HTMLIFrameElement()
      ..src = 'assets/assets/map/map.html'
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%';
    final iframe = _iframe;
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) => iframe);
    _listener = ((web.MessageEvent e) {
      final data = e.data;
      if (data == null || !data.isA<JSString>()) return;
      final text = (data as JSString).toDart;
      // Only the map page's own messages: JSON objects with a "t" field.
      try {
        final decoded = json.decode(text);
        if (decoded is Map && decoded['t'] is String) onMessage(text);
      } catch (_) {}
    }).toJS;
    web.window.addEventListener('message', _listener);
  }

  static int _count = 0;
  late final String _viewType;
  late final web.HTMLIFrameElement _iframe;
  late final JSFunction _listener;

  /// Calls `dalil.<fn>(...args)` inside the map page.
  void call(String fn, [List<Object?> args = const []]) {
    _iframe.contentWindow?.postMessage(json.encode({'fn': fn, 'args': args}).toJS, '*'.toJS);
  }

  Widget view() => HtmlElementView(viewType: _viewType);

  void dispose() => web.window.removeEventListener('message', _listener);
}
