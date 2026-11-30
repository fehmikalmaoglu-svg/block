class_name SaveData
extends RefCounted
## Rekor ve ayarları user://save.cfg dosyasında tutar.

const PATH := "user://save.cfg"
const DEFAULTS := {"best": 0, "sound": true, "music": true, "vibration": true}

## Testler false yapar: gerçek rekor ve ayarlar okunmaz/yazılmaz.
static var enabled := true


static func load_all() -> Dictionary:
	var d := DEFAULTS.duplicate()
	var cf := ConfigFile.new()
	if enabled and cf.load(PATH) == OK:
		for k: String in DEFAULTS:
			d[k] = cf.get_value("game", k, DEFAULTS[k])
	return d


static func save_all(d: Dictionary) -> void:
	if not enabled:
		return
	var cf := ConfigFile.new()
	for k: String in DEFAULTS:
		cf.set_value("game", k, d.get(k, DEFAULTS[k]))
	cf.save(PATH)
