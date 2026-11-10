#!/usr/bin/env python3
"""Sahm walking routing: metro EXIT → place via OSM pedestrian network (OSRM foot).

Does not modify metro_nearby_places.json or earlier match/OSM extracts.
"""

from __future__ import annotations

import csv
import json
import statistics
import subprocess
import time
import urllib.parse
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path("/Users/sajakhalid/Downloads/resum/metro/data")
PLACES_PATH = ROOT / "metro_nearby_places.json"
MATCHES_PATH = ROOT / "rcrc_osm_exit_matches.json"
CACHE_PATH = ROOT / "osrm_fossgis_foot_cache.json"
OUT_JSON = ROOT / "metro_nearby_places_routed.json"
OUT_CSV = ROOT / "metro_nearby_places_routed.csv"
OUT_SUMMARY = ROOT / "routing_summary.json"

OSRM_BASE = "https://routing.openstreetmap.de/routed-foot"
PROFILE = "foot"
PROVIDER = "osrm"
CHUNK = 40
SLEEP_S = 0.4
RETRIES = 4
USER_AGENT = "sahm-metro-walking/1.0"


def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def save_json(path: Path, payload: object) -> None:
    path.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")


def http_get_json(url: str, timeout: int = 20) -> dict:
    result = subprocess.run(
        [
            "curl",
            "-sS",
            "--max-time",
            str(timeout),
            "-H",
            f"User-Agent: {USER_AGENT}",
            url,
        ],
        check=False,
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or f"curl_exit_{result.returncode}")
    if not result.stdout.strip():
        raise RuntimeError("empty_osrm_response")
    return json.loads(result.stdout)


def cache_key(exit_osm_id: str, place_osm_id: str) -> str:
    return f"{exit_osm_id}|{place_osm_id}|{PROVIDER}|{PROFILE}"


def osrm_table(exit_lon: float, exit_lat: float, dests: list[tuple[float, float]]) -> dict:
    coords = [f"{exit_lon:.7f},{exit_lat:.7f}"] + [f"{lon:.7f},{lat:.7f}" for lon, lat in dests]
    path = ";".join(coords)
    query = urllib.parse.urlencode({"annotations": "duration,distance", "sources": "0"})
    url = f"{OSRM_BASE}/table/v1/{PROFILE}/{path}?{query}"
    return http_get_json(url)


def osrm_route(exit_lon: float, exit_lat: float, place_lon: float, place_lat: float) -> dict:
    path = f"{exit_lon:.7f},{exit_lat:.7f};{place_lon:.7f},{place_lat:.7f}"
    query = urllib.parse.urlencode({"overview": "false"})
    url = f"{OSRM_BASE}/route/v1/{PROFILE}/{path}?{query}"
    return http_get_json(url)


def with_retry(fn):
    last_exc: Exception | None = None
    for attempt in range(RETRIES):
        try:
            return fn()
        except (RuntimeError, TimeoutError, json.JSONDecodeError, subprocess.SubprocessError) as exc:
            last_exc = exc
            time.sleep(SLEEP_S * (attempt + 1) * 1.5)
    raise last_exc  # type: ignore[misc]


def apply_result(row: dict, payload: dict) -> None:
    row["walking_distance_meters"] = payload.get("walking_distance_meters")
    row["walking_duration_seconds"] = payload.get("walking_duration_seconds")
    row["walking_duration_minutes"] = payload.get("walking_duration_minutes")
    row["routing_status"] = payload.get("routing_status")
    row["routing_provider"] = PROVIDER
    row["routing_error"] = payload.get("routing_error")
    row["exit_latitude"] = payload.get("exit_latitude")
    row["exit_longitude"] = payload.get("exit_longitude")


def interpret_pair(
    distance_m: float | None,
    duration_s: float | None,
    straight_m: float,
    exit_lat: float,
    exit_lon: float,
) -> dict:
    base = {
        "exit_latitude": exit_lat,
        "exit_longitude": exit_lon,
        "routing_error": None,
    }
    if distance_m is None or duration_s is None:
        return {
            **base,
            "walking_distance_meters": None,
            "walking_duration_seconds": None,
            "walking_duration_minutes": None,
            "routing_status": "no_walking_route",
            "routing_error": "osrm_null_or_no_route",
        }
    if duration_s <= 0 or distance_m <= 0:
        return {
            **base,
            "walking_distance_meters": None,
            "walking_duration_seconds": None,
            "walking_duration_minutes": None,
            "routing_status": "failed",
            "routing_error": "non_positive_duration_or_distance",
        }
    return {
        **base,
        "walking_distance_meters": round(float(distance_m), 1),
        "walking_duration_seconds": round(float(duration_s), 1),
        "walking_duration_minutes": round(float(duration_s) / 60.0, 1),
        "routing_status": "ok",
        "routing_error": None,
        "straight_line_meters": straight_m,
    }


def main() -> None:
    places_payload = load_json(PLACES_PATH)
    matches_payload = load_json(MATCHES_PATH)
    exits = {row["osm_id"]: row for row in matches_payload["matches"]}
    rows: list[dict] = [dict(item) for item in places_payload["places"]]

    cache: dict = {}
    if CACHE_PATH.exists():
        cache = load_json(CACHE_PATH)

    grouped: dict[str, list[dict]] = defaultdict(list)
    for row in rows:
        grouped[row["exit_osm_id"]].append(row)

    pending_exits = []
    for exit_id, items in grouped.items():
        missing = [item for item in items if cache_key(exit_id, item["place_osm_id"]) not in cache]
        if missing:
            pending_exits.append((exit_id, items))

    print(f"exits={len(grouped)} rows={len(rows)} cached={len(cache)} exits_to_fetch={len(pending_exits)}", flush=True)

    for done, (exit_id, items) in enumerate(pending_exits, start=1):
        exit_row = exits[exit_id]
        elat = float(exit_row["exit_latitude"])
        elon = float(exit_row["exit_longitude"])
        uncached = [item for item in items if cache_key(exit_id, item["place_osm_id"]) not in cache]
        for start in range(0, len(uncached), CHUNK):
            chunk = uncached[start : start + CHUNK]
            dests = [(float(item["longitude"]), float(item["latitude"])) for item in chunk]
            try:
                payload = with_retry(lambda dests=dests: osrm_table(elon, elat, dests))
                time.sleep(SLEEP_S)
                if payload.get("code") not in (None, "Ok"):
                    raise RuntimeError(payload.get("code"))
                distances = (payload.get("distances") or [[]])[0]
                durations = (payload.get("durations") or [[]])[0]
                for index, item in enumerate(chunk):
                    dest_index = index + 1
                    dist = distances[dest_index] if dest_index < len(distances) else None
                    dur = durations[dest_index] if dest_index < len(durations) else None
                    cache[cache_key(exit_id, item["place_osm_id"])] = interpret_pair(
                        dist, dur, float(item["distance_to_exit_meters"]), elat, elon
                    )
            except Exception as exc:
                for item in chunk:
                    try:
                        single = with_retry(
                            lambda item=item: osrm_route(
                                elon, elat, float(item["longitude"]), float(item["latitude"])
                            )
                        )
                        time.sleep(SLEEP_S)
                        if single.get("code") == "NoRoute" or not single.get("routes"):
                            result = interpret_pair(None, None, float(item["distance_to_exit_meters"]), elat, elon)
                            result["routing_status"] = "no_walking_route"
                            result["routing_error"] = str(single.get("code") or "no_routes")
                        elif single.get("code") == "Ok":
                            route = single["routes"][0]
                            result = interpret_pair(
                                route.get("distance"),
                                route.get("duration"),
                                float(item["distance_to_exit_meters"]),
                                elat,
                                elon,
                            )
                        else:
                            result = {
                                "walking_distance_meters": None,
                                "walking_duration_seconds": None,
                                "walking_duration_minutes": None,
                                "routing_status": "failed",
                                "routing_error": str(single.get("code") or exc),
                                "exit_latitude": elat,
                                "exit_longitude": elon,
                            }
                    except Exception as inner:
                        result = {
                            "walking_distance_meters": None,
                            "walking_duration_seconds": None,
                            "walking_duration_minutes": None,
                            "routing_status": "failed",
                            "routing_error": str(inner),
                            "exit_latitude": elat,
                            "exit_longitude": elon,
                        }
                        time.sleep(SLEEP_S)
                    cache[cache_key(exit_id, item["place_osm_id"])] = result
            save_json(CACHE_PATH, cache)
        print(f"progress {done}/{len(pending_exits)} cache={len(cache)}", flush=True)

    routed = []
    for row in rows:
        exit_row = exits[row["exit_osm_id"]]
        result = cache.get(cache_key(row["exit_osm_id"], row["place_osm_id"]))
        if result is None:
            result = {
                "walking_distance_meters": None,
                "walking_duration_seconds": None,
                "walking_duration_minutes": None,
                "routing_status": "failed",
                "routing_error": "missing_cache_entry",
                "exit_latitude": float(exit_row["exit_latitude"]),
                "exit_longitude": float(exit_row["exit_longitude"]),
            }
        out = dict(row)
        apply_result(out, result)
        routed.append(out)

    ok = [r for r in routed if r["routing_status"] == "ok"]
    failed = [r for r in routed if r["routing_status"] == "failed"]
    none = [r for r in routed if r["routing_status"] == "no_walking_route"]
    walk_d = [r["walking_distance_meters"] for r in ok]
    walk_t = [r["walking_duration_minutes"] for r in ok]
    sanity_shorter = [
        r
        for r in ok
        if r["walking_distance_meters"] + 25 < r["distance_to_exit_meters"]
        and r["walking_distance_meters"] < r["distance_to_exit_meters"] * 0.85
    ]
    swapped_latlon = [
        r
        for r in routed
        if not (24.0 < r["latitude"] < 26.0 and 46.0 < r["longitude"] < 48.0)
        or not (24.0 < r["exit_latitude"] < 26.0 and 46.0 < r["exit_longitude"] < 48.0)
    ]
    zero_or_neg = [r for r in ok if r["walking_duration_seconds"] <= 0]

    def pctile(values: list[float], p: float) -> float | None:
        if not values:
            return None
        ordered = sorted(values)
        idx = min(len(ordered) - 1, max(0, int(round((p / 100) * (len(ordered) - 1)))))
        return ordered[idx]

    examples = []
    for row in ok[:8] + sorted(ok, key=lambda r: r["walking_duration_minutes"])[:3] + sorted(ok, key=lambda r: -r["walking_duration_minutes"])[:3]:
        examples.append(
            {
                "station": row.get("station_name_ar") or row.get("station_name_en"),
                "exit": row.get("exit_number"),
                "place": row.get("place_name_ar") or row.get("place_name_en") or row.get("place_name") or "(unnamed OSM place)",
                "straight_line_m": row["distance_to_exit_meters"],
                "walking_m": row["walking_distance_meters"],
                "walking_min": row["walking_duration_minutes"],
                "status": row["routing_status"],
            }
        )

    summary = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "routing_provider": PROVIDER,
        "routing_profile": PROFILE,
        "endpoint": f"{OSRM_BASE}/table/v1/{PROFILE}",
        "note": "Walking paths use OSM pedestrian network via public OSRM. Not walking-from-station-centroid.",
        "total_exit_place_relationships": len(routed),
        "successfully_routed": len(ok),
        "failed": len(failed),
        "no_walking_route": len(none),
        "average_walking_distance": round(statistics.fmean(walk_d), 1) if walk_d else None,
        "median_walking_distance": round(statistics.median(walk_d), 1) if walk_d else None,
        "average_walking_duration_minutes": round(statistics.fmean(walk_t), 2) if walk_t else None,
        "median_walking_duration_minutes": round(statistics.median(walk_t), 2) if walk_t else None,
        "routes_within_2_minutes": sum(1 for t in walk_t if t <= 2),
        "routes_within_5_minutes": sum(1 for t in walk_t if t <= 5),
        "routes_within_10_minutes": sum(1 for t in walk_t if t <= 10),
        "routes_over_10_minutes": sum(1 for t in walk_t if t > 10),
        "sanity_walking_unreasonably_shorter_than_straight": len(sanity_shorter),
        "zero_or_negative_duration": len(zero_or_neg),
        "swapped_or_out_of_riyadh_coords": len(swapped_latlon),
        "p90_walking_distance": round(pctile(walk_d, 90), 1) if walk_d else None,
        "p90_walking_duration_minutes": round(pctile(walk_t, 90), 2) if walk_t else None,
        "failed_errors": dict(
            __import__("collections").Counter(r.get("routing_error") or "unknown" for r in failed)
        ),
        "examples": examples[:12],
    }

    save_json(
        OUT_JSON,
        {
            "disclaimer": places_payload.get("disclaimer"),
            "distance_note": "distance_to_exit_meters is straight-line. walking_* is OSRM foot network from EXIT to place.",
            "routing_provider": PROVIDER,
            "places": routed,
        },
    )
    with OUT_CSV.open("w", encoding="utf-8-sig", newline="") as handle:
        fields = [
            "exit_osm_id",
            "station_id",
            "station_code",
            "station_name_ar",
            "station_name_en",
            "exit_number",
            "exit_latitude",
            "exit_longitude",
            "place_osm_id",
            "place_name",
            "place_name_ar",
            "place_name_en",
            "category",
            "subcategory",
            "latitude",
            "longitude",
            "distance_to_exit_meters",
            "walking_distance_meters",
            "walking_duration_seconds",
            "walking_duration_minutes",
            "routing_status",
            "routing_provider",
            "routing_error",
            "osm_type",
            "osm_tags",
        ]
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        for row in routed:
            csv_row = dict(row)
            csv_row["osm_tags"] = json.dumps(row.get("osm_tags") or {}, ensure_ascii=False)
            writer.writerow(csv_row)
    save_json(OUT_SUMMARY, summary)
    print(json.dumps({k: summary[k] for k in summary if k != "examples"}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
