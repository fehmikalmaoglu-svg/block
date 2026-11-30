class_name Themes
extends RefCounted
## Tema listesi. Sırayla döner: seri 10, 20, 30... olunca bir sonrakine geçilir.
## Modeli henüz olmayan tema atlanır (available()).
## Küp sözleşmesi: docs/temalar.md

const LIST := [
	{
		"id": "jelly", "bg": "res://assets/ui/background.webp", "name": "Jöle",
		"scene": "res://assets/models/cube_jelly.glb",
		"alpha": 0.88,
		"colors": [Color("#E8334A"), Color("#FF8A1F"), Color("#FFD23F"), Color("#7ED957"), Color("#2EC4B6"), Color("#3A6FF2"), Color("#9B4DDB")],
		"frame": Color("#FFFFFF"), "floor": Color("#F3E3D3"), "cell": Color("#E6CDB4"),
	},
	{
		"id": "cookie", "bg": "res://assets/ui/bg_cookie.webp", "name": "Kurabiye",
		"scene": "res://assets/models/cube_cookie.glb",
		"alpha": 1.0,
		"colors": [Color("#FFE27A"), Color("#FF9BB0"), Color("#8FA8FF"), Color("#A8D98A"), Color("#FFB26B"), Color("#C9A2FF"), Color("#8FE3D4")],
		"frame": Color("#FFE6C0"), "floor": Color("#FBEBD5"), "cell": Color("#EFD6B5"),
	},
	{
		"id": "marshmallow", "bg": "res://assets/ui/bg_marshmallow.webp", "name": "Marshmallow",
		"scene": "res://assets/models/cube_marshmallow.glb",
		"alpha": 1.0,
		"colors": [Color("#FF8FB1"), Color("#FFB27A"), Color("#FFE066"), Color("#9EE08A"), Color("#7FD3EA"), Color("#9AA4FF"), Color("#D99BF0")],
		"frame": Color("#F5B3CB"), "frame_painted": true, "floor": Color("#FFF0F5"), "cell": Color("#F2C4D6"),
	},
	{
		"id": "chocolate", "bg": "res://assets/ui/bg_chocolate.webp", "name": "Çikolata",
		"scene": "res://assets/models/cube_chocolate.glb",
		"alpha": 1.0,
		"colors": [Color("#8B5A3C"), Color("#F3E3C8"), Color("#E87A90"), Color("#9CC070"), Color("#D8913A"), Color("#8E5BA8"), Color("#6FC4A8")],
		"frame": Color("#8A5A48"), "floor": Color("#E9D6C4"), "cell": Color("#D8BFA8"),
	},
	{
		"id": "gummy", "bg": "res://assets/ui/bg_gummy.webp", "name": "Gummy",
		"scene": "res://assets/models/cube_gummy.glb",
		"alpha": 1.0,
		"colors": [Color("#FF5A6E"), Color("#FF9A3C"), Color("#FFD84A"), Color("#7EDB6A"), Color("#4ED4C8"), Color("#5A8CFF"), Color("#B06AE8")],
		"frame": Color("#C7AAEE"), "frame_painted": true, "floor": Color("#F7F0FF"), "cell": Color("#D9C8F0"),
	},
	{
		# top: dondurma rengi; üstteki eriyen sos tint_accent (otomatik açık/koyu)
		"id": "icecream", "bg": "res://assets/ui/bg_icecream.webp", "name": "Dondurma",
		"scene": "res://assets/models/cube_icecream.glb",
		"alpha": 1.0,
		"colors": [Color("#FF9EB5"), Color("#FFE9B0"), Color("#A8E6CF"), Color("#B07A58"), Color("#A9B8FF"), Color("#FFC266"), Color("#D2B0F0")],
		"frame": Color("#FFC9D9"), "frame_painted": true, "floor": Color("#FFF6EE"), "cell": Color("#F4D8CC"),
	},
	{
		# iki kabuk renkli, ortadaki krema sabit
		"id": "macaron", "bg": "res://assets/ui/bg_macaron.webp", "name": "Makaron",
		"scene": "res://assets/models/cube_macaron.glb",
		"alpha": 1.0,
		"colors": [Color("#F7A1C4"), Color("#FFD27F"), Color("#B8E0A8"), Color("#A7D3F2"), Color("#D4B5F2"), Color("#FFB38A"), Color("#C9A27E")],
		"frame": Color("#EBC3D6"), "frame_painted": true, "floor": Color("#FFF8F3"), "cell": Color("#F1DDD4"),
	},
	{
		# hamur sabit, üstteki sır renkli (yüz sırın üstünde: çok koyu ton yok)
		"id": "donut", "bg": "res://assets/ui/bg_donut.webp", "name": "Donut",
		"scene": "res://assets/models/cube_donut.glb",
		"alpha": 1.0,
		"colors": [Color("#FF7FAE"), Color("#A8705A"), Color("#FFA552"), Color("#FFE36E"), Color("#8FE3C4"), Color("#B07CE0"), Color("#7FB8FF")],
		"frame": Color("#FFE0C0"), "floor": Color("#FFF1E2"), "cell": Color("#F0D6BC"),
	},
	{
		# cam gibi parlak, yarı saydam sert şeker; içindeki spiral şerit tint_accent
		"id": "hardcandy", "bg": "res://assets/ui/bg_hardcandy.webp", "name": "Akide",
		"scene": "res://assets/models/cube_hardcandy.glb",
		"alpha": 0.85,
		"colors": [Color("#FF3B5C"), Color("#FF8C1A"), Color("#FFD000"), Color("#3CCB5A"), Color("#1FB8E0"), Color("#4D5BFF"), Color("#C04DFF")],
		"frame": Color("#FFFFFF"), "floor": Color("#FFF4EA"), "cell": Color("#EED8C6"),
	},
]


## Modeli projede bulunan temalar, sırayla.
static func available() -> Array:
	return LIST.filter(func(t: Dictionary) -> bool: return ResourceLoader.exists(t.scene))
