import 'dart:convert';
import 'dart:js_interop';

@JS('dalilTrack')
external void _track(JSString name, JSString paramsJson);

/// Web: hands the event to `dalilTrack` in web/index.html, which forwards it
/// to gtag when a measurement ID is set there.
void logEvent(String name, Map<String, Object?> params) {
  try {
    _track(name.toJS, json.encode(params).toJS);
  } catch (_) {}
}
