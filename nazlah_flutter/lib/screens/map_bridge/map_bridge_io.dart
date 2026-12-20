import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../design/tokens.dart';

/// iOS / Android: map page inside a WebView, talking over the `Dalil` channel.
class MapBridge {
  MapBridge({required void Function(String message) onMessage})
      : _web = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(DColors.night)
          ..addJavaScriptChannel('Dalil', onMessageReceived: (m) => onMessage(m.message))
          ..loadFlutterAsset('assets/map/map.html');

  final WebViewController _web;

  /// Calls `dalil.<fn>(...args)` inside the map page.
  void call(String fn, [List<Object?> args = const []]) =>
      _web.runJavaScript('dalil.$fn(${args.map(jsonEncode).join(',')})');

  Widget view() => WebViewWidget(controller: _web);

  void dispose() {}
}
