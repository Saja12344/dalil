#!/usr/bin/env python3
"""Sahm phase 2: OSM-mapped places around metro EXITS (not station centroids).

Immutable sources:
- data/rcrc_osm_exit_matches.json
- /Users/sajakhalid/Downloads/export.geojson
- data/rcrc_stations_94.snapshot.json

New outputs only.
"""

from __future__ import annotations

import csv
import json
import math
import re
import time
import urllib.error
import urllib.request
from collections import Counter, defaultdict
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path("/Users/sajakhalid/Downloads/resum/metro/data")
MATCHES_PATH = ROOT / "rcrc_osm_exit_matches.json"
LOCAL_POI_GEOJSON = Path("/Users/sajakhalid/Downloads/rcrc_osm_exit_matches.geojson")
OVERPASS_ENDPOINTS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
]
RADIUS_M = 1000.0
NEAR_DUP_M = 15.0
PAD_DEG = 1000.0 / 111_320.0  # ~1km in latitude degrees

CATEGORY_RULES: list[tuple[str, str, str, str]] = [
    ("amenity", "pharmacy", "health", "pharmacy"),
    ("healthcare", "pharmacy", "health", "pharmacy"),
    ("amenity", "hospital", "health", "hospital"),
    ("healthcare", "hospital", "health", "hospital"),
    ("amenity", "clinic", "health", "clinic"),
    ("healthcare", "clinic", "health", "clinic"),
    ("shop", "supermarket", "shopping", "supermarket"),
    ("shop", "grocery", "shopping", "grocery"),
    ("shop", "convenience", "shopping", "grocery"),
    ("amenity", "restaurant", "food", "restaurant"),
    ("amenity", "cafe", "food", "cafe"),
    ("amenity", "fast_food", "food", "fast_food"),
    ("leisure", "fitness_centre", "fitness", "gym"),
    ("leisure", "sports_centre", "fitness", "gym"),
    ("leisure", "fitness_station", "fitness", "gym"),
    ("sport", "fitness", "fitness", "gym"),
    ("amenity", "bank", "finance", "bank"),
    ("amenity", "atm", "finance", "atm"),
]


def haversine_m(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    radius = 6_371_000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * radius * math.asin(min(1.0, math.sqrt(a)))


def classify(tags: dict) -> tuple[str, str] | None:
    for key, value, category, subcategory in CATEGORY_RULES:
        if tags.get(key) == value:
            return category, subcategory
    return None


def overpass_query(south: float, west: float, north: float, east: float) -> str:
    bbox = f"{south:.6f},{west:.6f},{north:.6f},{east:.6f}"
    return f"""
[out:json][timeout:120];
(
  nwr["shop"~"^(supermarket|convenience|grocery)$"]({bbox});
  nwr["amenity"~"^(pharmacy|hospital|clinic|restaurant|cafe|fast_food|bank|atm)$"]({bbox});
  nwr["healthcare"~"^(hospital|clinic)$"]({bbox});
  nwr["leisure"~"^(fitness_centre|sports_centre)$"]({bbox});
);
out center tags;
""".strip()


def fetch_overpass(south: float, west: float, north: float, east: float) -> tuple[list[dict], str, str | None]:
    body = overpass_query(south, west, north, east).encode("utf-8")
    last_error = None
    for endpoint in OVERPASS_ENDPOINTS:
        req = urllib.request.Request(
            endpoint,
            data=body,
            headers={"Content-Type": "application/x-www-form-urlencoded; charset=UTF-8", "User-Agent": "sahm-metro-places/1.0"},
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=150) as response:
                payload = json.loads(response.read().decode("utf-8"))
            elements = payload.get("elements") or []
            places = []
            for element in elements:
                tags = element.get("tags") or {}
                mapped = classify(tags)
                if not mapped:
                    continue
                if "lat" in element and "lon" in element:
                    lat, lon = element["lat"], element["lon"]
                elif "center" in element:
                    lat, lon = element["center"]["lat"], element["center"]["lon"]
                else:
                    continue
                places.append({
                    "osm_type": element["type"],
                    "osm_id": str(element["id"]),
                    "lat": lat,
                    "lon": lon,
                    "tags": tags,
                })
            return places, f"overpass:{endpoint}", None
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
            last_error = f"{endpoint}: {exc}"
            time.sleep(2)
    return [], "", last_error


def load_local_geojson() -> list[dict]:
    data = json.loads(LOCAL_POI_GEOJSON.read_text(encoding="utf-8"))
    places = []
    for feature in data.get("features") or []:
        props = dict(feature.get("properties") or {})
        osm_ref = str(props.pop("@id", feature.get("id") or ""))
        props.pop("@geometry", None)
        mapped = classify(props)
        if not mapped:
            continue
        coords = feature["geometry"]["coordinates"]
        lon, lat = coords[0], coords[1]
        if osm_ref.startswith("node/"):
            osm_type, osm_id = "node", osm_ref.split("/", 1)[1]
        elif osm_ref.startswith("way/"):
            osm_type, osm_id = "way", osm_ref.split("/", 1)[1]
        elif osm_ref.startswith("relation/"):
            osm_type, osm_id = "relation", osm_ref.split("/", 1)[1]
        else:
            osm_type, osm_id = "unknown", osm_ref
        places.append({
            "osm_type": osm_type,
            "osm_id": osm_id,
            "lat": lat,
            "lon": lon,
            "tags": props,
        })
    return places


def names(tags: dict) -> tuple[str | None, str | None, str | None]:
    name = tags.get("name") or None
    name_ar = tags.get("name:ar") or None
    name_en = tags.get("name:en") or None
    return name, name_ar, name_en


def norm_name(value: str | None) -> str:
    if not value:
        return ""
    return re.sub(r"\s+", "", value.strip().lower())


def main() -> None:
    matches_payload = json.loads(MATCHES_PATH.read_text(encoding="utf-8"))
    exits = matches_payload["matches"]
    lats = [row["exit_latitude"] for row in exits]
    lons = [row["exit_longitude"] for row in exits]
    south, north = min(lats) - PAD_DEG, max(lats) + PAD_DEG
    west, east = min(lons) - PAD_DEG / math.cos(math.radians(sum(lats) / len(lats))), max(lons) + PAD_DEG / math.cos(math.radians(sum(lats) / len(lats)))

    places, source, overpass_error = fetch_overpass(south, west, north, east)
    fallback_used = False
    if not places:
        places = load_local_geojson()
        source = f"local_overpass_geojson:{LOCAL_POI_GEOJSON}"
        fallback_used = True

    by_id: dict[tuple[str, str], dict] = {}
    for place in places:
        mapped = classify(place["tags"])
        if not mapped:
            continue
        key = (place["osm_type"], place["osm_id"])
        if key not in by_id:
            by_id[key] = place
            place["category"], place["subcategory"] = mapped

    unique_by_osm = list(by_id.values())

    # Near-duplicate collapse: same normalized display name + <15m
    kept: list[dict] = []
    duplicate_pairs = 0
    for place in unique_by_osm:
        name, name_ar, name_en = names(place["tags"])
        label = norm_name(name_ar or name_en or name)
        merged = False
        if label:
            for existing in kept:
                ex_name, ex_ar, ex_en = names(existing["tags"])
                ex_label = norm_name(ex_ar or ex_en or ex_name)
                if ex_label == label and haversine_m(place["lat"], place["lon"], existing["lat"], existing["lon"]) <= NEAR_DUP_M:
                    existing.setdefault("duplicate_osm_ids", []).append(f"{place['osm_type']}/{place['osm_id']}")
                    duplicate_pairs += 1
                    merged = True
                    break
        if not merged:
            kept.append(place)

    unnamed = 0
    unique_places = []
    for place in kept:
        name, name_ar, name_en = names(place["tags"])
        if not name and not name_ar and not name_en:
            unnamed += 1
        unique_places.append(place)

    relationships = []
    per_exit_counts = Counter()
    dist_250 = dist_500 = dist_1000 = 0
    for exit_row in exits:
        elat, elon = exit_row["exit_latitude"], exit_row["exit_longitude"]
        count = 0
        for place in unique_places:
            dist = haversine_m(elat, elon, place["lat"], place["lon"])
            if dist > RADIUS_M:
                continue
            count += 1
            dist_1000 += 1
            if dist <= 500:
                dist_500 += 1
            if dist <= 250:
                dist_250 += 1
            name, name_ar, name_en = names(place["tags"])
            relationships.append({
                "exit_osm_id": exit_row["osm_id"],
                "station_id": exit_row.get("station_id"),
                "station_code": exit_row.get("station_code"),
                "station_name_ar": exit_row.get("station_name_ar"),
                "station_name_en": exit_row.get("station_name_en"),
                "exit_number": exit_row.get("exit_number"),
                "place_osm_id": f"{place['osm_type']}/{place['osm_id']}",
                "place_name": name,
                "place_name_ar": name_ar,
                "place_name_en": name_en,
                "category": place["category"],
                "subcategory": place["subcategory"],
                "latitude": place["lat"],
                "longitude": place["lon"],
                "distance_to_exit_meters": round(dist, 1),
                "osm_type": place["osm_type"],
                "osm_tags": place["tags"],
            })
        per_exit_counts[exit_row["osm_id"]] = count

    unique_place_ids = {row["place_osm_id"] for row in relationships}
    unique_cat: dict[str, str] = {}
    unique_sub: dict[str, str] = {}
    for row in relationships:
        unique_cat[row["place_osm_id"]] = row["category"]
        unique_sub[row["place_osm_id"]] = row["subcategory"]
    by_category = Counter(unique_cat.values())
    by_subcategory = Counter(unique_sub.values())
    relationships_by_category = Counter(row["category"] for row in relationships)
    empty_exits = [exit_row for exit_row in exits if per_exit_counts[exit_row["osm_id"]] == 0]

    per_exit_report = [
        {
            "exit_osm_id": exit_row["osm_id"],
            "station_name": exit_row.get("station_name_ar") or exit_row.get("station_name_en"),
            "exit_number": exit_row.get("exit_number"),
            "nearby_places_count": per_exit_counts[exit_row["osm_id"]],
        }
        for exit_row in exits
    ]

    payload = {
        "disclaimer": "OSM-mapped places only. This is not a complete business directory of Riyadh.",
        "distance_note": "distance_to_exit_meters is straight-line (haversine) from metro EXIT to place. Not walking distance.",
        "source": source,
        "overpass_error": overpass_error,
        "fallback_used": fallback_used,
        "search_radius_meters": RADIUS_M,
        "places": relationships,
    }

    summary = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "disclaimer": "Results are OSM-mapped places, not a complete database of Riyadh businesses.",
        "source": source,
        "overpass_error": overpass_error,
        "fallback_used": fallback_used,
        "search_radius_meters": RADIUS_M,
        "distance_definition": "straight-line haversine from exit coordinates to place centroid; not walking distance",
        "fitness_scope": "leisure=fitness_centre|sports_centre|fitness_station and sport=fitness. Generic leisure=pitch / soccer courts were excluded.",
        "total_exits_processed": len(exits),
        "total_unique_places_in_bbox_classified": len(unique_places),
        "total_unique_places_linked_to_an_exit": len(unique_place_ids),
        "total_place_exit_relationships": len(relationships),
        "places_by_category": dict(by_category),
        "places_by_subcategory": dict(by_subcategory),
        "relationships_by_category": dict(relationships_by_category),
        "number_of_exits_with_no_nearby_places": len(empty_exits),
        "number_of_places_within_250m": dist_250,
        "number_of_places_within_500m": dist_500,
        "number_of_places_within_1000m": dist_1000,
        "duplicate_count": duplicate_pairs,
        "unnamed_places_count": unnamed,
        "exits_with_no_nearby_places": [
            {
                "exit_osm_id": row["osm_id"],
                "station_name": row.get("station_name_ar") or row.get("station_name_en"),
                "exit_number": row.get("exit_number"),
            }
            for row in empty_exits
        ],
        "per_exit": per_exit_report,
    }

    (ROOT / "metro_nearby_places.json").write_text(
        json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    (ROOT / "nearby_places_summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    with (ROOT / "metro_nearby_places.csv").open("w", encoding="utf-8-sig", newline="") as handle:
        fields = [
            "exit_osm_id", "station_id", "station_code", "station_name_ar", "station_name_en",
            "place_osm_id", "place_name", "place_name_ar", "place_name_en",
            "category", "subcategory", "latitude", "longitude",
            "distance_to_exit_meters", "osm_type", "osm_tags",
        ]
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        for row in relationships:
            csv_row = dict(row)
            csv_row["osm_tags"] = json.dumps(row["osm_tags"], ensure_ascii=False)
            writer.writerow(csv_row)

    print(json.dumps({
        "source": source,
        "overpass_error": overpass_error,
        "fallback_used": fallback_used,
        "exits": len(exits),
        "unique_places_linked": len(unique_place_ids),
        "relationships": len(relationships),
        "by_category": dict(by_category),
        "within_250": dist_250,
        "within_500": dist_500,
        "within_1000": dist_1000,
        "empty_exits": len(empty_exits),
        "duplicates": duplicate_pairs,
        "unnamed": unnamed,
    }, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
