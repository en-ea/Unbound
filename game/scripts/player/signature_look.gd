class_name SignatureLook
## The "Signature" character style (signature.glb, tools-src/blender/make_signature.py): what there is to
## choose, the ready-made looks and the colours. Its picks are saved apart from the classic ones, so
## switching style loses nothing. Few choices, each clearly different from the next.

const MODEL := "res://assets/characters/signature.glb"

const PARTS := {
	"eyes": ["round", "soft", "sharp", "sleepy", "bright", "joyful"],
	"brows": ["soft", "straight", "keen", "bold"],
	"nose": ["small", "straight", "broad"],
	"mouth": ["calm", "smile", "grin", "smirk"],
	"ears": ["round", "elf"],
	"marks": ["none", "blush", "freckles", "scar", "warpaint"],
	"beard": ["none", "stubble", "moustache", "short", "full"],
	"hair": ["tousled", "parted", "swept", "bob", "flowing", "ponytail", "braids", "curls", "topknot", "cropped", "none"],
	"top": ["trench", "ranger", "plate", "ronin", "mage", "artisan", "nomad"],
	"legs": ["trousers", "baggy", "hakama"],
	"feet": ["boots", "sandals", "greaves"],
	"head": ["none", "wayfarer", "drifter", "witch", "hood", "helm", "beret", "headband", "circlet", "foxears"],
	"extra": ["none", "glasses", "eyepatch", "veil", "foxmask"],
	"shoulders": ["none", "fur", "pauldron"],
	"back": ["none", "scarf", "cape", "pack"],
}
const NAMES := {"plate": "Knight plate", "trench": "Trench coat", "ranger": "Ranger", "ronin": "Ronin robe", "mage": "Mage robe",
	"artisan": "Waistcoat", "nomad": "Poncho", "hakama": "Wide hakama", "drifter": "Drifter hat", "wayfarer": "Wayfarer hat",
	"witch": "Witch hat", "foxears": "Fox ears", "foxmask": "Fox mask", "veil": "Face cloth", "pack": "Backpack",
	"warpaint": "War paint", "elf": "Pointed", "fur": "Fur mantle", "swept": "Swept back", "flowing": "Long", "none": "None"}
## Headwear the hair is cut short under, and what hides the ears.
const COVERING := ["wayfarer", "drifter", "witch", "hood", "helm", "beret"]
const HIDES_EARS := ["hood", "helm"]

const SKINS := [Color(1.0, 0.87, 0.78), Color(0.97, 0.78, 0.64), Color(0.9, 0.67, 0.5), Color(0.76, 0.53, 0.38), Color(0.58, 0.38, 0.27), Color(0.42, 0.27, 0.2), Color(0.3, 0.19, 0.15)]
const HAIRS := [Color(0.11, 0.09, 0.1), Color(0.26, 0.16, 0.11), Color(0.45, 0.28, 0.17), Color(0.66, 0.32, 0.15), Color(0.86, 0.64, 0.34), Color(0.95, 0.86, 0.66),
	Color(0.9, 0.9, 0.92), Color(0.52, 0.55, 0.62), Color(0.62, 0.14, 0.17), Color(0.9, 0.52, 0.62), Color(0.42, 0.34, 0.68), Color(0.2, 0.42, 0.62), Color(0.2, 0.48, 0.42)]
const EYES := [Color(0.34, 0.2, 0.12), Color(0.62, 0.4, 0.14), Color(0.22, 0.46, 0.26), Color(0.18, 0.42, 0.72), Color(0.42, 0.68, 0.86), Color(0.44, 0.46, 0.52),
	Color(0.5, 0.3, 0.72), Color(0.78, 0.16, 0.16), Color(0.92, 0.66, 0.16)]
const CLOTHES := [Color(0.13, 0.13, 0.17), Color(0.3, 0.31, 0.36), Color(0.62, 0.62, 0.62), Color(0.94, 0.91, 0.84), Color(0.84, 0.74, 0.56), Color(0.62, 0.45, 0.29), Color(0.38, 0.25, 0.17),
	Color(0.55, 0.13, 0.15), Color(0.8, 0.27, 0.18), Color(0.9, 0.53, 0.2), Color(0.92, 0.73, 0.3), Color(0.44, 0.52, 0.25), Color(0.18, 0.34, 0.25), Color(0.18, 0.47, 0.48),
	Color(0.42, 0.62, 0.78), Color(0.18, 0.27, 0.48), Color(0.36, 0.24, 0.5), Color(0.8, 0.5, 0.58)]
const PALETTES := {"Skin": SKINS, "Hair": HAIRS, "Eyes": EYES, "Marks": [Color(0.6, 0.32, 0.24), Color(0.72, 0.16, 0.15), Color(0.15, 0.15, 0.2), Color(0.94, 0.93, 0.9), Color(0.2, 0.44, 0.7)],
	"Main": CLOTHES, "Accent": CLOTHES, "Second": CLOTHES, "Cloth": CLOTHES,
	"Leather": [Color(0.5, 0.32, 0.19), Color(0.3, 0.19, 0.13), Color(0.7, 0.51, 0.32), Color(0.17, 0.16, 0.18), Color(0.56, 0.25, 0.16)]}
const COLOR_NAMES := {"Skin": "Skin", "Hair": "Hair", "Eyes": "Eyes", "Marks": "Markings", "Main": "Main", "Accent": "Accent", "Second": "Trousers", "Cloth": "Shirt", "Leather": "Leather"}
## Colours that go together: main, accent, trousers, shirt, leather.
const THEMES := {
	"Dust": [Color(0.66, 0.49, 0.32), Color(0.55, 0.16, 0.15), Color(0.27, 0.22, 0.2), Color(0.93, 0.88, 0.78), Color(0.38, 0.23, 0.15)],
	"Midnight": [Color(0.15, 0.18, 0.3), Color(0.88, 0.66, 0.28), Color(0.12, 0.12, 0.16), Color(0.9, 0.88, 0.84), Color(0.32, 0.2, 0.14)],
	"Pine": [Color(0.2, 0.36, 0.27), Color(0.76, 0.56, 0.3), Color(0.27, 0.23, 0.18), Color(0.88, 0.83, 0.7), Color(0.45, 0.28, 0.17)],
	"Ember": [Color(0.16, 0.14, 0.16), Color(0.82, 0.26, 0.16), Color(0.24, 0.22, 0.25), Color(0.9, 0.84, 0.76), Color(0.4, 0.2, 0.14)],
	"Snow": [Color(0.92, 0.91, 0.88), Color(0.3, 0.52, 0.72), Color(0.38, 0.42, 0.5), Color(0.78, 0.84, 0.9), Color(0.5, 0.35, 0.24)],
	"Plum": [Color(0.35, 0.2, 0.42), Color(0.9, 0.68, 0.34), Color(0.18, 0.15, 0.22), Color(0.88, 0.82, 0.86), Color(0.3, 0.18, 0.18)],
	"Tide": [Color(0.15, 0.43, 0.48), Color(0.94, 0.55, 0.32), Color(0.2, 0.25, 0.32), Color(0.95, 0.91, 0.82), Color(0.5, 0.31, 0.2)],
	"Rose": [Color(0.72, 0.36, 0.42), Color(0.95, 0.88, 0.78), Color(0.34, 0.26, 0.3), Color(0.97, 0.94, 0.9), Color(0.46, 0.27, 0.2)],
}
const SLOT_ORDER := ["Main", "Accent", "Second", "Cloth", "Leather"]

## Whole looks to start from: the clothes and gear only (your face, hair and skin stay yours).
const LOOKS := {
	"Drifter": {"theme": "Dust", "parts": {"top": "trench", "legs": "trousers", "feet": "boots", "head": "wayfarer", "back": "none"}},
	"Ronin": {"theme": "Ember", "parts": {"top": "ronin", "legs": "hakama", "feet": "sandals", "head": "drifter", "back": "none"}},
	"Ranger": {"theme": "Pine", "parts": {"top": "ranger", "legs": "trousers", "feet": "boots", "head": "hood", "back": "cape"}},
	"Knight": {"theme": "Midnight", "parts": {"top": "plate", "legs": "trousers", "feet": "greaves", "head": "helm", "back": "cape"}},
	"Archmage": {"theme": "Plum", "parts": {"top": "mage", "legs": "trousers", "feet": "boots", "head": "witch", "back": "none"}},
	"Nomad": {"theme": "Tide", "parts": {"top": "nomad", "legs": "baggy", "feet": "boots", "head": "headband", "back": "pack"}},
	"Artisan": {"theme": "Rose", "parts": {"top": "artisan", "legs": "trousers", "feet": "boots", "head": "beret", "extra": "glasses", "back": "none"}},
	"Warlord": {"theme": "Snow", "parts": {"top": "ronin", "legs": "baggy", "feet": "greaves", "head": "circlet", "shoulders": "fur", "back": "cape"}},
}


static func default_parts() -> Dictionary:
	var p := {}
	for slot: String in PARTS:
		p[slot] = PARTS[slot][0]
	p.merge({"eyes": "soft", "mouth": "smile"}, true)
	return p


static func default_colors() -> Dictionary:
	var c := {"Skin": SKINS[1], "Hair": HAIRS[1], "Eyes": EYES[3], "Marks": Color(0.6, 0.32, 0.24)}
	c.merge(theme_colors("Dust"))
	return c


static func theme_colors(theme: String) -> Dictionary:
	var c := {}
	for i in SLOT_ORDER.size():
		c[SLOT_ORDER[i]] = THEMES[theme][i]
	return c


static func choice_name(choice: String) -> String:
	return NAMES.get(choice, choice.capitalize())


## Puts on a ready-made look.
static func wear(look: CharacterLook, look_name: String) -> void:
	for slot in ["head", "extra", "shoulders", "back"]:
		look.sig_parts[slot] = "none"
	look.sig_parts.merge(LOOKS[look_name]["parts"], true)
	look.sig_colors.merge(theme_colors(LOOKS[look_name]["theme"]), true)


## A random person that still looks put together: one whole look's clothes, a colour theme, a few extras.
static func shuffle(look: CharacterLook, rng: RandomNumberGenerator) -> void:
	wear(look, LOOKS.keys()[rng.randi() % LOOKS.size()])
	look.sig_colors.merge(theme_colors(THEMES.keys()[rng.randi() % THEMES.size()]), true)
	for slot in ["eyes", "brows", "nose", "mouth", "hair"]:
		look.sig_parts[slot] = PARTS[slot][rng.randi() % PARTS[slot].size()]
	if look.sig_parts["hair"] == "none":
		look.sig_parts["hair"] = "cropped"
	for slot in ["marks", "beard", "extra", "ears", "head", "shoulders"]:
		if rng.randf() < 0.3:
			look.sig_parts[slot] = PARTS[slot][rng.randi() % PARTS[slot].size()]
		elif slot in ["marks", "beard", "ears"]:
			look.sig_parts[slot] = PARTS[slot][0]
	for slot in ["Skin", "Hair", "Eyes"]:
		look.sig_colors[slot] = PALETTES[slot][rng.randi() % PALETTES[slot].size()]


## Which pieces of the model a look shows (mesh names as in make_signature.py).
static func shows(mesh_name: String, p: Dictionary) -> bool:
	var bits := mesh_name.split("_")
	if bits.size() < 3 or bits[1] == "base":
		return bits.size() >= 2 and bits[1] == "base"
	if p.get(bits[1], "") != bits[2]:
		return false
	match bits[1]:
		"hair":
			if p["head"] in HIDES_EARS:
				return mesh_name.ends_with("_in")
			return mesh_name.ends_with("_hat") == (p["head"] in COVERING) and not mesh_name.ends_with("_in")
		"ears":
			return not p["head"] in HIDES_EARS
		"nose", "mouth", "beard":
			return p["extra"] != "veil"
	return true
