/// The map is the same MapLibre page (assets/map/map.html) everywhere:
/// a WebView on iOS/Android, an iframe on the web.
export 'map_bridge_io.dart' if (dart.library.js_interop) 'map_bridge_web.dart';
