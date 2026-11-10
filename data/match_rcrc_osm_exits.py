#!/usr/bin/env python3
"""Match OSM subway_entrance nodes to RCRC Riyadh Metro stations.

Does not modify the OSM GeoJSON or the live RCRC API. Writes new files only.
"""

from __future__ import annotations

import csv
import json
import math
import re
import urllib.request
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

RCRC_URL = (
    "https://opendata.rcrc.gov.sa/api/explore/v2.1/catalog/datasets/"
    "metro-stations-in-riyadh-by-metro-line-and-station-type-2024/records/"
    "?lang=ar&limit=100&offset=0"
)
OSM_PATH = Path("/Users/sajakhalid/Downloads/export.geojson")
OUT = Path("/Users/sajakhalid/Downloads/resum/metro/data")

MAX_MATCH = 250.0
MAX_DISTANT = 320.0
MAX_CONSIDER = 400.0
MIN_GAP = 80.0
NAME_MAX = 500.0
CLUSTER_M = 80.0


def haversine_m(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    radius = 6_371_000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * radius * math.asin(min(1.0, math.sqrt(a)))


def norm_ar(value: str | None) -> str:
    if not value:
        return ""
    table = str.maketrans({
        "أ": "ا", "إ": "ا", "آ": "ا", "ة": "ه", "ى": "ي", "ؤ": "و", "ئ": "ي",
        "ـ": "", "ً": "", "ٌ": "", "ٍ": "", "َ": "", "ُ": "", "ِ": "", "ّ": "", "ْ": "",
    })
    text = value.strip().translate(table)
    text = re.sub(r"[\s\-_/،,;؛.]+", "", text)
    if text.startswith("ال"):
        text = text[2:]
    return text


def norm_en(value: str | None) -> str:
    if not value:
        return ""
    return re.sub(r"[^a-z0-9]+", "", value.lower())


def cluster_stations(rows: list[dict]) -> list[dict]:
    clusters: list[dict] = []
    for row in rows:
        lat, lon = row["geo_point_2d"]["lat"], row["geo_point_2d"]["lon"]
        placed = False
        for cluster in clusters:
            same_name = cluster["station_name_ar"] == row["metro_station_desc_ar"]
            if same_name and haversine_m(lat, lon, cluster["lat"], cluster["lon"]) < CLUSTER_M:
                cluster["rows"].append(row)
                n = len(cluster["rows"])
                cluster["lat"] = (cluster["lat"] * (n - 1) + lat) / n
                cluster["lon"] = (cluster["lon"] * (n - 1) + lon) / n
                placed = True
                break
        if not placed:
            clusters.append({
                "station_id": row["metro_station_cd"].lower(),
                "station_code": row["metro_station_cd"],
                "station_name_ar": row["metro_station_desc_ar"],
                "station_name_en": row["metro_station_desc_en"],
                "lat": lat,
                "lon": lon,
                "rows": [row],
            })
    for cluster in clusters:
        cluster["line_codes"] = sorted({item["metro_line_cd"] for item in cluster["rows"]})
    return clusters


def name_hits(text_ar: str | None, text_en: str | None, clusters: list[dict]) -> list[tuple[int, dict]]:
    arabic = re.sub(r"مدخل\d*", "", norm_ar(text_ar)).replace("محطه", "")
    english = norm_en(text_en)
    hits: list[tuple[int, dict]] = []
    for cluster in clusters:
        score = 0
        if cluster_ar := norm_ar(cluster["station_name_ar"]):
            if cluster_ar in arabic:
                score += 2
        if cluster_en := norm_en(cluster["station_name_en"]):
            if len(cluster_en) >= 4 and cluster_en in english:
                score += 2
        if score:
            hits.append((score, cluster))
    hits.sort(key=lambda item: -item[0])
    return hits


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(RCRC_URL, timeout=60) as response:
        rcrc_payload = json.load(response)
    (OUT / "rcrc_stations_94.snapshot.json").write_text(
        json.dumps(rcrc_payload, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    clusters = cluster_stations(rcrc_payload["results"])
    features = [
        feature for feature in json.loads(OSM_PATH.read_text(encoding="utf-8"))["features"]
        if feature.get("geometry", {}).get("type") == "Point"
        and feature.get("properties", {}).get("railway") == "subway_entrance"
    ]

    matches: list[dict] = []
    for feature in features:
        props = feature["properties"]
        lon, lat = feature["geometry"]["coordinates"][:2]
        osm_id = re.sub(r"[^0-9]", "", str(props.get("@id") or feature.get("id") or ""))
        ref = props.get("ref")
        exit_number = str(ref).strip() if ref not in (None, "") else None
        name_ar = props.get("name:ar") or props.get("name")
        name_en = props.get("name:en")
        if name_ar:
            exit_name = name_ar
        elif exit_number:
            exit_name = f"مخرج {exit_number}"
        else:
            exit_name = None

        ranked = sorted(
            ((haversine_m(lat, lon, cluster["lat"], cluster["lon"]), cluster) for cluster in clusters),
            key=lambda item: item[0],
        )
        d1, s1 = ranked[0]
        d2, s2 = ranked[1]
        gap = d2 - d1

        hits = name_hits(name_ar, name_en, clusters)
        named = hits[0][1] if hits else None
        named_dist = haversine_m(lat, lon, named["lat"], named["lon"]) if named else None

        status = "unmatched"
        chosen = None
        note = None
        distance = d1

        if named and named_dist is not None and named_dist <= NAME_MAX:
            if s1["station_code"] != named["station_code"] and d1 <= MAX_CONSIDER:
                status = "ambiguous"
                chosen = named
                distance = named_dist
                note = (
                    f"OSM name points to {named['station_code']} ({named_dist:.0f}m) "
                    f"but nearest is {s1['station_code']} ({d1:.0f}m)"
                )
            elif named_dist <= MAX_DISTANT:
                status = "matched" if named_dist <= MAX_MATCH else "matched_distant"
                chosen = named
                distance = named_dist
                note = "matched via OSM name"
            else:
                status = "unmatched"
                note = f"OSM name mentions {named['station_code']} but it is {named_dist:.0f}m away"
        elif gap < MIN_GAP and d2 <= MAX_CONSIDER:
            status = "ambiguous"
            chosen = s1
            distance = d1
            note = (
                f"nearest {s1['station_code']} {d1:.0f}m vs "
                f"{s2['station_code']} {d2:.0f}m (gap {gap:.0f}m)"
            )
        elif d1 <= MAX_MATCH:
            status = "matched"
            chosen = s1
            distance = d1
        elif d1 <= MAX_DISTANT and gap >= 400:
            status = "matched_distant"
            chosen = s1
            distance = d1
            note = f"assigned at {d1:.0f}m; next station {s2['station_code']} is {d2:.0f}m"
        else:
            status = "unmatched"
            distance = d1
            note = (
                f"nearest {s1['station_code']} {s1['station_name_en']} at {d1:.0f}m; "
                f"next {s2['station_code']} at {d2:.0f}m"
            )

        matches.append({
            "station_id": chosen["station_id"] if chosen else None,
            "station_code": chosen["station_code"] if chosen else None,
            "station_name_ar": chosen["station_name_ar"] if chosen else None,
            "station_name_en": chosen["station_name_en"] if chosen else None,
            "exit_number": exit_number,
            "exit_name": exit_name,
            "exit_latitude": lat,
            "exit_longitude": lon,
            "osm_id": osm_id,
            "distance_to_station_meters": round(distance, 1),
            "match_status": status,
            "nearest_station_code": s1["station_code"],
            "nearest_station_name_en": s1["station_name_en"],
            "nearest_distance_meters": round(d1, 1),
            "second_station_code": s2["station_code"],
            "second_station_name_en": s2["station_name_en"],
            "second_distance_meters": round(d2, 1),
            "station_line_codes": chosen["line_codes"] if chosen else None,
            "notes": note,
        })

    matched_codes = Counter(
        row["station_code"]
        for row in matches
        if row["match_status"] in {"matched", "matched_distant"} and row["station_code"]
    )
    status_counts = Counter(row["match_status"] for row in matches)
    exits_per_station = sorted(
        (
            {
                "station_code": cluster["station_code"],
                "station_name_ar": cluster["station_name_ar"],
                "station_name_en": cluster["station_name_en"],
                "matched_exits": matched_codes.get(cluster["station_code"], 0),
                "ambiguous_exits": sum(
                    1 for row in matches
                    if row["match_status"] == "ambiguous" and row["station_code"] == cluster["station_code"]
                ),
            }
            for cluster in clusters
        ),
        key=lambda item: (-item["matched_exits"], item["station_code"]),
    )

    summary = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "sources": {
            "rcrc": RCRC_URL,
            "osm_geojson": str(OSM_PATH),
            "originals_not_modified": True,
            "rcrc_snapshot": str(OUT / "rcrc_stations_94.snapshot.json"),
        },
        "matching_rules": {
            "match_if_nearest_within_m": MAX_MATCH,
            "matched_distant_within_m": MAX_DISTANT,
            "unmatched_beyond_m": MAX_DISTANT,
            "min_gap_to_second_station_m": MIN_GAP,
            "name_override_max_m": NAME_MAX,
            "interchange_cluster_m": CLUSTER_M,
        },
        "total_rcrc_stations": len(rcrc_payload["results"]),
        "total_physical_stations": len(clusters),
        "total_osm_subway_entrances": len(features),
        "number_of_entrances_successfully_matched": status_counts["matched"] + status_counts["matched_distant"],
        "number_of_matched_strict": status_counts["matched"],
        "number_of_matched_distant": status_counts["matched_distant"],
        "number_of_unmatched_entrances": status_counts["unmatched"],
        "number_of_ambiguous_matches": status_counts["ambiguous"],
        "stations_with_zero_matched_exits": sum(1 for item in exits_per_station if item["matched_exits"] == 0),
        "exits_per_station": exits_per_station,
    }

    payload = {
        "summary": {
            "total_rcrc_stations": summary["total_rcrc_stations"],
            "total_physical_stations": summary["total_physical_stations"],
            "total_osm_subway_entrances": summary["total_osm_subway_entrances"],
            "number_of_entrances_successfully_matched": summary["number_of_entrances_successfully_matched"],
            "number_of_unmatched_entrances": summary["number_of_unmatched_entrances"],
            "number_of_ambiguous_matches": summary["number_of_ambiguous_matches"],
        },
        "matching_rules": summary["matching_rules"],
        "matches": matches,
    }

    (OUT / "rcrc_osm_exit_matches.json").write_text(
        json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    (OUT / "rcrc_osm_exit_match_summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    with (OUT / "rcrc_osm_exit_matches.csv").open("w", encoding="utf-8-sig", newline="") as handle:
        fields = [
            "station_id", "station_code", "station_name_ar", "station_name_en",
            "exit_number", "exit_name", "exit_latitude", "exit_longitude", "osm_id",
            "distance_to_station_meters", "match_status",
            "nearest_station_code", "nearest_distance_meters",
            "second_station_code", "second_distance_meters", "notes",
        ]
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(matches)

    print(json.dumps(payload["summary"], ensure_ascii=False, indent=2))
    print("matched_distant", status_counts["matched_distant"])
    print("unmatched:")
    for row in matches:
        if row["match_status"] == "unmatched":
            print(" ", row["osm_id"], row["exit_number"], row["notes"])
    print("ambiguous:")
    for row in matches:
        if row["match_status"] == "ambiguous":
            print(" ", row["osm_id"], row["exit_number"], row["notes"])
    print("zero-exit stations:")
    for item in exits_per_station:
        if item["matched_exits"] == 0:
            print(" ", item["station_code"], item["station_name_en"])


if __name__ == "__main__":
    main()
