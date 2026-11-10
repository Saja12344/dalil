/**
 * Sensitive Google Routes / Places calls stay on the server.
 * Deploy later with Firebase Functions; do not put secret keys in the iOS app.
 */
exports.walkRoute = async function walkRoute(origin, destination) {
  // Proxy to Google Routes API using functions.config().google.routes_key
  throw new Error("Not configured");
};

exports.nearbyPlaces = async function nearbyPlaces(stationId) {
  throw new Error("Not configured");
};
