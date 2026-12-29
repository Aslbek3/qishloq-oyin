class_name UiIcons
extends RefCounted
## Interfeys belgilari: kodda yozilgan oddiy shakllar (24x24), kerakli o'lchamda bir marta chiziladi.

const INK := "#24170c"          # hamma belgining konturi

const SHAPES := {
	"empty": "",
	# --- tepa taxta ---
	"people": "<circle cx='8.5' cy='7' r='3.6' fill='#e3b98c'/><path d='M2 20c0-6 3-8 6.500-8s6.500 2 6.500 8z' fill='#6f8f5a'/><circle cx='16.500' cy='9' r='3' fill='#e3b98c'/><path d='M13 21c0-5 1.500-7 4-7s5 2 5 7z' fill='#a5523a'/>",
	"coin": "<ellipse cx='9' cy='16.500' rx='7' ry='4' fill='#c78f2e'/><ellipse cx='9' cy='13.500' rx='7' ry='4' fill='#e9b949'/><circle cx='15.500' cy='8.500' r='6' fill='#f0c75a'/><path d='M15.500 5.500v6M12.800 8.500h5.400' fill='none'/>",
	"respect": "<path d='M4 4c3 1 5 .5 8-1.500 3 2 5 2.500 8 1.500 1 8-2 14-8 17.500C6 18 3 12 4 4z' fill='#9c3324'/><path d='M12 6v11M7.500 10h9' stroke='#f0c75a' stroke-width='2.400' fill='none'/>",
	"spring": "<path d='M12 22V11' stroke='#5d8a3c' stroke-width='2.500' fill='none'/><path d='M12 18c-5 0-6-3-6-5 4 0 6 2 6 5z' fill='#7fb04f'/><g fill='#f0a8b8'><circle cx='12' cy='3.800' r='2.600'/><circle cx='8.300' cy='6.800' r='2.600'/><circle cx='15.700' cy='6.800' r='2.600'/><circle cx='9.800' cy='10.500' r='2.600'/><circle cx='14.200' cy='10.500' r='2.600'/></g><circle cx='12' cy='7.500' r='2' fill='#f0c75a'/>",
	"summer": "<path d='M12 1v22M1 12h22M4 4l16 16M20 4L4 20' stroke='#e9a93a' stroke-width='2.200' fill='none'/><circle cx='12' cy='12' r='6' fill='#f7cf55'/>",
	"autumn": "<path d='M12 2l2.500 5 4-1.500-1 4.500 5 1-4 3.500 1.500 3.500-7-.5V22h-2v-4.500l-7 .5L5.500 14.500 1.500 11l5-1-1-4.500 4 1.500z' fill='#d9762b'/>",
	"winter": "<path d='M12 1.500v21M3 6.700l18 10.600M21 6.700L3 17.300M9 3l3 3 3-3M9 21l3-3 3 3M3.500 10.500l4-1-1-4M20.500 10.500l-4-1 1-4M3.500 13.500l4 1-1 4M20.500 13.500l-4 1 1 4' stroke='#9fd0ea' stroke-width='1.900' fill='none'/>",
	"day": "<circle cx='12' cy='12' r='9.500' fill='#8fc3dd'/><circle cx='12' cy='12' r='5' fill='#f7cf55'/>",
	"night": "<circle cx='12' cy='12' r='9.500' fill='#2b3a5c'/><path d='M14.500 5a7 7 0 1 0 4.500 10.500A7.500 7.500 0 0 1 14.500 5z' fill='#f0e6c0'/>",
	# --- resurslar ---
	"wood": "<path d='M6 6h13v6H6z' fill='#8f5d33'/><path d='M4 12h14v7H4z' fill='#a56c3b'/><ellipse cx='19' cy='9' rx='2.200' ry='3' fill='#e0b67c'/><ellipse cx='18' cy='15.500' rx='2.600' ry='3.500' fill='#e8c48e'/><ellipse cx='18' cy='15.500' rx='.9' ry='1.400' fill='#a56c3b'/>",
	"stone": "<path d='M2 19l2-8 6-4 5 3 1 9z' fill='#9d9a90'/><path d='M12 19l1.500-6 4-2.500L22 14v5z' fill='#c4c0b2'/><path d='M4 11l5 2 1 6M9 13l6-3' fill='none'/>",
	"tools": "<path d='M10.500 9l3-3L21 19.500 18.500 22z' fill='#a56c3b'/><path d='M3 8l6-6 7 3-1.500 3-2.500-.5-5 5z' fill='#b9bcbd'/>",
	"wool": "<g fill='#f3ecdc'><circle cx='7' cy='10' r='4.500'/><circle cx='12' cy='7.500' r='4.500'/><circle cx='17' cy='10' r='4.500'/><circle cx='8.500' cy='15.500' r='4.500'/><circle cx='15.500' cy='15.500' r='4.500'/></g><circle cx='12' cy='12' r='4' fill='#f3ecdc' stroke='none'/>",
	"hay": "<path d='M3 21c0-10 4-17 9-18 5 1 9 8 9 18z' fill='#d8b04a'/><path d='M8 20c0-6 1-10 4-14M12 20V9M16 20c0-5-1-8-2-11' stroke='#8f6d20' fill='none'/>",
	"herbs": "<path d='M12 22V8' stroke='#4f7d35' stroke-width='2.200' fill='none'/><path d='M12 9c-1-4 0-6 0-7.500C15 4 14.500 7 12 9zM12 14c-5 0-7-3-7-6 4 0 7 2 7 6zM12 14c5 0 7-3 7-6-4 0-7 2-7 6zM12 19.500c-4 0-6-2-6-4.500 3.500 0 6 1.500 6 4.500zM12 19.500c4 0 6-2 6-4.500-3.500 0-6 1.500-6 4.500z' fill='#7fb04f'/>",
	"salt": "<path d='M5 21c-2-4-1-9 3-12h8c4 3 5 8 3 12z' fill='#c9ab7a'/><path d='M7 9c1-4 3-6 5-6s4 2 5 6z' fill='#fbfaf5'/><path d='M7 9.500h10' stroke-width='2' fill='none'/>",
	"water": "<path d='M12 1.500c4 5.500 7 9 7 13a7 7 0 0 1-14 0c0-4 3-7.500 7-13z' fill='#5aa3cf'/><path d='M8.500 14.500c0 2 1 3.500 3 4' stroke='#d8eef8' stroke-width='1.600' fill='none'/>",
	"food": "<path d='M2.500 11h19c0 6-3 10-9.500 10S2.500 17 2.500 11z' fill='#a5523a'/><path d='M2 9.500h20V12H2z' fill='#c67a4e'/><path d='M8 7c-1.500-2 1.500-3 0-5.500M12.500 7c-1.500-2 1.500-3 0-5.500M17 7c-1.500-2 1.500-3 0-5.500' stroke='#efe2c4' stroke-width='1.500' fill='none'/>",
	"berries": "<path d='M12 9C10 5 13 2 18 2c0 4-2 7-6 7z' fill='#7fb04f'/><circle cx='7.500' cy='12.500' r='4.300' fill='#b8323c'/><circle cx='16' cy='13' r='4.300' fill='#b8323c'/><circle cx='11.500' cy='18' r='4.300' fill='#cf4450'/>",
	"wheat": "<path d='M12 23V6' stroke='#b98d35' stroke-width='1.800' fill='none'/><g fill='#eabf52'><ellipse cx='12' cy='4' rx='2' ry='3.200'/><path d='M12 11C8 11 7 8 7 5.500c3 .5 5 2 5 5.500zM12 11c4 0 5-3 5-5.500-3 .5-5 2-5 5.500zM12 16.500c-4 0-5-3-5-5.500 3 .5 5 2 5 5.500zM12 16.500c4 0 5-3 5-5.500-3 .5-5 2-5 5.500z'/></g>",
	"flour": "<path d='M5 21.500c-2.500-5-1-10 2-13.500L5.500 3h13L17 8c3 3.500 4.500 8.500 2 13.500z' fill='#efe5cc'/><path d='M7 8h10' stroke='#a5523a' stroke-width='2' fill='none'/><path d='M12 18v-5M9.500 13l2.500 2 2.500-2' fill='none'/>",
	"bread": "<path d='M2 14c0-5 5-8 10-8s10 3 10 8c0 3-2 4.500-4 4.500H6c-2 0-4-1.500-4-4.500z' fill='#cf8c42'/><path d='M7.500 9l2 4M11.500 8l2 4.500M15.500 8.500l2 4' stroke='#f3d79c' stroke-width='1.800' fill='none'/>",
	"milk": "<path d='M8 2.500h8v3l2.500 5V20c0 1-1 2-2 2h-9c-1 0-2-1-2-2v-9.500L8 5.500z' fill='#b9bcbd'/><path d='M5.500 12h13v6h-13z' fill='#fbfaf5'/><path d='M8 5.500h8' fill='none'/>",
	"eggs": "<path d='M3 13h18c0 5-4 8-9 8s-9-3-9-8z' fill='#a87a3c'/><g fill='#f6ead2'><path d='M4.500 13c0-4 1.500-6.500 3.500-6.500s3.500 2.500 3.500 6.500zM12.500 13c0-4 1.500-6.500 3.500-6.500s3.500 2.500 3.500 6.500z'/><path d='M8.300 13c0-4.500 1.700-7.500 3.700-7.500s3.700 3 3.700 7.500z'/></g><path d='M2 13h20' stroke-width='2' fill='none'/>",
	"dried": "<path d='M2 3h20' stroke='#a56c3b' stroke-width='2.400' fill='none'/><path d='M8 4v3M16.500 4v3' fill='none'/><path d='M8 6.500c4 3 4 9 .500 12l2.500 3.500H5l2.500-3.500C4 15.500 4 9.500 8 6.500z' fill='#c98a5a'/><path d='M16.500 6.500c3.500 3 3.500 8 .5 10.500l2 3h-5l2-3c-3-2.500-3-7.500.5-10.500z' fill='#b5633f'/>",
	# --- binolar va kasblar ---
	"hut": "<path d='M4 11h16v11H4z' fill='#8f5d33'/><path d='M1 12.500L12 2l11 10.500z' fill='#b98d45'/><path d='M10 22v-7h4v7z' fill='#3a2413'/><path d='M4 15h6M14 15h6M4 18.500h6M14 18.500h6' fill='none'/>",
	"stone_house": "<path d='M4 11h16v11H4z' fill='#b3aea0'/><path d='M16 2.500h3v6h-3z' fill='#8b877b'/><path d='M1 12.500L12 2.500l11 10z' fill='#a5432f'/><path d='M10 22v-5.500a2 2 0 0 1 4 0V22z' fill='#3a2413'/><path d='M5.500 14.500h3v3h-3zM15.500 14.500h3v3h-3z' fill='#f2c65e'/>",
	"barn": "<path d='M3 22V10l4-6 5-2.500L17 4l4 6v12z' fill='#9c4a30'/><path d='M7 22v-9h10v9z' fill='#d8b98a'/><path d='M7 13l10 9M17 13L7 22' fill='none'/>",
	"market": "<path d='M4 10v12M20 10v12' stroke='#8f5d33' stroke-width='2.400' fill='none'/><path d='M3 15h18v4H3z' fill='#a56c3b'/><path d='M2 9l3-6h14l3 6c0 3-4 3-4 0 0 3-4 3-4 0 0 3-4 3-4 0 0 3-4 3-4 0 0 3-4 3-4 0z' fill='#c2412f'/><path d='M9 3L6 9c0 3 4 3 4 0l1-6zM15 3h-2l1 6c0 3 4 3 4 0z' fill='#f0e2c0' stroke-width='.8'/>",
	"well": "<path d='M5 7v9M19 7v9' stroke='#8f5d33' stroke-width='2.200' fill='none'/><path d='M2 8L12 2l10 6z' fill='#a5432f'/><path d='M12 8v5' fill='none'/><path d='M4 15h16v7H4z' fill='#a8a498'/><path d='M4 18.500h16M9 15v3.500M15 15v3.500M12 18.500V22' fill='none'/>",
	"road": "<path d='M9 2h5l7 20H2z' fill='#c9a56b'/><path d='M11.500 4v3M11.500 10v4M11.500 17v4' stroke='#7d5a2e' stroke-width='1.800' fill='none'/>",
	"bow": "<path d='M6 2c9 1 14 8 14 18' stroke='#a56c3b' stroke-width='2.800' fill='none'/><path d='M6 2l14 18' stroke='#efe2c4' fill='none'/><path d='M3 21L18 6' stroke='#d8c39a' stroke-width='1.700' fill='none'/><path d='M20.500 3.500l-1.500 6L14.500 5z' fill='#b9bcbd'/>",
	"mill": "<path d='M8 22l1.500-12h5L16 22z' fill='#b3aea0'/><path d='M9 10l3-4 3 4z' fill='#a5432f'/><path d='M12 9L4 1.500M12 9l8-7.500M12 9l-8 7.500M12 9l8 7.500' stroke='#e8d3a4' stroke-width='3' fill='none'/><circle cx='12' cy='9' r='1.800' fill='#8f5d33'/>",
	"anvil": "<path d='M2 8h5V6h14v4c-4 0-6 2-6 4.500L17 18v3H7v-3l2-3.500C9 12 6 12 2 8z' fill='#8e9496'/><path d='M8 8h11' stroke='#d3d8d9' fill='none'/>",
	"wheel": "<circle cx='12' cy='12' r='9.500' fill='none' stroke='#8f5d33' stroke-width='3'/><path d='M12 3v18M3 12h18M5.600 5.600l12.800 12.800M18.400 5.600L5.600 18.400' stroke='#c08a52' stroke-width='1.900' fill='none'/><circle cx='12' cy='12' r='2.600' fill='#b9bcbd'/>",
	"hen": "<path d='M3 8c3 3 5 3 8 1 0-4 2-6 5-6 3 0 4 2 4 4 0 8-3 12-9 12-5 0-8-4-8-11z' fill='#f3e6cf'/><path d='M14 3c0-2 2-2 2.500-.500C18 0 20 2 18.500 4z' fill='#c2412f'/><path d='M20 6l3 1.500-3 1z' fill='#e9a93a'/><circle cx='17' cy='6' r='.8' fill='#24170c'/><path d='M9.500 19v3.500M13 19v3.500' stroke='#e9a93a' stroke-width='1.700' fill='none'/>",
	"sheep": "<path d='M7 17v5M15 17v5' stroke-width='2.400' fill='none'/><g fill='#f3ecdc'><circle cx='6' cy='13' r='4'/><circle cx='10' cy='9.500' r='4'/><circle cx='15' cy='10.500' r='4'/><circle cx='11' cy='15' r='4'/><circle cx='15.500' cy='15' r='3.500'/></g><circle cx='11.500' cy='12.500' r='3.500' fill='#f3ecdc' stroke='none'/><ellipse cx='19.500' cy='9.500' rx='2.800' ry='3.600' fill='#4a3a30'/>",
	"cow": "<path d='M4 6C2 5 1.500 3 2 1.500 3.500 4 5.500 4 8 4.500M20 6c2-1 2.500-3 2-4.500C20.500 4 18.500 4 16 4.500' fill='#efe2c4'/><path d='M7 4h10l2 6-2.500 11h-9L5 10z' fill='#8f5a3a'/><path d='M10 4h4l1 8H9z' fill='#f3e6cf' stroke='none'/><ellipse cx='12' cy='18' rx='5.500' ry='4' fill='#e3b0a0'/><circle cx='8' cy='10' r='1' fill='#24170c'/><circle cx='16' cy='10' r='1' fill='#24170c'/>",
	"barrel": "<path d='M6 2h12c3 6 3 14 0 20H6C3 16 3 8 6 2z' fill='#a56c3b'/><path d='M9.500 2c-1 6-1 14 0 20M14.500 2c1 6 1 14 0 20' fill='none'/><path d='M4.500 7h15M4.500 17h15' stroke='#8e9496' stroke-width='2.400' fill='none'/>",
	"book": "<path d='M12 5c-3-2.500-6-2.500-10-2v16c4-.500 7-.500 10 2 3-2.500 6-2.500 10-2V3c-4-.500-7-.500-10 2z' fill='#f3e6cf'/><path d='M12 5v16M5 7.500c2 0 3 .200 4.500 1M5 11.500c2 0 3 .200 4.500 1M19 7.500c-2 0-3 .200-4.500 1M19 11.500c-2 0-3 .200-4.500 1' fill='none'/>",
	# --- boshqaruv ---
	"pause": "<path d='M6 4h4v16H6zM14 4h4v16h-4z' fill='#f0e2c0'/>",
	"speed1": "<path d='M8 4l11 8-11 8z' fill='#f0e2c0'/>",
	"speed2": "<path d='M4 5l8 7-8 7zM12.500 5l8 7-8 7z' fill='#f0e2c0'/>",
	"speed3": "<path d='M1.500 6l6.500 6-6.500 6zM8.500 6l6.500 6-6.500 6zM15.500 6l6.500 6-6.500 6z' fill='#f0e2c0'/>",
	"menu": "<path d='M4 6h16M4 12h16M4 18h16' stroke='#f0e2c0' stroke-width='2.600' fill='none'/>",
	"close": "<path d='M5 5l14 14M19 5L5 19' stroke='#8f2a1c' stroke-width='3.400' fill='none'/>",
	"plus": "<path d='M12 4v16M4 12h16' stroke='#f0e2c0' stroke-width='3.400' fill='none'/>",
	"minus": "<path d='M4 12h16' stroke='#f0e2c0' stroke-width='3.400' fill='none'/>",
	"arrow_down": "<path d='M3 8l9 9 9-9' stroke='#f2c65e' stroke-width='3.400' fill='none'/>",
	"knob": "<circle cx='12' cy='12' r='9.500' fill='#d0a050'/><circle cx='10' cy='9.500' r='3.500' fill='#f2d99a' stroke='none'/>",
	# --- xabarlar ---
	"seal": "<path d='M12 1.500l3 1.700 3.500.300 1.200 3.300L22.500 9l-.700 3.500.700 3.500-2.800 2.200-1.200 3.300-3.500.300-3 1.200-3-1.200-3.500-.300-1.200-3.300L1.500 16l.700-3.500L1.500 9l2.800-2.200 1.200-3.300L9 3.200z' fill='#a32c1d'/><circle cx='12' cy='12.200' r='6.300' fill='#bf3d2b' stroke='#70190f'/><path d='M8.500 14.500l3.500-6 3.500 6z' fill='#8f2418' stroke='none'/>",
	"quill": "<path d='M4 21C6 12 11 4 21.500 2c0 8-5 14-13.500 14.500z' fill='#f7f0df'/><path d='M3 22.500C7 15 12 9 18 5.500' fill='none'/>",
	"warning": "<path d='M12 2L23 21.500H1z' fill='#c2412f'/><path d='M12 9v6' stroke='#fbeccd' stroke-width='2.600' fill='none'/><circle cx='12' cy='18.300' r='1.500' fill='#fbeccd' stroke='none'/>",
	"frost": "<path d='M12 1.500v21M3 6.700l18 10.600M21 6.700L3 17.300M9 3l3 3 3-3M9 21l3-3 3 3M3.500 10.500l4-1-1-4M20.500 10.500l-4-1 1-4M3.500 13.500l4 1-1 4M20.500 13.500l-4 1 1 4' stroke='#2f6f99' stroke-width='1.900' fill='none'/>",
	"ornament": "<path d='M12 3l4 9-4 9-4-9z' fill='#a5432f'/><path d='M1 12l5-3 1 3-1 3zM23 12l-5-3-1 3 1 3z' fill='#b98d45'/>",
}

const BUILDINGS := {
	"hut": "hut", "stone": "stone_house", "barn": "barn", "market": "market", "well": "well", "field": "wheat", "road": "road",
	"hunter": "bow", "mill": "mill", "bakery": "bread", "smithy": "anvil", "healer": "herbs", "cart_shed": "wheel",
	"coop": "hen", "sheepfold": "sheep", "cowshed": "cow", "cellar": "barrel", "dryhouse": "dried", "school": "book",
}

const PROFESSIONS := {
	VillagerData.Profession.BUILDER: "tools", VillagerData.Profession.WOODCUTTER: "wood", VillagerData.Profession.GATHERER: "berries",
	VillagerData.Profession.STONECUTTER: "stone", VillagerData.Profession.FARMER: "wheat", VillagerData.Profession.HUNTER: "bow",
	VillagerData.Profession.MILLER: "mill", VillagerData.Profession.BAKER: "bread", VillagerData.Profession.SMITH: "anvil",
	VillagerData.Profession.HERDER: "sheep", VillagerData.Profession.HEALER: "herbs", VillagerData.Profession.PRESERVER: "salt",
	VillagerData.Profession.TEACHER: "book",
}

const SEASONS := ["spring", "summer", "autumn", "winter"]     # GameClock.Season tartibida

static var _cache: Dictionary = {}


static func get_icon(kind: String, size: int) -> Texture2D:
	var key := "%s@%d" % [kind, size]
	if not _cache.has(key):
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><g stroke='%s' stroke-width='1.200' stroke-linejoin='round' stroke-linecap='round'>%s</g></svg>" % [INK, SHAPES[kind]]
		var img := Image.new()
		if kind == "empty" or img.load_svg_from_string(svg, size / 24.0) != OK:
			img = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
		_restyle(img, kind)
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


static func building(kind: String) -> String:
	return BUILDINGS.get(kind, "hut")


static func profession(prof: int) -> String:
	return PROFESSIONS.get(prof, "people")


## SINOV: "sokin" uslubida belgilar bir rangli; "ochiq"da boshqaruv belgilari to'q.
static func _restyle(img: Image, kind: String) -> void:
	var control := kind in ["pause", "speed1", "speed2", "speed3", "menu", "plus", "minus", "close", "arrow_down"]
	if UiTheme.style == "bayroq" or (UiTheme.style == "ochiq" and not control) or kind in ["warning", "frost", "knob"]:
		return
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.a <= 0.0: continue
			var lum := c.get_luminance()
			if UiTheme.style == "ochiq":
				img.set_pixel(x, y, Color(Color("3d4347"), c.a * smoothstep(0.03, 0.3, lum)))
			else:
				img.set_pixel(x, y, Color(Color("dcd6c6").darkened(clampf(0.75 - lum, 0.0, 0.45)), c.a * smoothstep(0.02, 0.16, lum)))
