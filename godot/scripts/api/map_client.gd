extends Node
class_name MapClient
## Privacy-first OpenStreetMap + Open-Meteo + USGS 3DEP client for Neighborhood Kart.
## Address stays strictly local on-device (`user://`), never committed or included in share links.

signal map_ready(world_data: Dictionary)
signal map_error(message: String)

const NOMINATIM_URL := "https://nominatim.openstreetmap.org/search"
const OVERPASS_URL := "https://overpass-api.de/api/interpreter"
const OPEN_METEO_ELEV_URL := "https://api.open-meteo.com/v1/elevation"
const OPEN_METEO_WEATHER_URL := "https://api.open-meteo.com/v1/forecast"
const USER_AGENT := "NeighborhoodKart/0.1 (local prototype; see OSM Nominatim policy)"

const CACHE_PATH := "user://nk_map_cache.json"
const LOCAL_ADDR_PATH := "user://nk_local_address.txt"

var _last_nominatim_ms: int = 0
var _http: HTTPRequest

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 22.0
	add_child(_http)

func save_local_address(address: String) -> void:
	var f := FileAccess.open(LOCAL_ADDR_PATH, FileAccess.WRITE)
	if f:
		f.store_string(address.strip_edges())

func load_local_address() -> String:
	if not FileAccess.file_exists(LOCAL_ADDR_PATH):
		return ""
	var f := FileAccess.open(LOCAL_ADDR_PATH, FileAccess.READ)
	return f.get_as_text().strip_edges() if f else ""

func clear_local_data() -> void:
	for p in [LOCAL_ADDR_PATH, CACHE_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func fetch_neighborhood(address: String, dist_miles: int = 1) -> void:
	# Respect Nominatim 1 req/sec hard cap (no autocomplete on keystrokes).
	var wait_ms := maxi(0, 1100 - (Time.get_ticks_msec() - _last_nominatim_ms))
	if wait_ms > 0:
		await get_tree().create_timer(wait_ms / 1000.0).timeout
	_last_nominatim_ms = Time.get_ticks_msec()

	var q := address.uri_encode()
	var geo_url := "%s?format=json&limit=1&addressdetails=1&q=%s" % [NOMINATIM_URL, q]
	var headers := PackedStringArray(["User-Agent: " + USER_AGENT, "Accept: application/json"])
	var geo_raw := await _get_json(geo_url, headers)
	if typeof(geo_raw) != TYPE_ARRAY or geo_raw.is_empty():
		emit_signal("map_error", "Address not found (or offline). Try adding city and state.")
		return

	var hit: Dictionary = geo_raw[0]
	var lat := float(hit.get("lat", 0.0))
	var lon := float(hit.get("lon", 0.0))
	var ad: Dictionary = hit.get("address", {})
	var area_label := str(ad.get("city", ad.get("town", ad.get("village", "Local Area"))))

	var radius_m := 680.0 if dist_miles == 1 else (1050.0 if dist_miles == 2 else 1480.0)
	var d_lat := radius_m / 111320.0
	var d_lon := radius_m / (111320.0 * cos(deg_to_rad(lat)))
	var bbox := "%f,%f,%f,%f" % [lat - d_lat, lon - d_lon, lat + d_lat, lon + d_lon]

	var overpass_query := "[out:json][timeout:25];(" + \
		'way["highway"~"^(primary|secondary|tertiary|unclassified|residential|living_street)$"](%s);' % bbox + \
		'way["building"](%s);way["leisure"~"^(park|garden|playground)$"](%s);' % [bbox, bbox] + \
		'way["natural"="water"](%s);node["amenity"~"^(cafe|restaurant|school)$"](%s);' % [bbox, bbox] + \
		");out body;>;out skel qt;"

	var osm := await _post_form_json(OVERPASS_URL, "data=" + overpass_query.uri_encode(), headers)
	if typeof(osm) != TYPE_DICTIONARY or not osm.has("elements"):
		emit_signal("map_error", "Could not reach Overpass API. Check connection or retry.")
		return

	var elev_grid := await _fetch_elevation_grid(lat - d_lat, lon - d_lon, lat + d_lat, lon + d_lon, 8)
	var weather := await _fetch_weather(lat, lon)

	emit_signal("map_ready", {
		"origin_lat": lat,
		"origin_lon": lon,
		"radius_m": radius_m,
		"area_label": area_label,
		"osm": osm,
		"elev_grid": elev_grid,
		"weather": weather,
		"attribution": "© OpenStreetMap contributors · Open-Meteo (CC BY 4.0)"
	})

func _fetch_elevation_grid(s: float, w: float, n: float, e: float, g: int) -> PackedFloat32Array:
	var lats := PackedStringArray()
	var lons := PackedStringArray()
	for j in range(g):
		for i in range(g):
			lats.append("%.5f" % lerp(s, n, float(j) / float(g - 1)))
			lons.append("%.5f" % lerp(w, e, float(i) / float(g - 1)))
	var url := "%s?latitude=%s&longitude=%s" % [OPEN_METEO_ELEV_URL, ",".join(lats), ",".join(lons)]
	var data := await _get_json(url, PackedStringArray(["Accept: application/json"]))
	var out := PackedFloat32Array()
	out.resize(g * g)
	if typeof(data) == TYPE_DICTIONARY and data.has("elevation"):
		var arr: Array = data["elevation"]
		var base := float(arr[arr.size() / 2]) if not arr.is_empty() else 0.0
		for k in range(mini(arr.size(), g * g)):
			out[k] = float(arr[k]) - base
	return out

func _fetch_weather(lat: float, lon: float) -> Dictionary:
	var url := "%s?latitude=%.4f&longitude=%.4f&current=temperature_2m,precipitation,weather_code,is_day,cloud_cover&temperature_unit=fahrenheit" % [OPEN_METEO_WEATHER_URL, lat, lon]
	var data := await _get_json(url, PackedStringArray(["Accept: application/json"]))
	if typeof(data) == TYPE_DICTIONARY and data.has("current"):
		return data["current"]
	return {"temperature_2m": 70.0, "precipitation": 0.0, "weather_code": 0, "is_day": 1}

func _get_json(url: String, headers: PackedStringArray) -> Variant:
	if _http.request(url, headers, HTTPClient.METHOD_GET) != OK:
		return null
	var res: Array = await _http.request_completed
	if res[1] != 200:
		return null
	return JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())

func _post_form_json(url: String, body: String, headers: PackedStringArray) -> Variant:
	var hdr := headers.duplicate()
	hdr.append("Content-Type: application/x-www-form-urlencoded;charset=UTF-8")
	if _http.request(url, hdr, HTTPClient.METHOD_POST, body) != OK:
		return null
	var res: Array = await _http.request_completed
	if res[1] != 200:
		return null
	return JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
