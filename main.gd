extends Node2D
# SKY SOUL v3 — самолёт в стиле Flappy Bird, 9 уровней (3 босса) + бесконечный режим.
# Графика — PNG-файлы в папке art/ (их можно перерисовать в любом пиксельном редакторе).
# Необязательно: положи пиксельный шрифт в res://font.ttf — он подхватится сам.

const W := 360.0
const H := 640.0
const PX := 46.0             # x самолёта (прижат к левому краю, чтобы было больше места)
const PIPE_W := 44.0
const CAP_H := 16.0
const GROUND := 14.0
const SAVE_PATH := "user://save.cfg"
const BIRD_EXTRA := 55.0     # на сколько птица летит быстрее мира
const BIRD_WAVE := 18.0      # размах волны птицы
const MISSILE_EXTRA := 250.0 # на сколько ракета быстрее мира
const MISSILE_WARN := 0.9    # секунд предупреждения «!» перед пуском
const SOUNDS := ["click", "pass", "hit", "boom", "heart", "clear", "over", "warn", "shoot", "tick"]
const MUSIC := ["music_menu", "music_level", "music_wind", "music_night", "music_sunset", "music_rain", "music_snow", "music_storm", "music_volcano", "music_space", "music_boss1", "music_boss2", "music_boss3"]
# какая мелодия играет на каком фоне (в бесконечном режиме меняется вместе со временем суток)
# музыка уровней: у каждого уровня свой трек (файл audio/<имя>.ogg); у меню и боссов — свои. Чтобы поменять трек уровня — поменяй файл или имя здесь.
const ART_MUSIC := {"clear": "music_level", "wind": "music_wind", "night": "music_night", "sunset": "music_sunset", "rain": "music_rain", "snow": "music_snow", "storm": "music_storm", "volcano": "music_volcano", "space": "music_space"}
const ENDLESS_TITLES := {"clear": "УТРО", "wind": "ДЕНЬ", "sunset": "ЗАКАТ", "night": "НОЧЬ", "rain": "ДОЖДЬ", "storm": "ГРОЗА", "snow": "МЕТЕЛЬ", "volcano": "ПЕПЕЛ", "space": "КОСМОС"}
const TRK_X := 40.0              # полоска громкости в настройках: начало и длина
const TRK_W := 280.0
const BOSS_X := 282.0
const BOSS_MUZZLE := 80.0     # от центра босса до дула (влево)
# 9 ячеек в 3 страницы по 3. Каждая третья — босс. "" = уровень ещё не сделан.
const SLOT_IDS := ["clear", "wind", "night", "sunset", "rain", "snow", "storm", "volcano", "space"]
const PAGES := 3
const SLOTS := 9
const ENDLESS_STAGES := ["clear", "wind", "sunset", "night", "rain", "storm"]   # смена времени суток каждые 20 колонн: утро → день → закат → ночь → дождь → гроза

enum S { MENU, SELECT, SETTINGS, PLAY, PAUSE, CLEAR, OVER, WIN, SKIN }

# Цвета самолёта: [название, основной, тёмный, светлый]. Они заменяют три красных оттенка в art/plane.png.
# Первый (красный) — оригинал. Хочешь свой цвет — добавь строку в конец списка (сетка в меню — 4 в ряд, до 8 штук).
# Цвет свечения вокруг пуль босса (по названию спрайта пули)
var BULLET_GLOW: Dictionary = {
	"bullet_boss": Color(1.0, 0.45, 0.4),
	"bullet_boss2": Color(0.35, 0.9, 1.0),
	"bullet_boss3": Color(0.85, 0.4, 1.0),
}

var SKINS: Array = [
	["КРАСНЫЙ", Color8(230, 51, 51), Color8(153, 26, 38), Color8(255, 128, 115)],
	["СИНИЙ", Color8(51, 110, 230), Color8(26, 50, 153), Color8(115, 170, 255)],
	["ЗЕЛЁНЫЙ", Color8(60, 190, 80), Color8(24, 110, 44), Color8(140, 235, 140)],
	["ЖЁЛТЫЙ", Color8(245, 205, 40), Color8(176, 130, 20), Color8(255, 240, 140)],
	["ФИОЛЕТОВЫЙ", Color8(150, 80, 220), Color8(90, 40, 150), Color8(200, 150, 255)],
	["РОЗОВЫЙ", Color8(255, 110, 180), Color8(190, 50, 120), Color8(255, 175, 215)],
	["ОРАНЖЕВЫЙ", Color8(255, 140, 30), Color8(180, 80, 15), Color8(255, 190, 110)],
	["ЧЁРНЫЙ", Color8(62, 66, 84), Color8(34, 36, 52), Color8(110, 116, 140)],
]

# goal — сколько колонн на уровне (последняя — финишная). Порядок в массиве = порядок открытия уровней.
# Новое: "pulse" — колонны «дышат» (проём меняется на ±pulse), "hint" — подсказка на старте уровня.
var LEVELS: Array = [
	{
		"id": "clear", "art": "clear", "name": "ЯСНОЕ УТРО", "weather": "clear", "goal": 24, "speed": 152.0, "gap": 172.0, "amp": 12.0,
		"hazards": ["mine"], "haz_chance": 0.25, "haz_min": 44.0, "haz_cool": 1, "max_trans": 135.0, "cloud_speed": 1.0,
		"cloud": Color(1, 1, 1),
	},
	{
		"id": "wind", "art": "wind", "name": "ВЕТРЕНЫЙ ДЕНЬ", "weather": "wind", "goal": 30, "speed": 170.0, "gap": 160.0, "amp": 48.0,
		"hazards": ["mine"], "haz_chance": 0.4, "haz_min": 40.0, "haz_cool": 1, "max_trans": 135.0, "cloud_speed": 3.2,
		"cloud": Color(1, 1, 1),
	},
	{
		"id": "night", "art": "night", "name": "НОЧНОЙ ПАТРУЛЬ", "weather": "night", "goal": 12, "post_goal": 12, "speed": 172.0, "gap": 166.0, "amp": 26.0,
		"hazards": ["mine"], "haz_chance": 0.5, "haz_min": 44.0, "haz_cool": 1, "max_trans": 135.0, "cloud_speed": 1.4,
		"cloud": Color(0.30, 0.34, 0.52),
		"boss": {
			"name": "ТЁМНЫЙ КРЕЙСЕР", "hp": 210, "spr": "boss", "bullet": "bullet_boss", "music": "music_boss1",
			"orb": [190.0, 215.0, 235.0], "pause": [1.7, 1.4, 1.1], "amp": [110.0, 140.0, 165.0], "spd": [0.8, 1.05, 1.3],
			"missiles": [1, 1, 2], "mines_n": 2, "laser_t": 1.55, "burst_n": 4, "wall_half": 70.0, "wall_spd": 170.0,
			"pool": [["aimed", "aimed", "spread"], ["aimed", "spread", "burst", "mines", "missile"], ["burst", "spread", "missile", "laser", "wall", "mines"]],
		},
	},
	{
		"id": "sunset", "art": "sunset", "name": "ЗАКАТ", "weather": "sunset", "goal": 36, "speed": 184.0, "gap": 156.0, "amp": 42.0,
		"hazards": ["mine", "bomb"], "haz_chance": 0.65, "haz_min": 30.0, "haz_cool": 1, "max_trans": 135.0, "cloud_speed": 1.2,
		"cloud": Color(1.0, 0.72, 0.65),
	},
	{
		"id": "rain", "art": "rain", "name": "ЛИВЕНЬ", "weather": "rain", "goal": 42, "speed": 192.0, "gap": 152.0, "amp": 48.0,
		"hazards": ["mine", "bomb", "bird"], "haz_chance": 0.65, "haz_min": 26.0, "haz_cool": 1, "max_trans": 135.0, "cloud_speed": 1.8,
		"cloud": Color(0.58, 0.62, 0.70),
	},
	{
		"id": "snow", "art": "snow", "name": "СНЕЖНЫЙ ПЕРЕВАЛ", "weather": "snow", "goal": 14, "post_goal": 14, "speed": 194.0, "gap": 152.0, "amp": 46.0,
		"hazards": ["stream", "stream", "mine", "bird"], "haz_chance": 0.65, "haz_min": 30.0, "haz_cool": 1, "max_trans": 132.0, "cloud_speed": 2.0,
		"cloud": Color(0.88, 0.94, 1.0),
		"hint": "Потоки воздуха: смотри на стрелки",
		"boss": {
			"name": "ЛЕДЯНОЙ ЛЕВИАФАН", "hp": 210, "spr": "boss2", "bullet": "bullet_boss2", "music": "music_boss2", "heart_t": 18.0,
			"orb": [195.0, 218.0, 240.0], "pause": [1.75, 1.45, 1.15], "amp": [115.0, 140.0, 165.0], "spd": [0.85, 1.1, 1.3],
			"missiles": [1, 1, 2], "mines_n": 2, "laser_t": 1.55, "burst_n": 4, "wall_half": 74.0, "wall_spd": 170.0,
			"pool": [["aimed", "spread", "aimed"], ["aimed", "spread", "fan", "mines", "missile", "blizzard"], ["fan", "burst", "missile", "laser", "wall", "mines", "blizzard"]],
		},
	},
	{
		"id": "storm", "art": "storm", "name": "ГРОЗА", "weather": "storm", "goal": 50, "speed": 202.0, "gap": 146.0, "amp": 55.0,
		"hazards": ["mine", "bomb", "bird", "missile"], "haz_chance": 0.6, "haz_min": 22.0, "haz_cool": 0, "max_trans": 130.0, "cloud_speed": 2.4,
		"cloud": Color(0.36, 0.34, 0.50),
	},
	{
		"id": "volcano", "art": "volcano", "name": "ВУЛКАН", "weather": "volcano", "goal": 52, "speed": 206.0, "gap": 144.0, "amp": 55.0,
		"hazards": ["flak", "flak", "mine", "bomb", "missile"], "haz_chance": 0.65, "haz_min": 22.0, "haz_cool": 0, "max_trans": 128.0, "cloud_speed": 1.6,
		"cloud": Color(0.34, 0.20, 0.20),
		"hint": "Лавовые бомбы летят снизу!",
	},
	{
		"id": "space", "art": "space", "name": "ЗВЁЗДНАЯ КРЕПОСТЬ", "weather": "space", "goal": 16, "post_goal": 16, "speed": 208.0, "gap": 152.0, "amp": 42.0, "pulse": 12.0,
		"hazards": ["spinner", "spinner", "mine", "missile", "bird"], "haz_chance": 0.65, "haz_min": 24.0, "haz_cool": 0, "max_trans": 128.0, "cloud_speed": 1.0,
		"cloud": Color(0.45, 0.36, 0.70),
		"hint": "Колонны дышат, вертушки крутятся",
		"boss": {
			"name": "ЗВЁЗДНЫЙ ДРЕДНОУТ", "hp": 260, "drones": true, "core": true, "spr": "boss3", "bullet": "bullet_boss3", "music": "music_boss3", "heart_t": 18.0,
			"orb": [200.0, 222.0, 245.0], "pause": [1.65, 1.35, 1.05], "amp": [118.0, 145.0, 170.0], "spd": [0.9, 1.15, 1.35],
			"missiles": [1, 1, 2], "mines_n": 2, "laser_t": 1.5, "burst_n": 4, "wall_half": 70.0, "wall_spd": 175.0,
			"pool": [["aimed", "spread", "fan"], ["aimed", "fan", "burst", "mines", "missile"], ["fan", "burst", "missile", "laser", "wall", "mines", "spray"]],
		},
	},
	{
		"id": "endless", "art": "storm", "name": "БЕСКОНЕЧНЫЙ РЕЖИМ", "weather": "storm", "endless": true, "goal": 1000000,
		"speed": 168.0, "gap": 166.0, "amp": 14.0,
		"hazards": [], "haz_chance": 0.35, "haz_min": 40.0, "haz_cool": 1, "max_trans": 138.0, "cloud_speed": 2.4,
		"cloud": Color(0.36, 0.34, 0.50),
	},
]

# ---- состояние ----
var state: int = S.MENU
var lvl: int = 0
var lives: int = 3
var passed_n: int = 0
var spawned: int = 0
var level_stars: Array = []   # по номеру уровня в LEVELS: 0 = не пройден, 1..3 = звёзды
var py: float = H * 0.5
var vy: float = 0.0
var invuln: float = 0.0
var holding: bool = false
var t: float = 0.0
var lock: float = 0.0
var travelled: float = 0.0
var last_gy: float = H * 0.5
var intro: float = 0.0
var shake: float = 0.0
var trail_t: float = 0.0
var last_stars: int = 0

var pipes: Array = []
var bombs: Array = []
var birds: Array = []
var missiles: Array = []
var hearts: Array = []
var trail: Array = []
var bursts: Array = []
var mines: Array = []
var tilt: float = 0.0           # наклон носа самолёта (рад.)
var bg_prev_art := ""           # плавная смена времени суток в бесконечном режиме
var bg_prev_weather := ""
var bg_prev_cloud := Color(1, 1, 1)
var bg_fade: float = 0.0
var stage_t: float = 0.0
var stage_name := ""
var flaks: Array = []          # лавовые бомбы / зенитные снаряды снизу
var spinners: Array = []       # вертушки
var streams: Array = []        # потоки воздуха
var events: Array = []         # запланированные усложнения
var next_pipe: Dictionary = {}
var play_t: float = 0.0        # игровое время (не идёт на паузе)
var last_cross_y: float = H * 0.5
var haz_cool: int = 0
# босс-файт и страницы выбора уровней
var cur_goal: int = 10         # сколько колонн в текущей части уровня
var final_part: bool = true    # true — в конце части будет финишная колонна
var boss_stage: int = 0        # 0 нет, 1 вступление, 2 бой, 3 босс побеждён
var boss_t: float = 0.0
var boss: Dictionary = {}
var scroll_mul: float = 1.0    # 1 — мир едет, меньше — замедлен (на время босса)
var bshots: Array = []         # снаряды босса
var drones: Array = []         # дроны-спутники последнего босса
var blizz_warn := 0.0          # метель (босс 6 уровня): предупреждение, затем ветер
var blizz_t := 0.0
var blizz_dir := 1.0
var pshots: Array = []         # пули самолёта
var btele: Array = []          # предупреждения атак (прицел, лазер, ракета)
var atk_queue: Array = []      # отложенные выстрелы серий
var atk_t: float = 0.0
var fire_t: float = 0.0
var boss_heart_t: float = 0.0
var prog_offset: int = 0        # сколько колонн пройдено в предыдущих частях уровня (для единой шкалы)
var endless: bool = false
var endless_best: int = 0
var draw_off := Vector2.ZERO
var checkpoint: int = 0        # 0 начало уровня, 1 начало боя, 2 после босса
var page: int = 0
var skin: int = 0               # выбранный цвет самолёта (номер в SKINS)
var page_f: float = 0.0
var press_pos := Vector2.ZERO
var sel_pending := false

# фон и погода
var clouds: Array = []
var bg_stars: Array = []
var rain: Array = []
var streaks: Array = []
var lightning_t: float = 3.0
var flash: float = 0.0
var bolt: PackedVector2Array = PackedVector2Array()
var bolt_t: float = 0.0

var font: Font
# настройки и звук
var music_vol := 0.7
var sfx_vol := 0.8
var shake_on := true
var drag_slider := ""
var reset_armed := 0.0
var SND := {}
var music_player: AudioStreamPlayer
var music_cur := ""
var sfx_players: Array = []
var TEX := {}
var pause_rect := Rect2(W - 44.0, 6.0, 34.0, 30.0)


func _ready() -> void:
	randomize()
	font = ThemeDB.fallback_font
	if ResourceLoader.exists("res://font.ttf"):
		font = load("res://font.ttf") as Font
	_load_art()
	for i in 10:
		clouds.append({"x": randf() * W, "y": randf_range(50.0, H - 200.0), "layer": i % 2, "kind": randi() % 2})
	for i in 50:
		bg_stars.append(Vector2(randf() * W, randf() * H * 0.7))
	for i in 110:
		rain.append(Vector2(randf() * (W + 60.0), randf() * H))
	for i in 14:
		streaks.append({"pos": Vector2(randf() * W, randf() * H), "len": randf_range(24.0, 60.0), "spd": randf_range(300.0, 500.0)})
	for i in LEVELS.size():
		level_stars.append(0)
	_load_all()
	_setup_audio()


func _load_art() -> void:
	var names: Array = ["plane", "prop_0", "prop_1", "bird_up", "bird_dn", "bomb", "heart", "star", "lock",
		"missile_0", "missile_1", "mine_0", "mine_1", "logo", "sparkle", "btn_play", "btn_small", "btn_endless", "menu_bg",
		"forest_far", "forest_near", "cloud_a", "cloud_b", "sun_clear", "sun_wind", "sun_sunset", "moon",
		"body_finish", "cap_finish", "boss_0", "boss_1", "boss_flash", "bullet_boss", "bullet_plane",
		"boss2_0", "boss2_1", "boss2_flash", "boss3_0", "boss3_1", "boss3_flash", "bullet_boss2", "bullet_boss3",
		"fireball", "spinner", "planet", "sun_snow", "sun_volcano"]
	for i in LEVELS.size():
		for p in ["bg", "hills_far", "hills_near", "ground", "body", "cap", "thumb"]:
			names.append("%s_%s" % [p, LEVELS[i].art])
	for n in names:
		TEX[n] = load("res://art/%s.png" % n)
	_make_skins()


func _make_skins() -> void:
	# Из красного plane.png делаем остальные цвета: меняем три красных оттенка на оттенки выбранного цвета.
	var src: Image = (TEX["plane"] as Texture2D).get_image()
	if src.is_compressed():
		src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var keys: Array = []
	for j in 3:
		keys.append(int(SKINS[0][1 + j].to_rgba32()))
	for k in SKINS.size():
		var img := Image.new()
		img.copy_from(src)
		if k > 0:
			for y in img.get_height():
				for x in img.get_width():
					var px: Color = img.get_pixel(x, y)
					var c := int(px.to_rgba32())
					for j in 3:
						if c == int(keys[j]):
							var nc: Color = SKINS[k][1 + j]
							nc.a = px.a
							img.set_pixel(x, y, nc)
							break
		TEX["plane_%d" % k] = ImageTexture.create_from_image(img)


func _load_all() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		var old := {"clear": "l0", "wind": "l1", "sunset": "l2", "rain": "l3", "storm": "l4"}   # старый формат сохранения
		for i in LEVELS.size():
			var lid := str(LEVELS[i].id)
			var fallback = cf.get_value("stars", str(old.get(lid, "")), 0)
			level_stars[i] = int(cf.get_value("stars", lid, fallback))
		music_vol = float(cf.get_value("settings", "music", 0.7))
		sfx_vol = float(cf.get_value("settings", "sfx", 0.8))
		endless_best = int(cf.get_value("progress", "endless_best", 0))
		skin = clampi(int(cf.get_value("settings", "skin", 0)), 0, SKINS.size() - 1)


func _save_all() -> void:
	var cf := ConfigFile.new()
	for i in LEVELS.size():
		cf.set_value("stars", str(LEVELS[i].id), level_stars[i])
	cf.set_value("settings", "music", music_vol)
	cf.set_value("settings", "sfx", sfx_vol)
	cf.set_value("settings", "skin", skin)
	cf.set_value("progress", "endless_best", endless_best)
	cf.save(SAVE_PATH)


func _setup_audio() -> void:
	for n in ["Music", "SFX"]:
		if AudioServer.get_bus_index(n) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	music_player.volume_db = -4.0
	add_child(music_player)
	music_player.finished.connect(_on_music_finished)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		sfx_players.append(p)
	for n in SOUNDS + MUSIC:
		for ext in ["ogg", "wav"]:
			var path := "res://audio/%s.%s" % [n, ext]
			if ResourceLoader.exists(path):
				var st: Resource = load(path)
				if st is AudioStreamOggVorbis:
					(st as AudioStreamOggVorbis).loop = true       # бесшовная петля
				SND[n] = st
				break
	_apply_volumes()


func _apply_volumes() -> void:
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_mute(mi, music_vol <= 0.001)
	AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(music_vol, 0.001)))
	AudioServer.set_bus_mute(si, sfx_vol <= 0.001)
	AudioServer.set_bus_volume_db(si, linear_to_db(maxf(sfx_vol, 0.001)))


func play_sfx(sound: String) -> void:
	if not SND.has(sound):
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = SND[sound]
			p.play()
			return


var music_want := ""
var music_tw: Tween


func _set_music(track: String) -> void:
	if track == music_want:
		return
	music_want = track
	if music_tw != null and music_tw.is_valid():
		music_tw.kill()
	if track == "" or music_cur == "" or not music_player.playing:
		_swap_music()
		music_player.volume_db = -4.0
		return
	# плавно гасим старую мелодию и включаем новую
	music_tw = create_tween()
	music_tw.tween_property(music_player, "volume_db", -40.0, 0.25)
	music_tw.tween_callback(_swap_music)
	music_tw.tween_property(music_player, "volume_db", -4.0, 0.35)


func _swap_music() -> void:
	music_cur = music_want
	if music_want == "" or not SND.has(music_want):
		music_player.stop()
		return
	music_player.stream = SND[music_want]
	music_player.play()


func _on_music_finished() -> void:
	if music_cur != "" and SND.has(music_cur):
		music_player.play()


func _music_for_state() -> String:
	match state:
		S.MENU, S.SELECT, S.SETTINGS, S.SKIN:
			return "music_menu"
		S.PLAY, S.PAUSE:
			var mcfg: Dictionary = LEVELS[lvl]
			if boss_stage > 0 and mcfg.has("boss"):
				return str(mcfg.boss.music)
			return str(ART_MUSIC.get(str(mcfg.art), "music_level"))
	return ""


func level_index(id: String) -> int:
	for i in LEVELS.size():
		if LEVELS[i].id == id:
			return i
	return -1


func slot_number(i: int) -> int:
	return SLOT_IDS.find(LEVELS[i].id) + 1


func _bc() -> Dictionary:
	return LEVELS[lvl].boss


func _boss_phase() -> int:
	var r := float(boss.hp) / float(boss.max)
	return 1 if r > 0.66 else (2 if r > 0.33 else 3)


func _start_boss() -> void:
	var bc: Dictionary = LEVELS[lvl].boss
	boss_stage = 1
	boss_t = 0.0
	checkpoint = 1
	boss = {"x": W + 160.0, "y": 310.0, "hp": int(bc.hp), "max": int(bc.hp), "flash": 0.0, "ph": 0.0, "amp": 0.0,
		"dead": false, "last": "", "pshown": 1, "weak": 0.0, "core_cd": 13.0, "drone_cd": 6.0}
	mines.clear()
	bombs.clear()
	birds.clear()
	missiles.clear()
	flaks.clear()
	spinners.clear()
	streams.clear()
	events.clear()
	for p in pipes:
		p.rt = 0.0
	play_sfx("warn")


func _update_boss(dt: float, plane: Rect2) -> void:
	boss_t += dt
	boss.flash = maxf(0.0, boss.flash - dt)
	if boss_stage == 1:
		boss.x = lerpf(boss.x, BOSS_X, 1.8 * dt)
		if boss_t > 3.0:
			boss_stage = 2
			boss_t = 0.0
			atk_t = 1.0
			fire_t = 0.0
			boss_heart_t = float(_bc().get("heart_t", 25.0))
		return
	if boss_stage == 3:
		_update_boss_defeat(dt)
		return
	# --- бой
	var ph := _boss_phase()
	if ph != int(boss.pshown):
		boss.pshown = ph
		play_sfx("warn")
		if shake_on:
			shake = 0.3
	var bcf := _bc()
	var amp_t: float = bcf.amp[ph - 1]
	var spd_t: float = bcf.spd[ph - 1]
	boss.amp = lerpf(boss.amp, amp_t, dt)
	boss.ph += spd_t * dt
	boss.y = 310.0 + sin(boss.ph) * boss.amp
	# самолёт стреляет сам
	fire_t -= dt
	if fire_t <= 0.0:
		fire_t = 0.22
		pshots.append(Vector2(PX + 30.0, py))
		play_sfx("shoot")
	var hurt := Rect2(boss.x - 74.0, boss.y - 42.0, 124.0, 84.0)
	for i in range(pshots.size() - 1, -1, -1):
		var s: Vector2 = pshots[i]
		s.x += 560.0 * dt
		pshots[i] = s
		var absorbed := false
		for d in drones:
			if Rect2(d.x - 14.0, d.y - 12.0, 28.0, 24.0).has_point(s):
				d.hp -= 1
				d.flash = 0.1
				burst(s, Color(0.6, 0.9, 1.0), 3)
				play_sfx("tick")
				pshots.remove_at(i)
				absorbed = true
				break
		if absorbed:
			continue
		if hurt.has_point(s):
			boss.hp -= 3 if float(boss.weak) > 0.0 else 1
			boss.flash = 0.1
			burst(s, Color(1.0, 0.9, 0.4), 3)
			play_sfx("tick")
			pshots.remove_at(i)
			if boss.hp <= 0:
				_boss_defeated()
				return
		elif s.x > W + 20.0:
			pshots.remove_at(i)
	# сердечко от босса, если игроку тяжело
	boss_heart_t -= dt
	if boss_heart_t <= 0.0:
		boss_heart_t = float(_bc().get("heart_t", 28.0))
		if lives < 3:
			hearts.append({"pos": Vector2(boss.x - 70.0, boss.y)})
	if blizz_warn > 0.0:
		blizz_warn -= dt
	elif blizz_t > 0.0:
		blizz_t -= dt
	if bcf.get("core", false):
		_update_core(dt)
	if bcf.get("drones", false):
		_update_drones(dt)
	_boss_attacks(dt, ph)
	_update_boss_shots(dt, plane)


func _boss_attacks(dt: float, ph: int) -> void:
	for i in range(atk_queue.size() - 1, -1, -1):
		var q: Dictionary = atk_queue[i]
		if boss_t >= q.at:
			_fire_queued(q)
			atk_queue.remove_at(i)
	for i in range(btele.size() - 1, -1, -1):
		var tl: Dictionary = btele[i]
		tl.t -= dt
		if tl.k == "laser" and tl.t > tl.lock:
			tl.y = lerpf(tl.y, clampf(py + float(tl.off), 90.0, 540.0), 5.0 * dt)      # прицел следит за самолётом, потом замирает
		elif tl.k == "lane" and tl.t <= 0.0:
			bshots.append({"k": "missile", "pos": Vector2(boss.x - BOSS_MUZZLE, tl.y), "vel": Vector2(-380.0, 0.0), "base": tl.y, "ph": 0.0})
		if tl.t <= 0.0:
			btele.remove_at(i)
	if float(boss.weak) > 0.0:
		return           # ядро открыто — босс не атакует
	atk_t -= dt
	if atk_t <= 0.0 and atk_queue.is_empty() and btele.is_empty():
		_pick_attack(ph)


# Механика 1: «открытое ядро». Раз в ~15 секунд босс на 4 секунды замирает и открывает ядро — урон ×3, атаки прекращаются.
func _update_core(dt: float) -> void:
	if float(boss.weak) > 0.0:
		boss.weak -= dt
		if float(boss.weak) <= 0.0:
			boss.weak = 0.0
			boss.core_cd = 15.0
			atk_t = 1.2
		return
	boss.core_cd -= dt
	if float(boss.core_cd) <= 0.0 and atk_queue.is_empty() and btele.is_empty():
		boss.weak = 4.0
		boss.drone_cd = 9.0
		for d in drones:
			burst(Vector2(d.x, d.y), Color(0.6, 0.9, 1.0), 8)
		drones.clear()
		play_sfx("heart")


# Механика 2: дроны-спутники. С 2-й фазы прилетают два дрона: стреляют в самолёт и перехватывают пули,
# летящие в босса. Их можно сбить (4 попадания); если не сбить, через 9 секунд они улетают.
func _update_drones(dt: float) -> void:
	if float(boss.weak) > 0.0:
		return
	if drones.is_empty():
		boss.drone_cd -= dt
		if float(boss.drone_cd) <= 0.0 and _boss_phase() >= 2:
			for i in 2:
				drones.append({"x": W + 30.0 + i * 40.0, "y": 150.0 + i * 340.0, "tx": 178.0 + i * 28.0, "ty": 190.0 + i * 260.0 + randf_range(-30.0, 30.0),
					"hp": 4, "t": 0.0, "flash": 0.0, "ph": randf() * TAU, "fire": 1.2 + i * 0.9})
			play_sfx("warn")
		return
	for i in range(drones.size() - 1, -1, -1):
		var d: Dictionary = drones[i]
		d.t += dt
		d.flash = maxf(0.0, float(d.flash) - dt)
		var gone := false
		if int(d.hp) <= 0:
			burst(Vector2(d.x, d.y), Color(1.0, 0.7, 0.3), 14)
			play_sfx("boom")
			gone = true
		elif float(d.t) < 9.0:
			d.x = move_toward(float(d.x), float(d.tx), 160.0 * dt)
			d.y = float(d.ty) + sin(float(d.t) * 2.0 + float(d.ph)) * 35.0
			d.fire = float(d.fire) - dt
			if float(d.fire) <= 0.0 and absf(float(d.x) - float(d.tx)) < 2.0:
				d.fire = 1.9
				var spd := 175.0
				var tt := maxf(0.2, (float(d.x) - PX) / spd)
				var vel := Vector2(-spd, clampf((py - float(d.y)) / tt, -spd * 0.6, spd * 0.6))
				bshots.append({"k": "orb", "pos": Vector2(float(d.x) - 12.0, float(d.y)), "vel": vel, "base": 0.0, "ph": 0.0})
				play_sfx("shoot")
		else:
			d.x = float(d.x) + 180.0 * dt
			if float(d.x) > W + 40.0:
				gone = true
		if gone:
			drones.remove_at(i)
			if drones.is_empty():
				boss.drone_cd = 11.0


func _pick_attack(ph: int) -> void:
	var bc := _bc()
	var pools: Array = bc.pool
	var pool: Array = pools[ph - 1]
	var pause: float = bc.pause[ph - 1]
	var kind: String = pool[randi() % pool.size()]
	var heavy := ["laser", "twin", "wall"]
	if kind == boss.last or (kind in heavy and boss.last in heavy):
		kind = pool[randi() % pool.size()]
	boss.last = kind
	var spd: float = bc.orb[ph - 1]
	var dur := 0.6
	match kind:
		"aimed":
			btele.append({"k": "charge", "t": 0.4, "y": 0.0})
			atk_queue.append({"at": boss_t + 0.4, "k": "orb", "aim": true, "spd": spd, "slope": 0.0})
			dur = 0.6
		"spread":
			btele.append({"k": "charge", "t": 0.5, "y": 0.0})
			for sl in [-0.4, 0.0, 0.4]:
				atk_queue.append({"at": boss_t + 0.5, "k": "orb", "aim": false, "spd": spd, "slope": sl})
			dur = 0.7
		"fan":
			btele.append({"k": "charge", "t": 0.5, "y": 0.0})
			for sl in [-0.6, -0.2, 0.2, 0.6]:
				atk_queue.append({"at": boss_t + 0.5, "k": "orb", "aim": false, "spd": spd, "slope": sl})
			dur = 0.7
		"spray":
			btele.append({"k": "charge", "t": 0.45, "y": 0.0})
			for j in 5:
				atk_queue.append({"at": boss_t + 0.45 + j * 0.2, "k": "orb", "aim": false, "spd": spd, "slope": randf_range(-0.5, 0.5)})
			dur = 1.4
		"burst":
			var bn: int = int(bc.burst_n)
			btele.append({"k": "charge", "t": 0.45, "y": 0.0})
			for j in bn:
				atk_queue.append({"at": boss_t + 0.45 + j * 0.22, "k": "orb", "aim": true, "spd": spd + 20.0, "slope": 0.0})
			dur = 1.3 + 0.22 * float(bn - 4)
		"mines":
			var mn: int = int(bc.mines_n)
			var yy: float = randf_range(130.0, 300.0) if mn == 2 else randf_range(100.0, 190.0)
			var step_a: float = 170.0 if mn == 2 else 125.0
			var step_b: float = 220.0 if mn == 2 else 150.0
			for j in mn:
				bshots.append({"k": "mine", "pos": Vector2(boss.x - 60.0, yy), "vel": Vector2(-130.0, 0.0), "base": yy, "ph": randf() * TAU})
				yy += randf_range(step_a, step_b)
			dur = 1.2
		"missile":
			var mc: int = int(bc.missiles[ph - 1])
			play_sfx("warn")
			btele.append({"k": "charge", "t": 0.7, "y": 0.0})
			for j in mc:
				atk_queue.append({"at": boss_t + 0.7 + j * 0.7, "k": "hmissile"})
			dur = 0.7 + 0.6 * float(mc)
		"laser":
			var lt: float = bc.laser_t
			play_sfx("warn")
			btele.append({"k": "laser", "t": lt, "lock": lt - 0.5, "off": 0.0, "y": clampf(py, 90.0, 540.0)})
			dur = 1.8
		"twin":
			var lt2: float = bc.laser_t
			var sgn := 1.0 if randf() < 0.5 else -1.0
			play_sfx("warn")
			btele.append({"k": "laser", "t": lt2, "lock": lt2 - 0.5, "off": 0.0, "y": clampf(py, 90.0, 540.0)})
			btele.append({"k": "laser", "t": lt2, "lock": lt2 - 0.5, "off": sgn * 120.0, "y": clampf(py + sgn * 120.0, 90.0, 540.0)})
			dur = 1.8
		"lane":
			play_sfx("warn")
			btele.append({"k": "lane", "t": 0.9, "y": clampf(py, 90.0, 540.0)})
			if ph == 3 and int(bc.hp) >= 290:
				var sg := 1.0 if py < 320.0 else -1.0
				btele.append({"k": "lane", "t": 1.1, "y": clampf(py + sg * 150.0, 90.0, 540.0)})
			dur = 1.4
		"blizzard":
			# Механика босса 6 уровня: метель. Сначала предупреждение со стрелками, потом ветер тянет самолёт вверх или вниз.
			play_sfx("warn")
			blizz_dir = 1.0 if randf() < 0.5 else -1.0
			blizz_warn = 1.1
			blizz_t = 3.6
			atk_queue.append({"at": boss_t + 1.9, "k": "orb", "aim": true, "spd": spd, "slope": 0.0})
			atk_queue.append({"at": boss_t + 3.3, "k": "orb", "aim": true, "spd": spd, "slope": 0.0})
			dur = 4.7
		"wall":
			var gy := clampf(py + randf_range(-120.0, 120.0), 170.0, 470.0)
			var gy2 := clampf(gy + randf_range(-100.0, 100.0), 170.0, 470.0)
			atk_queue.append({"at": boss_t, "k": "wall", "gy": gy, "half": float(bc.wall_half), "wspd": float(bc.wall_spd)})
			atk_queue.append({"at": boss_t + 0.95, "k": "wall", "gy": gy2, "half": float(bc.wall_half), "wspd": float(bc.wall_spd)})
			dur = 2.2
	atk_t = dur + pause


func _fire_queued(q: Dictionary) -> void:
	var mx: float = boss.x - BOSS_MUZZLE
	if q.k == "orb":
		var spd := float(q.spd)
		var vel := Vector2(-spd, spd * float(q.slope))
		if q.aim:
			var tt := maxf(0.2, (mx - PX) / spd)
			vel = Vector2(-spd, clampf((py - float(boss.y)) / tt, -spd * 0.6, spd * 0.6))
		bshots.append({"k": "orb", "pos": Vector2(mx, boss.y), "vel": vel, "base": 0.0, "ph": 0.0})
	elif q.k == "hmissile":
		# ракета вылетает из дула босса и доворачивает к самолёту, пока не подлетит близко
		bshots.append({"k": "missile", "pos": Vector2(mx, boss.y), "vel": Vector2(-260.0, 0.0), "base": 0.0, "ph": 0.0, "home": true})
		play_sfx("shoot")
	elif q.k == "wall":
		# стена пуль с проходом (у каждого босса уже) — всегда можно проскочить
		var y := 66.0
		while y < H - GROUND - 20.0:
			if absf(y - float(q.gy)) > float(q.half):
				bshots.append({"k": "orb", "pos": Vector2(boss.x - 20.0, y), "vel": Vector2(-float(q.wspd), 0.0), "base": 0.0, "ph": 0.0})
			y += 58.0


func _update_boss_shots(dt: float, plane: Rect2) -> void:
	for i in range(bshots.size() - 1, -1, -1):
		var b: Dictionary = bshots[i]
		b.pos = b.pos + b.vel * dt
		var hitrect := Rect2(b.pos.x - 6.0, b.pos.y - 6.0, 12.0, 12.0)
		if b.k == "mine":
			b.pos = Vector2(b.pos.x, b.base + sin(play_t * 2.0 + b.ph) * 8.0)
			hitrect = Rect2(b.pos.x - 11.0, b.pos.y - 11.0, 22.0, 22.0)
		elif b.k == "missile":
			if b.has("home") and b.pos.x > PX + 120.0:
				var want := clampf((py - float(b.pos.y)) * 3.0, -150.0, 150.0)
				b.vel = Vector2(b.vel.x, move_toward(float(b.vel.y), want, 420.0 * dt))
			hitrect = Rect2(b.pos.x - 26.0, b.pos.y - 6.0, 34.0, 12.0)
		if plane.intersects(hitrect):
			burst(b.pos, Color(1.0, 0.5, 0.3), 10)
			if b.k != "orb":
				play_sfx("boom")
			_hit()
			bshots.remove_at(i)
		elif b.pos.x < -60.0 or b.pos.y < -40.0 or b.pos.y > H + 40.0:
			bshots.remove_at(i)
	for tl in btele:
		if tl.k == "laser" and tl.t < 0.45 and tl.t > 0.0:
			if plane.intersects(Rect2(0.0, tl.y - 14.0, boss.x - BOSS_MUZZLE, 28.0)):
				_hit()


func _boss_defeated() -> void:
	boss_stage = 3
	boss_t = 0.0
	bshots.clear()
	pshots.clear()
	btele.clear()
	drones.clear()
	blizz_warn = 0.0
	blizz_t = 0.0
	atk_queue.clear()
	play_sfx("boom")
	if shake_on:
		shake = 0.5


func _update_boss_defeat(dt: float) -> void:
	if boss_t < 2.4 and int(boss_t * 9.0) != int((boss_t - dt) * 9.0):
		burst(Vector2(boss.x + randf_range(-60.0, 60.0), boss.y + randf_range(-35.0, 35.0)), Color(1.0, randf_range(0.4, 0.9), 0.2), 12)
		if int(boss_t * 9.0) % 3 == 0:
			play_sfx("boom")
	if boss_t >= 2.4 and not boss.dead:
		boss.dead = true
		flash = 1.0
		burst(Vector2(boss.x, boss.y), Color(1.0, 0.9, 0.5), 40)
		play_sfx("boom")
	if boss_t >= 3.4:
		_start_part_b()


func _start_part_b() -> void:
	var cfg: Dictionary = LEVELS[lvl]
	boss_stage = 0
	boss = {}
	final_part = true
	prog_offset = int(cfg.goal)
	cur_goal = int(cfg.post_goal)
	spawned = 0
	passed_n = 0
	next_pipe = {}
	events.clear()
	pipes.clear()
	haz_cool = 0
	checkpoint = 2
	last_gy = clampf(py, 200.0, 440.0)
	last_cross_y = last_gy
	travelled = 110.0
	lives = mini(3, lives + 1)
	intro = 0.0


func last_story_index() -> int:
	var last := -1
	for id in SLOT_IDS:
		if id != "":
			last = maxi(last, level_index(id))
	return last


func _endless_commit() -> void:
	if passed_n > endless_best:
		endless_best = passed_n
		_save_all()


# Бесконечный режим: за первые 25 колонн сложность дорастает до уровня 7 (ГРОЗА), дальше — ещё чуть жёстче.
func _endless_tune() -> void:
	var cfg: Dictionary = LEVELS[lvl]
	var n := float(passed_n)
	var k := clampf(n / 25.0, 0.0, 1.0)
	var extra := maxf(n - 25.0, 0.0)
	cfg.speed = lerpf(168.0, 202.0, k) + minf(extra * 0.25, 10.0)
	cfg.gap = lerpf(166.0, 146.0, k) - minf(extra * 0.12, 6.0)
	cfg.amp = lerpf(14.0, 55.0, k)
	cfg.max_trans = lerpf(138.0, 130.0, k) - minf(extra * 0.1, 4.0)
	var kinds: Array = []
	if n >= 3.0:
		kinds.append("mine")
	if n >= 8.0:
		kinds.append("bomb")
	if n >= 14.0:
		kinds.append("bird")
	if n >= 20.0:
		kinds.append("missile")
	if n >= 35.0:
		kinds.append("flak")
	if n >= 50.0:
		kinds.append("spinner")
	cfg.hazards = kinds
	cfg.haz_chance = lerpf(0.35, 0.62, k)
	cfg.haz_min = lerpf(40.0, 22.0, k)
	cfg.haz_cool = 1 if n < 25.0 else 0
	var sid: String = ENDLESS_STAGES[int(n / 20.0) % ENDLESS_STAGES.size()]
	var from_cfg: Dictionary = LEVELS[level_index(sid)]
	if str(cfg.art) != str(from_cfg.art):
		if passed_n > 0:
			bg_prev_art = str(cfg.art)
			bg_prev_weather = str(cfg.weather)
			bg_prev_cloud = cfg.cloud
			bg_fade = 1.0
			stage_name = str(ENDLESS_TITLES.get(str(from_cfg.art), ""))
			stage_t = 3.0
		else:
			bg_fade = 0.0
		cfg.art = from_cfg.art
		cfg.weather = from_cfg.weather
		cfg.cloud = from_cfg.cloud
		cfg.cloud_speed = from_cfg.cloud_speed


func is_unlocked(i: int) -> bool:
	return i == 0 or int(level_stars[i - 1]) > 0


func done_count() -> int:
	var n := 0
	for s in level_stars:
		if int(s) > 0:
			n += 1
	return n


# ------------------------------------------------------------------ ввод
func _input(event: InputEvent) -> void:
	# На телефоне касание эмулируется в мышь (настройка Godot по умолчанию).
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
	elif event is InputEventMouseMotion and drag_slider != "":
		_drag(event.position)
	elif event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		if event.pressed:
			_press(Vector2(-100.0, -100.0))
		else:
			_release(Vector2(-100.0, -100.0))


func _release(pos: Vector2) -> void:
	holding = false
	if drag_slider != "":
		drag_slider = ""
		play_sfx("click")
		_save_all()
	if sel_pending:
		sel_pending = false
		if state != S.SELECT or absf(page_f - float(page)) > 0.05:
			return
		var d := pos - press_pos
		if absf(d.x) > 50.0 and absf(d.x) > absf(d.y) * 1.4:
			_change_page(-1 if d.x > 0.0 else 1)       # свайп вправо — назад, влево — вперёд
		elif d.length() < 16.0:
			for b in get_buttons():
				if b.r.has_point(press_pos):
					_act(b.id)
					return


func _change_page(d: int) -> void:
	var np := clampi(page + d, 0, PAGES - 1)
	if np != page:
		page = np


func _drag(pos: Vector2) -> void:
	var v := clampf(roundf((pos.x - TRK_X) / TRK_W * 100.0) / 100.0, 0.0, 1.0)
	if drag_slider == "music":
		music_vol = v
	else:
		sfx_vol = v
	_apply_volumes()


func slider_rect(which: String) -> Rect2:
	return Rect2(24.0, 112.0, 312.0, 66.0) if which == "music" else Rect2(24.0, 186.0, 312.0, 66.0)


func _press(pos: Vector2) -> void:
	if state == S.PLAY:
		if pause_rect.has_point(pos):
			state = S.PAUSE
			holding = false
		else:
			holding = true
		return
	holding = false
	if lock > 0.0:
		return
	if state == S.MENU and pos.x < 0.0:
		_act("play")                   # пробел в меню
		return
	if state == S.SETTINGS:
		for k in ["music", "sfx"]:
			if slider_rect(k).has_point(pos):
				drag_slider = k
				_drag(pos)
				return
	if state == S.SELECT:
		press_pos = pos                # в списке уровней действие — на отпускании (чтобы работал свайп)
		sel_pending = true
		return
	for b in get_buttons():
		if b.r.has_point(pos):
			_act(b.id)
			return


func _act(id: String) -> void:
	lock = 0.2
	play_sfx("click")
	if id == "play":
		state = S.SELECT
	elif id == "settings":
		state = S.SETTINGS
		reset_armed = 0.0
	elif id == "skin_menu":
		state = S.SKIN
	elif id.begins_with("skin"):
		skin = clampi(int(id.substr(4)), 0, SKINS.size() - 1)
		_save_all()
	elif id == "reset":
		if reset_armed > 0.0:
			for i in level_stars.size():
				level_stars[i] = 0
			reset_armed = 0.0
			_save_all()
		else:
			reset_armed = 3.0
	elif id == "back":
		state = S.MENU
	elif id == "endless":
		start_level(level_index("endless"))
	elif id == "menu":
		if endless:
			_endless_commit()
			state = S.MENU
		else:
			state = S.SELECT
			page = clampi(int(SLOT_IDS.find(LEVELS[lvl].id) / 3.0), 0, PAGES - 1)
			page_f = float(page)
	elif id == "retry":
		start_level(lvl)       # всегда с самого начала уровня (в том числе после поражения на боссе)
	elif id == "next":
		start_level(lvl + 1)
	elif id == "resume":
		state = S.PLAY
	elif id == "pg_prev":
		_change_page(-1)
	elif id == "pg_next":
		_change_page(1)
	elif id.begins_with("slot"):
		var li := level_index(SLOT_IDS[int(id.substr(4))])
		if li >= 0 and is_unlocked(li):
			start_level(li)


func get_buttons() -> Array:
	var b: Array = []
	match state:
		S.MENU:
			b.append({"id": "play", "r": Rect2(36.0, 338.0, 288.0, 66.0), "label": "ИГРАТЬ"})
			b.append({"id": "endless", "r": Rect2(36.0, 414.0, 288.0, 56.0), "label": ""})
			b.append({"id": "skin_menu", "r": Rect2(36.0, 480.0, 138.0, 62.0), "label": "САМОЛЁТ"})
			b.append({"id": "settings", "r": Rect2(186.0, 480.0, 138.0, 62.0), "label": "НАСТРОЙКИ"})
		S.SKIN:
			for k in SKINS.size():
				b.append({"id": "skin%d" % k, "r": Rect2(36.0 + (k % 4) * 74.0, 290.0 + floorf(k / 4.0) * 78.0, 66.0, 70.0), "label": ""})
			b.append({"id": "back", "r": Rect2(100.0, 560.0, 160.0, 48.0), "label": "НАЗАД"})
		S.SETTINGS:
			b.append({"id": "reset", "r": Rect2(36.0, 300.0, 288.0, 56.0), "label": ""})
			b.append({"id": "back", "r": Rect2(100.0, 556.0, 160.0, 52.0), "label": "НАЗАД"})
		S.SELECT:
			for k in 3:
				var slot := page * 3 + k
				b.append({"id": "slot%d" % slot, "r": Rect2(30.0, 100.0 + k * 122.0, 300.0, 112.0), "label": ""})
			b.append({"id": "pg_prev", "r": Rect2(24.0, 490.0, 64.0, 52.0), "label": ""})
			b.append({"id": "pg_next", "r": Rect2(272.0, 490.0, 64.0, 52.0), "label": ""})
			b.append({"id": "back", "r": Rect2(100.0, 574.0, 160.0, 44.0), "label": "НАЗАД"})
		S.PAUSE:
			b.append({"id": "resume", "r": Rect2(44.0, 346.0, 128.0, 44.0), "label": "ИГРАТЬ"})
			b.append({"id": "menu", "r": Rect2(188.0, 346.0, 128.0, 44.0), "label": "МЕНЮ" if endless else "УРОВНИ"})
		S.CLEAR:
			b.append({"id": "next", "r": Rect2(44.0, 346.0, 128.0, 44.0), "label": "ДАЛЬШЕ"})
			b.append({"id": "menu", "r": Rect2(188.0, 346.0, 128.0, 44.0), "label": "МЕНЮ" if endless else "УРОВНИ"})
		S.OVER:
			b.append({"id": "retry", "r": Rect2(44.0, 346.0, 128.0, 44.0), "label": "ЕЩЁ РАЗ"})
			b.append({"id": "menu", "r": Rect2(188.0, 346.0, 128.0, 44.0), "label": "МЕНЮ" if endless else "УРОВНИ"})
		S.WIN:
			b.append({"id": "menu", "r": Rect2(100.0, 346.0, 160.0, 44.0), "label": "МЕНЮ" if endless else "УРОВНИ"})
	return b


func start_level(n: int, cp: int = 0) -> void:
	lvl = n
	var cfg: Dictionary = LEVELS[n]
	pipes.clear()
	bombs.clear()
	birds.clear()
	missiles.clear()
	hearts.clear()
	mines.clear()
	flaks.clear()
	spinners.clear()
	streams.clear()
	tilt = 0.0
	bg_fade = 0.0
	stage_t = 0.0
	events.clear()
	trail.clear()
	bursts.clear()
	bshots.clear()
	pshots.clear()
	btele.clear()
	drones.clear()
	blizz_warn = 0.0
	blizz_t = 0.0
	atk_queue.clear()
	next_pipe = {}
	boss = {}
	boss_stage = 0
	scroll_mul = 1.0
	cur_goal = int(cfg.goal)
	final_part = not cfg.has("boss")
	endless = cfg.has("endless")
	prog_offset = 0
	checkpoint = 0
	play_t = 0.0
	haz_cool = 0
	last_cross_y = H * 0.5
	py = H * 0.5
	vy = 0.0
	lives = 3
	passed_n = 0
	spawned = 0
	last_gy = H * 0.5
	invuln = 0.0
	travelled = 140.0
	intro = 2.5
	holding = false
	state = S.PLAY
	lock = 0.3
	if cp == 1 and cfg.has("boss"):      # после поражения в бою — сразу к боссу
		spawned = cur_goal
		passed_n = cur_goal
		intro = 0.0
		_start_boss()
	elif cp == 2 and cfg.has("boss"):    # после победы над боссом — сразу ко второй части
		_start_part_b()
		lives = 3
		intro = 0.0
	if endless:
		_endless_tune()


# ------------------------------------------------------------------ логика
func _process(dt: float) -> void:
	t += dt
	lock = maxf(0.0, lock - dt)
	shake = maxf(0.0, shake - dt)
	reset_armed = maxf(0.0, reset_armed - dt)
	page_f = move_toward(page_f, float(page), dt * 7.0)
	_set_music(_music_for_state())
	var bg_idx := 0 if (state == S.MENU or state == S.SELECT or state == S.SETTINGS or state == S.SKIN) else lvl
	_update_background(dt, LEVELS[bg_idx])
	_update_particles(dt)
	if state == S.PLAY:
		_update_play(dt)
	queue_redraw()


func _update_background(dt: float, cfg: Dictionary) -> void:
	bg_fade = maxf(0.0, bg_fade - dt / 4.0)
	stage_t = maxf(0.0, stage_t - dt)
	for c in clouds:
		c.x -= (10.0 + 18.0 * c.layer) * cfg.cloud_speed * dt
		if c.x < -130.0:
			c.x = W + 20.0
			c.y = randf_range(50.0, H - 200.0)
	var weather: String = cfg.weather
	if weather == "rain" or weather == "storm":
		for i in rain.size():
			var r: Vector2 = rain[i]
			r += Vector2(-45.0, 430.0) * dt
			if r.y > H:
				r = Vector2(randf() * (W + 60.0), -10.0)
			rain[i] = r
	if weather == "snow":
		for i in rain.size():
			var r: Vector2 = rain[i]
			r += Vector2(-70.0, 80.0 + (i % 4) * 14.0) * dt
			if r.y > H or r.x < -12.0:
				r = Vector2(randf() * (W + 260.0), -10.0)
			rain[i] = r
	elif weather == "volcano":
		for i in rain.size():
			var r: Vector2 = rain[i]
			r += Vector2(-35.0, -(50.0 + (i % 5) * 16.0)) * dt
			if r.y < -10.0 or r.x < -12.0:
				r = Vector2(randf() * (W + 120.0), H + 10.0)
			rain[i] = r
	elif weather == "space":
		for i in rain.size():
			var r: Vector2 = rain[i]
			r.x -= (50.0 + (i % 6) * 45.0) * dt
			if r.x < -4.0:
				r = Vector2(W + 4.0, randf() * H)
			rain[i] = r
	if weather == "wind":
		for s in streaks:
			s.pos = s.pos + Vector2(-s.spd * dt, 0.0)
			if s.pos.x < -80.0:
				s.pos = Vector2(W + randf() * 60.0, randf() * H)
	if weather == "storm":
		lightning_t -= dt
		if lightning_t <= 0.0:
			lightning_t = randf_range(2.5, 6.0)
			flash = 1.0
			bolt_t = 0.28
			bolt = PackedVector2Array()
			var bx := randf_range(40.0, W - 40.0)
			var by := 0.0
			bolt.append(Vector2(bx, by))
			while by < H * 0.7:
				by += randf_range(30.0, 60.0)
				bx += randf_range(-30.0, 30.0)
				bolt.append(Vector2(bx, by))
	flash = maxf(0.0, flash - dt * 3.0)
	bolt_t = maxf(0.0, bolt_t - dt)


func _update_particles(dt: float) -> void:
	for i in range(trail.size() - 1, -1, -1):
		var p: Dictionary = trail[i]
		p.pos = p.pos + Vector2(-LEVELS[lvl].speed * dt, 0.0)
		p.life -= dt
		if p.life <= 0.0:
			trail.remove_at(i)
	for i in range(bursts.size() - 1, -1, -1):
		var p: Dictionary = bursts[i]
		p.pos = p.pos + p.vel * dt
		p.vel = p.vel + Vector2(0.0, 220.0 * dt)
		p.life -= dt
		if p.life <= 0.0:
			bursts.remove_at(i)


func burst(pos: Vector2, col: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := randf_range(40.0, 150.0)
		bursts.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "life": randf_range(0.35, 0.8), "col": col})


func _update_play(dt: float) -> void:
	var cfg: Dictionary = LEVELS[lvl]
	var base_sp: float = cfg.speed
	intro = maxf(0.0, intro - dt)
	play_t += dt
	# на время босса мир почти останавливается, после босса разгоняется обратно
	scroll_mul = move_toward(scroll_mul, 0.15 if boss_stage > 0 else 1.0, dt * 0.8)
	var sp := base_sp * scroll_mul

	# --- самолёт: держишь — вверх, отпустил — падает
	if holding:
		vy -= 1000.0 * dt
	else:
		vy += 750.0 * dt
	if cfg.weather == "wind":
		vy += sin(play_t * 0.7) * 250.0 * dt     # порывы ветра
	for sd in streams:                           # потоки воздуха: вверх (dir < 0) или вниз (dir > 0)
		if PX + 14.0 > float(sd.x) and PX - 14.0 < float(sd.x) + float(sd.w):
			vy += float(sd.dir) * 560.0 * dt
	if blizz_warn <= 0.0 and blizz_t > 0.0:      # метель на босс-файте: ветер тянет вверх или вниз
		vy += blizz_dir * 400.0 * dt
	vy = clampf(vy, -250.0, 300.0)
	py += vy * dt
	tilt = lerpf(tilt, clampf(vy / 260.0, -1.0, 1.0) * 0.45, minf(1.0, dt * 12.0))     # нос вверх при подъёме, вниз при падении
	invuln -= dt
	if py < 12.0:
		py = 12.0
		vy = 0.0
	if py > H - GROUND - 6.0:
		py = H - GROUND - 6.0
		_hit()
		vy = -260.0

	trail_t -= dt
	if trail_t <= 0.0:
		trail_t = 0.045
		trail.append({"pos": Vector2(PX - 26.0, py + 3.0), "life": 0.6})

	var plane := Rect2(PX - 14.0, py - 6.0, 28.0, 12.0)

	# --- появление колонн (не во время босса)
	if spawned < cur_goal and boss_stage == 0 and scroll_mul > 0.999:
		travelled += base_sp * dt
		if travelled >= 215.0:
			travelled -= 215.0
			_spawn_pipe(cfg)

	# --- запланированные усложнения (всегда в промежутках между колоннами)
	for i in range(events.size() - 1, -1, -1):
		var e: Dictionary = events[i]
		if play_t >= e.t:
			_spawn_hazard(e, sp, play_t - e.t)
			events.remove_at(i)

	# --- колонны
	for i in range(pipes.size() - 1, -1, -1):
		var p: Dictionary = pipes[i]
		p.x -= sp * dt
		p.cy = p.gy + sin(play_t * 1.6 + p.ph) * p.amp
		if float(p.pulse) > 0.0:
			p.gap = float(p.gap0) + sin(play_t * 2.4 + float(p.ph)) * float(p.pulse)
		var retracting: bool = p.has("rt")
		if retracting:
			p.rt += dt                    # колонна уезжает вверх и вниз
		else:
			var half: float = p.gap * 0.5
			var top := Rect2(p.x - 4.0, -60.0, PIPE_W + 8.0, p.cy - half + 60.0)
			var bot := Rect2(p.x - 4.0, p.cy + half, PIPE_W + 8.0, H)
			if plane.intersects(top) or plane.intersects(bot):
				_hit()
		if not p.passed and p.x + PIPE_W < PX - 14.0:
			p.passed = true
			passed_n += 1
			if not p.finish:
				play_sfx("pass")
			if endless:
				_endless_tune()
			if p.finish:
				_finish_level()
				return
			if not final_part and passed_n >= cur_goal:
				_start_boss()
		if p.x < -PIPE_W - 20.0 or (retracting and p.rt > 1.8):
			pipes.remove_at(i)

	# --- босс
	if boss_stage > 0:
		_update_boss(dt, plane)
		if state != S.PLAY:
			return

	# --- воздушные мины: висят на месте и слегка покачиваются
	for i in range(mines.size() - 1, -1, -1):
		var m: Dictionary = mines[i]
		m.x -= sp * dt
		m.y = m.base + sin(play_t * 2.0 + m.ph) * 8.0
		if plane.intersects(Rect2(m.x - 11.0, m.y - 11.0, 22.0, 22.0)):
			play_sfx("boom")
			burst(Vector2(m.x, m.y), Color(1.0, 0.6, 0.2), 14)
			_hit()
			mines.remove_at(i)
		elif m.x < -40.0:
			mines.remove_at(i)

	# --- потоки воздуха: едут вместе с миром
	for i in range(streams.size() - 1, -1, -1):
		var sd: Dictionary = streams[i]
		sd.x -= sp * dt
		if float(sd.x) + float(sd.w) < -10.0:
			streams.remove_at(i)

	# --- вертушки: крутятся на месте, лопасти опасны по всей длине
	for i in range(spinners.size() - 1, -1, -1):
		var spn: Dictionary = spinners[i]
		spn.x -= sp * dt
		spn.y = float(spn.base) + sin(play_t * 2.0 + float(spn.ph)) * 8.0
		var ang: float = play_t * 3.4 + float(spn.ph)
		var cen := Vector2(float(spn.x), float(spn.y))
		var dirv := Vector2(cos(ang), sin(ang))
		var touched := false
		for k in range(-5, 6):
			if plane.grow(3.0).has_point(cen + dirv * (k * 6.0)):
				touched = true
				break
		if touched:
			play_sfx("boom")
			burst(cen, Color(1.0, 0.6, 0.2), 10)
			_hit()
		if float(spn.x) < -50.0:
			spinners.remove_at(i)

	# --- лавовые бомбы: летят снизу вверх (вместе с миром)
	for i in range(flaks.size() - 1, -1, -1):
		var fk: Dictionary = flaks[i]
		fk.pos = fk.pos + Vector2(-sp * dt, float(fk.v) * dt)
		var fpos: Vector2 = fk.pos
		if plane.intersects(Rect2(fpos.x - 9.0, fpos.y - 12.0, 18.0, 24.0)):
			play_sfx("boom")
			burst(fpos, Color(1.0, 0.6, 0.2), 12)
			_hit()
			flaks.remove_at(i)
		elif fpos.y < -40.0 or fpos.x < -30.0:
			flaks.remove_at(i)

	# --- падающие бомбы: падают отвесно (вместе с миром) и взрываются о землю
	for i in range(bombs.size() - 1, -1, -1):
		var b: Dictionary = bombs[i]
		b.pos = b.pos + Vector2(-sp * dt, b.v * dt)
		if plane.intersects(Rect2(b.pos.x - 10.0, b.pos.y - 10.0, 20.0, 20.0)):
			play_sfx("boom")
			burst(b.pos, Color(1.0, 0.6, 0.2), 12)
			_hit()
			bombs.remove_at(i)
		elif b.pos.y > H - GROUND - 8.0:
			burst(b.pos, Color(1.0, 0.7, 0.3), 8)
			bombs.remove_at(i)
		elif b.pos.x < -30.0:
			bombs.remove_at(i)

	# --- птицы: летят по ровной волне навстречу
	for i in range(birds.size() - 1, -1, -1):
		var b: Dictionary = birds[i]
		var nx: float = b.pos.x - (sp + BIRD_EXTRA) * dt
		b.pos = Vector2(nx, b.base + sin(3.2 * (play_t - b.t_mid)) * BIRD_WAVE)
		if plane.intersects(Rect2(b.pos.x - 16.0, b.pos.y - 8.0, 32.0, 16.0)):
			burst(b.pos, Color(0.85, 0.5, 0.2), 10)
			_hit()
			birds.remove_at(i)
		elif b.pos.x < -40.0:
			birds.remove_at(i)

	# --- ракеты: «!» и линия прицела, потом пуск по этой же линии (без наведения)
	for i in range(missiles.size() - 1, -1, -1):
		var m: Dictionary = missiles[i]
		if not m.fired:
			m.warn -= dt
			if m.warn <= 0.0:
				m.fired = true
		else:
			m.x -= (sp + MISSILE_EXTRA) * dt
			if plane.intersects(Rect2(m.x - 26.0, m.y - 6.0, 34.0, 12.0)):
				play_sfx("boom")
				burst(Vector2(m.x, m.y), Color(1.0, 0.4, 0.2), 14)
				_hit()
				missiles.remove_at(i)
			elif m.x < -60.0:
				missiles.remove_at(i)

	# --- сердечки
	for i in range(hearts.size() - 1, -1, -1):
		var h: Dictionary = hearts[i]
		h.pos = h.pos + Vector2(-maxf(sp, 110.0) * dt, 0.0)
		if plane.intersects(Rect2(h.pos.x - 13.0, h.pos.y - 12.0, 26.0, 24.0)):
			lives = mini(3, lives + 1)
			play_sfx("heart")
			burst(h.pos, Color(1.0, 0.45, 0.55), 10)
			hearts.remove_at(i)
		elif h.pos.x < -30.0:
			hearts.remove_at(i)


func _roll_pipe(cfg: Dictionary, is_last: bool, t_cross: float) -> Dictionary:
	var gap: float = cfg.gap
	var amp: float = cfg.amp
	var pulse: float = float(cfg.get("pulse", 0.0))
	if is_last:
		return {"gy": H * 0.5, "gap": gap + 55.0, "amp": 0.0, "ph": 0.0, "finish": true, "cross_y": H * 0.5, "pulse": 0.0}
	var margin := gap * 0.5 + amp + pulse + 40.0
	var best: Dictionary = {}
	for i in 24:
		var gy := clampf(last_gy + randf_range(-150.0, 150.0), margin, H - margin - GROUND)
		var ph := randf() * TAU
		var cy := gy + sin(t_cross * 1.6 + ph) * amp
		best = {"gy": gy, "gap": gap, "amp": amp, "ph": ph, "finish": false, "cross_y": cy, "pulse": pulse}
		if absf(cy - last_cross_y) <= float(cfg.max_trans):
			break
	last_gy = best.gy
	return best


func _spawn_pipe(cfg: Dictionary) -> void:
	var sp: float = cfg.speed
	# момент, когда эта колонна окажется ровно на самолёте
	var t_cross := play_t + (W + 30.0 - (PX - 22.0)) / sp
	if next_pipe.is_empty():
		next_pipe = _roll_pipe(cfg, final_part and spawned + 1 >= cur_goal, t_cross)
	var cur: Dictionary = next_pipe
	spawned += 1
	last_cross_y = cur.cross_y
	pipes.append({"x": W + 30.0, "gy": cur.gy, "cy": cur.gy, "art": str(cfg.art), "gap": cur.gap, "gap0": cur.gap, "pulse": cur.pulse, "amp": cur.amp, "ph": cur.ph, "passed": false, "finish": cur.finish})
	if not cur.finish and lives < 3 and randf() < 0.3:
		hearts.append({"pos": Vector2(W + 30.0 + PIPE_W * 0.5, cur.gy)})
	if spawned < cur_goal:
		var t_next := t_cross + 215.0 / sp
		next_pipe = _roll_pipe(cfg, final_part and spawned + 1 >= cur_goal, t_next)
		_schedule_hazard(cfg, t_cross, cur.cross_y, t_next, next_pipe.cross_y)
	else:
		next_pipe = {}


func _schedule_hazard(cfg: Dictionary, t_a: float, y_a: float, t_b: float, y_b: float) -> void:
	var kinds: Array = cfg.hazards
	if kinds.is_empty() or spawned < 3 or spawned > cur_goal - 2:
		return                         # первые колонны и подход к финишу — без усложнений
	if haz_cool > 0:
		haz_cool -= 1
		return
	if randf() > float(cfg.haz_chance) or absf(y_a - y_b) > 110.0:
		return                         # на крутых переходах между проёмами усложнений нет
	var sp: float = cfg.speed
	var t_mid := (t_a + t_b) * 0.5
	var kind: String = kinds[randi() % kinds.size()]
	if kind == "stream":
		# поток воздуха на всю высоту экрана, посреди промежутка между колоннами
		haz_cool = int(cfg.haz_cool)
		var sw := 70.0
		var sx := W + 40.0
		events.append({"t": t_mid - (sx + sw * 0.5 - PX) / sp, "kind": "stream", "x": sx, "w": sw, "dir": 1.0 if randf() < 0.5 else -1.0})
		return
	var y_mid := (y_a + y_b) * 0.5
	var hmin: float = float(cfg.haz_min)
	if kind == "spinner":
		hmin = maxf(hmin, 58.0)
	var off := randf_range(hmin, 90.0)
	var yc := y_mid + off if randf() < 0.5 else y_mid - off
	if yc < 80.0 or yc > H - GROUND - 80.0:
		yc = 2.0 * y_mid - yc
	if yc < 80.0 or yc > H - GROUND - 80.0:
		return
	if kind == "bomb" and yc > 380.0:
		kind = "mine"
	if kind == "flak" and yc < 260.0:
		kind = "mine"
	haz_cool = int(cfg.haz_cool)
	match kind:
		"mine":
			var x0 := W + 40.0
			events.append({"t": t_mid - (x0 - PX) / sp, "kind": "mine", "x": x0, "y": yc, "ph": randf() * TAU})
		"bomb":
			var x0 := 340.0
			var fall_t := (x0 - PX) / sp
			events.append({"t": t_mid - fall_t, "kind": "bomb", "x": x0, "v": (yc + 20.0) / fall_t})
		"bird":
			var x0 := W + 30.0
			events.append({"t": t_mid - (x0 - PX) / (sp + BIRD_EXTRA), "kind": "bird", "x": x0, "y": yc, "t_mid": t_mid})
		"missile":
			var flight := (W + 30.0 - PX) / (sp + MISSILE_EXTRA)
			events.append({"t": t_mid - flight - MISSILE_WARN, "kind": "missile", "y": yc})
		"flak":
			var x0 := 340.0
			var fall_t := (x0 - PX) / sp
			events.append({"t": t_mid - fall_t, "kind": "flak", "x": x0, "v": (yc - (H - 4.0)) / fall_t})
		"spinner":
			var x0 := W + 50.0
			events.append({"t": t_mid - (x0 - PX) / sp, "kind": "spinner", "x": x0, "y": yc, "ph": randf() * TAU})


func _spawn_hazard(e: Dictionary, sp: float, late: float) -> void:
	match e.kind:
		"mine":
			mines.append({"x": e.x - sp * late, "base": e.y, "y": e.y, "ph": e.ph})
		"bomb":
			bombs.append({"pos": Vector2(e.x - sp * late, -20.0 + e.v * late), "v": e.v})
		"bird":
			birds.append({"pos": Vector2(e.x - (sp + BIRD_EXTRA) * late, e.y), "base": e.y, "t_mid": e.t_mid})
		"missile":
			play_sfx("warn")
			missiles.append({"x": W + 30.0, "y": e.y, "warn": MISSILE_WARN - late, "fired": false})
		"stream":
			streams.append({"x": e.x - sp * late, "w": e.w, "dir": e.dir})
		"spinner":
			spinners.append({"x": e.x - sp * late, "base": e.y, "y": e.y, "ph": e.ph})
		"flak":
			var y0 := H - 4.0
			flaks.append({"pos": Vector2(e.x - sp * late, y0 + e.v * late), "v": e.v})
			burst(Vector2(e.x, y0 - 6.0), Color(1.0, 0.6, 0.2), 6)


func _hit() -> void:
	if invuln > 0.0 or state != S.PLAY:
		return
	lives -= 1
	invuln = 1.5
	vy = -200.0
	if shake_on:
		shake = 0.25
	burst(Vector2(PX, py), Color(1.0, 0.85, 0.3), 10)
	if lives <= 0:
		play_sfx("over")
		if endless:
			_endless_commit()
		state = S.OVER
		lock = 0.6
		holding = false
	else:
		play_sfx("hit")


func _finish_level() -> void:
	last_stars = clampi(lives, 1, 3)
	if last_stars > int(level_stars[lvl]):
		level_stars[lvl] = last_stars
		_save_all()
	play_sfx("clear")
	state = S.WIN if lvl == last_story_index() else S.CLEAR
	lock = 0.5
	holding = false


# ------------------------------------------------------------------ рисование: утилиты
func txt(s: String, x: float, y: float, w: float, size: int = 18, col: Color = Color(1, 1, 1), al: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var o := 3 if size >= 18 else 2
	draw_string_outline(font, Vector2(x, y), s, al, w, size, o, Color(0.04, 0.06, 0.18, 0.9 * col.a))
	draw_string(font, Vector2(x, y), s, al, w, size, col)


func panel(r: Rect2, outline: Color = Color(1, 1, 1), alpha: float = 0.86) -> void:
	draw_rect(r, Color(0.05, 0.07, 0.18, alpha))
	draw_rect(r, outline, false, 4.0)


func button(r: Rect2, label: String, col: Color) -> void:
	panel(r, col, 0.95)
	txt(label, r.position.x, r.position.y + 29.0, r.size.x, 17, col)


# ------------------------------------------------------------------ рисование: фон
func tspr(name: String, pos: Vector2, s: float = 3.0, tint: Color = Color(1, 1, 1, 1)) -> void:
	var tex: Texture2D = TEX[name]
	draw_texture_rect(tex, Rect2(pos.floor(), tex.get_size() * s), false, tint)


func tcenter(name: String, center: Vector2, s: float = 3.0, tint: Color = Color(1, 1, 1, 1)) -> void:
	var tex: Texture2D = TEX[name]
	tspr(name, center - tex.get_size() * s * 0.5, s, tint)


func draw_hills_tex(name: String, speed: float, bottom: float = H - GROUND, tint: Color = Color(1, 1, 1, 1)) -> void:
	var tex: Texture2D = TEX[name]
	var off := floorf(fposmod(t * speed, 360.0))
	var y := bottom - tex.get_height()
	draw_texture(tex, Vector2(-off, y), tint)
	draw_texture(tex, Vector2(360.0 - off, y), tint)


func draw_clouds(cfg: Dictionary) -> void:
	var ctint: Color = cfg.cloud
	if bg_fade > 0.0 and bg_prev_art != "":
		ctint = bg_prev_cloud.lerp(ctint, 1.0 - bg_fade)
	for c in clouds:
		var far: bool = c.layer == 0
		var tint := ctint * Color(1, 1, 1, 0.65 if far else 0.95)
		tspr("cloud_a" if c.kind == 0 else "cloud_b", Vector2(c.x, c.y), 3.0 if far else 4.0, tint)


func draw_menu_background() -> void:
	draw_texture(TEX["menu_bg"], Vector2.ZERO)
	for i in 14:
		var s: Vector2 = bg_stars[i]
		draw_rect(Rect2(s.floor(), Vector2(2, 2)), Color(1, 1, 1, 0.3 + 0.3 * sin(t * 2.0 + i)))
	tcenter("sun_clear", Vector2(285, 62), 3.0)
	draw_clouds(LEVELS[0])
	draw_hills_tex("forest_far", 5.0, H)
	draw_hills_tex("forest_near", 12.0, H)


func draw_background(cfg: Dictionary, _idx: int) -> void:
	var fading := bg_fade > 0.0 and bg_prev_art != ""
	var k := 1.0 - bg_fade
	if fading:                                   # плавный переход одного времени суток в другое
		_draw_sky(bg_prev_art, bg_prev_weather, 1.0)
		_draw_sky(str(cfg.art), str(cfg.weather), k)
	else:
		_draw_sky(str(cfg.art), str(cfg.weather), 1.0)
	# молния
	if bolt_t > 0.0 and bolt.size() > 1:
		draw_polyline(bolt, Color(1, 1, 1, 0.9), 5.0)
		draw_polyline(bolt, Color(1.0, 0.95, 0.5), 2.0)
	draw_clouds(cfg)
	if fading:
		_draw_land(bg_prev_art, 1.0)
		_draw_land(str(cfg.art), k)
	else:
		_draw_land(str(cfg.art), 1.0)


func _draw_sky(art: String, weather: String, a: float) -> void:
	var tint := Color(1, 1, 1, a)
	draw_texture(TEX["bg_%s" % art], Vector2.ZERO, tint)
	if weather == "clear":
		tcenter("sun_clear", Vector2(275, 120), 3.0, tint)
	elif weather == "wind":
		tcenter("sun_wind", Vector2(80, 110), 3.0, tint)
	elif weather == "sunset":
		tcenter("sun_sunset", Vector2(110, 400), 4.0, tint)
	elif weather == "night":
		tcenter("moon", Vector2(80, 95), 3.0, tint)
	elif weather == "snow":
		tcenter("sun_snow", Vector2(275, 110), 3.0, tint)
	elif weather == "volcano":
		tcenter("sun_volcano", Vector2(120, 420), 4.0, tint)
	elif weather == "space":
		tcenter("planet", Vector2(250, 130), 3.0, tint)


func _draw_land(art: String, a: float) -> void:
	var tint := Color(1, 1, 1, a)
	draw_hills_tex("hills_far_%s" % art, 6.0, H - GROUND, tint)
	draw_hills_tex("hills_near_%s" % art, 14.0, H - GROUND, tint)
	draw_texture(TEX["ground_%s" % art], Vector2(0.0, H - GROUND), tint)


func draw_weather_fx(cfg: Dictionary) -> void:
	var weather: String = cfg.weather
	if weather == "rain" or weather == "storm":
		var n := 80 if weather == "rain" else 110
		for i in n:
			var r: Vector2 = rain[i]
			var x := floorf(r.x)
			var y := floorf(r.y)
			draw_rect(Rect2(x, y, 2, 5), Color(0.75, 0.85, 1.0, 0.7))
			draw_rect(Rect2(x - 2, y + 5, 2, 4), Color(0.75, 0.85, 1.0, 0.55))
	elif weather == "wind":
		for s in streaks:
			draw_rect(Rect2(floorf(s.pos.x), floorf(s.pos.y), s.len, 2), Color(1, 1, 1, 0.5))
	elif weather == "snow":
		for i in 70:
			var r: Vector2 = rain[i]
			var fx := floorf(r.x + sin(t * 1.5 + i) * 4.0)
			var sz := 3.0 if i % 3 == 0 else 2.0
			draw_rect(Rect2(fx, floorf(r.y), sz, sz), Color(1, 1, 1, 0.85))
	elif weather == "volcano":
		for i in 60:
			var r: Vector2 = rain[i]
			draw_rect(Rect2(floorf(r.x), floorf(r.y), 2, 2), Color(1.0, 0.5 + 0.15 * float(i % 3), 0.15, 0.55 + 0.35 * absf(sin(t * 4.0 + i))))
	elif weather == "space":
		for i in 70:
			var r: Vector2 = rain[i]
			var big := i % 7 == 0
			draw_rect(Rect2(floorf(r.x), floorf(r.y), 3.0 if big else 2.0, 2.0 if big else 1.0), Color(1, 1, 1, 0.35 + 0.1 * float(i % 5)))
	if flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, flash * 0.5))


# ------------------------------------------------------------------ рисование: колонны
func draw_body_tex(x: float, junction: float, going_up: bool, name: String) -> void:
	var tex: Texture2D = TEX[name]
	var th := float(tex.get_height())
	if going_up:
		var n := ceilf((junction + 20.0) / th)
		if n <= 0.0:
			return
		var y0 := junction - n * th
		draw_texture_rect(tex, Rect2(x, y0, PIPE_W, junction - y0), true)
	else:
		var n := ceilf((H + 20.0 - junction) / th)
		if n <= 0.0:
			return
		draw_texture_rect(tex, Rect2(x, junction, PIPE_W, n * th), true)


func draw_pipe(p: Dictionary, art: String) -> void:
	var x := floorf(p.x)
	var gap: float = p.gap
	var gt := floorf(p.cy - gap * 0.5)
	var gb := floorf(p.cy + gap * 0.5)
	var off := 0.0
	if p.has("rt"):
		off = minf(float(p.rt) * 520.0, 900.0)       # колонны уезжают вверх и вниз
	var body := "body_finish" if p.finish else "body_%s" % art
	var cap := "cap_finish" if p.finish else "cap_%s" % art
	draw_body_tex(x, gt - CAP_H - off, true, body)
	draw_body_tex(x, gb + CAP_H + off, false, body)
	draw_texture(TEX[cap], Vector2(x - 5.0, gt - CAP_H - off))
	draw_texture(TEX[cap], Vector2(x - 5.0, gb + off))
	if p.finish:
		# луч в проёме, искры и надпись
		draw_rect(Rect2(x + 2.0, gt, PIPE_W - 4.0, gb - gt), Color(1.0, 0.95, 0.4, 0.16 + 0.1 * sin(t * 5.0)))
		for i in 5:
			var sy := gt + fposmod(t * 70.0 + i * 37.0, gb - gt)
			draw_rect(Rect2(x + 6.0 + i * 8.0, sy, 3, 3), Color(1.0, 0.95, 0.5, 0.9))
		txt("ФИНИШ", x - 30.0, gt + 26.0, PIPE_W + 60.0, 16, Color(1.0, 0.95, 0.4))


# ------------------------------------------------------------------ рисование: мир
func draw_plane(center: Vector2, s: float, ang: float = 0.0, sk: int = -1) -> void:
	draw_set_transform(center.floor() + draw_off, ang, Vector2.ONE)
	var pos := Vector2(-8.5 * s, -4.5 * s)
	tspr("plane_%d" % (skin if sk < 0 else sk), pos, s)
	tspr("prop_%d" % (int(t * 25.0) % 2), Vector2(pos.x + 17.0 * s, pos.y), s)
	draw_set_transform(draw_off, 0.0, Vector2.ONE)


func draw_boss() -> void:
	if boss.is_empty() or boss.dead:
		return
	var spr: String = str(LEVELS[lvl].boss.spr)
	var nm := "%s_%d" % [spr, int(t * 10.0) % 2]
	var fl := spr + "_flash"
	var tex: Texture2D = TEX[nm]
	var pos := Vector2(boss.x, boss.y) - tex.get_size() * 3.0 * 0.5
	tspr(nm, pos, 3.0)
	if boss.flash > 0.0:
		tspr(fl, pos, 3.0, Color(1, 1, 1, clampf(boss.flash * 8.0, 0.0, 0.7)))
	elif boss_stage == 2 and _boss_phase() == 3:
		tspr(fl, pos, 3.0, Color(1.0, 0.15, 0.15, 0.1 + 0.08 * sin(t * 6.0)))
	elif boss_stage == 3 and int(t * 14.0) % 2 == 0:
		tspr(fl, pos, 3.0, Color(1.0, 0.8, 0.4, 0.6))
	if boss_stage == 2 and float(boss.get("weak", 0.0)) > 0.0:
		tspr(fl, pos, 3.0, Color(0.3, 1.0, 1.0, 0.22 + 0.12 * sin(t * 12.0)))
		var core := Vector2(boss.x - 6.0, boss.y)
		draw_circle(core, 20.0 + sin(t * 10.0) * 3.0, Color(0.3, 1.0, 1.0, 0.35))
		draw_circle(core, 11.0, Color(0.85, 1.0, 1.0, 0.95))
		txt("ЯДРО ОТКРЫТО! УРОН ×3", 90.0, maxf(112.0, float(boss.y) - 66.0), 260.0, 14, Color(0.5, 1.0, 1.0))


func draw_drones() -> void:
	for d in drones:
		var c := Vector2(floorf(d.x), floorf(d.y))
		var navy := Color8(22, 32, 90)
		draw_rect(Rect2(c.x - 15.0, c.y - 8.0, 30.0, 18.0), navy)
		draw_rect(Rect2(c.x - 13.0, c.y - 4.0, 26.0, 10.0), Color8(120, 128, 160))
		draw_rect(Rect2(c.x - 9.0, c.y - 8.0, 18.0, 6.0), Color8(84, 94, 134))
		draw_rect(Rect2(c.x - 13.0, c.y + 4.0, 26.0, 3.0), Color8(60, 66, 100))
		draw_rect(Rect2(c.x - 4.0, c.y - 3.0, 8.0, 6.0), Color(1.0, 0.25, 0.3) if int(t * 6.0) % 2 == 0 else Color(1.0, 0.8, 0.3))
		if d.flash > 0.0:
			draw_rect(Rect2(c.x - 15.0, c.y - 8.0, 30.0, 18.0), Color(1, 1, 1, 0.7))
		for j in int(d.hp):
			draw_rect(Rect2(c.x - 11.0 + j * 6.0, c.y - 15.0, 4.0, 3.0), Color(0.4, 1.0, 0.5))


func draw_orb(p: Vector2) -> void:
	# крупная искрящаяся пуля: яркое ядро, пульсирующее свечение и вращающиеся искорки (хорошо видно на телефоне)
	var nm := bullet_name()
	var gc: Color = BULLET_GLOW.get(nm, Color(1.0, 0.6, 0.5))
	var ph := p.y * 0.07 + p.x * 0.03
	var pulse := 0.5 + 0.5 * sin(t * 10.0 + ph)
	draw_circle(p, 20.0 + pulse * 3.0, Color(gc.r, gc.g, gc.b, 0.20))
	draw_circle(p, 15.0, Color(gc.r, gc.g, gc.b, 0.38))
	tspr(nm, p - Vector2(12.5, 12.5), 5.0)
	for i in 4:
		var a := t * 4.0 + i * TAU * 0.25 + ph
		var d := 18.0 + 3.0 * sin(t * 9.0 + i * 1.7)
		var sp := p + Vector2(cos(a), sin(a)) * d
		draw_rect(Rect2(floorf(sp.x) - 1.0, floorf(sp.y) - 1.0, 3.0, 3.0), Color(1, 1, 1, 0.55 + 0.4 * pulse))
	if pulse > 0.72:
		draw_rect(Rect2(floorf(p.x) - 13.0, floorf(p.y) - 1.0, 26.0, 2.0), Color(1, 1, 1, 0.8))
		draw_rect(Rect2(floorf(p.x) - 1.0, floorf(p.y) - 13.0, 2.0, 26.0), Color(1, 1, 1, 0.8))


func draw_blizzard() -> void:
	if blizz_warn <= 0.0 and blizz_t <= 0.0:
		return
	var up := blizz_dir < 0.0
	var col := Color(0.8, 0.95, 1.0)
	var chev_off := fposmod(t * 260.0, 60.0)
	if blizz_warn > 0.0:
		if int(t * 8.0) % 2 == 0:
			txt("МЕТЕЛЬ!", 0.0, 262.0, W, 30, Color(0.7, 0.95, 1.0))
			txt("ВЕТЕР ТЯНЕТ ВВЕРХ" if up else "ВЕТЕР ТЯНЕТ ВНИЗ", 0.0, 292.0, W, 15, Color(1, 1, 1))
		for c in 4:
			var cx := 50.0 + c * 86.0
			var y := 320.0 + (-20.0 if up else 20.0) * sin(t * 6.0)
			var pts: PackedVector2Array
			if up:
				pts = PackedVector2Array([Vector2(cx - 14.0, y + 10.0), Vector2(cx, y), Vector2(cx + 14.0, y + 10.0)])
			else:
				pts = PackedVector2Array([Vector2(cx - 14.0, y), Vector2(cx, y + 10.0), Vector2(cx + 14.0, y)])
			draw_polyline(pts, Color(col.r, col.g, col.b, 0.8), 3.0)
		return
	draw_rect(Rect2(0.0, 0.0, W, H - GROUND), Color(col.r, col.g, col.b, 0.10))
	for c in 4:
		var cx := 50.0 + c * 86.0
		for k in range(-1, 11):
			var y: float = k * 60.0 + (60.0 - chev_off if up else chev_off)
			var pts2: PackedVector2Array
			if up:
				pts2 = PackedVector2Array([Vector2(cx - 12.0, y + 9.0), Vector2(cx, y), Vector2(cx + 12.0, y + 9.0)])
			else:
				pts2 = PackedVector2Array([Vector2(cx - 12.0, y), Vector2(cx, y + 9.0), Vector2(cx + 12.0, y)])
			draw_polyline(pts2, Color(col.r, col.g, col.b, 0.5), 3.0)
	for k in 24:
		var fx := fposmod(k * 97.0 - t * 520.0, W + 60.0) - 30.0
		var fy := fposmod(k * 53.0 + k * k * 7.0, H - GROUND)
		draw_line(Vector2(fx, fy), Vector2(fx + 16.0, fy + 3.0), Color(1, 1, 1, 0.55), 2.0)


func bullet_name() -> String:
	if LEVELS[lvl].has("boss"):
		return str(LEVELS[lvl].boss.bullet)
	return "bullet_boss"


func draw_boss_tele() -> void:
	for tl in btele:
		var lw: float = boss.x - BOSS_MUZZLE
		if tl.k == "charge":
			var r: float = 6.0 + (1.0 - clampf(float(tl.t) / 0.5, 0.0, 1.0)) * 10.0
			draw_rect(Rect2(floorf(lw - r), floorf(boss.y - r), r * 2.0, r * 2.0), Color(1.0, 0.4, 0.3, 0.55))
			draw_rect(Rect2(floorf(lw - r * 0.5), floorf(boss.y - r * 0.5), r, r), Color(1, 1, 1, 0.9))
		elif tl.k == "lane":
			for xx in range(0, int(lw) - 20, 24):
				draw_rect(Rect2(xx, floorf(tl.y) - 1.0, 12, 2), Color(1.0, 0.2, 0.2, 0.45))
			if int(t * 10.0) % 2 == 0:
				panel(Rect2(130.0, tl.y - 16.0, 26.0, 32.0), Color(0.95, 0.15, 0.2), 0.95)
				txt("!", 130.0, tl.y + 8.0, 26.0, 22, Color(1.0, 0.3, 0.3))
		elif tl.k == "laser":
			if tl.t > 0.45:
				var a: float = 0.5 if tl.t > tl.lock else (1.0 if int(t * 16.0) % 2 == 0 else 0.3)
				draw_rect(Rect2(0.0, floorf(tl.y) - 1.0, lw, 3.0), Color(1.0, 0.2, 0.2, a))
			else:
				draw_rect(Rect2(0.0, floorf(tl.y) - 14.0, lw, 28.0), Color(1.0, 0.3, 0.3, 0.9))
				draw_rect(Rect2(0.0, floorf(tl.y) - 6.0, lw, 12.0), Color(1, 1, 1, 0.95))


func draw_stream(sd: Dictionary) -> void:
	var x: float = floorf(float(sd.x))
	var w: float = float(sd.w)
	var up: bool = float(sd.dir) < 0.0
	var col := Color(0.55, 0.95, 1.0) if up else Color(1.0, 0.7, 0.4)
	draw_rect(Rect2(x, 0.0, w, H - GROUND), Color(col.r, col.g, col.b, 0.16))
	draw_rect(Rect2(x, 0.0, 2.0, H - GROUND), Color(col.r, col.g, col.b, 0.5))
	draw_rect(Rect2(x + w - 2.0, 0.0, 2.0, H - GROUND), Color(col.r, col.g, col.b, 0.5))
	var cx := x + w * 0.5
	var off := fposmod(t * 140.0, 56.0)
	for k in range(-1, 12):
		var y: float = k * 56.0 + (56.0 - off if up else off)
		var pts: PackedVector2Array
		if up:
			pts = PackedVector2Array([Vector2(cx - 14.0, y + 10.0), Vector2(cx, y), Vector2(cx + 14.0, y + 10.0)])
		else:
			pts = PackedVector2Array([Vector2(cx - 14.0, y), Vector2(cx, y + 10.0), Vector2(cx + 14.0, y)])
		draw_polyline(pts, Color(col.r, col.g, col.b, 0.85), 3.0)


func draw_world(_cfg: Dictionary) -> void:
	var art := str(LEVELS[lvl].art)
	for sd in streams:
		draw_stream(sd)
	for p in pipes:
		draw_pipe(p, str(p.get("art", art)))
	for h in hearts:
		tspr("heart", h.pos - Vector2(13.0, 12.0) + Vector2(0.0, sin(t * 5.0) * 3.0))
	for m in mines:
		tspr("mine_%d" % (int(t * 4.0) % 2), Vector2(m.x - 16.0, m.y - 16.0))
	for spn in spinners:
		draw_set_transform(Vector2(float(spn.x), float(spn.y)) + draw_off, play_t * 3.4 + float(spn.ph), Vector2.ONE)
		tspr("spinner", Vector2(-31.5, -31.5), 3.0)
		draw_set_transform(draw_off, 0.0, Vector2.ONE)
	for fk in flaks:
		var fp: Vector2 = fk.pos
		for k in 4:
			draw_rect(Rect2(floorf(fp.x) - 3.0 + (k % 2) * 2.0, floorf(fp.y) + 14.0 + k * 7.0, 6.0 - k, 6.0 - k), Color(1.0, 0.5, 0.15, 0.6 - k * 0.13))
		tspr("fireball", fp - Vector2(13.5, 15.0), 3.0)
	for b in bombs:
		var bp: Vector2 = b.pos - Vector2(13.0, 13.0)
		tspr("bomb", bp)
		if int(t * 12.0) % 2 == 0:
			draw_rect(Rect2(floorf(bp.x) + 18.0, floorf(bp.y) - 4.0, 3, 3), Color(1.0, 0.55, 0.1))
	for b in birds:
		tspr("bird_up" if int(t * 7.0) % 2 == 0 else "bird_dn", b.pos - Vector2(18.0, 10.0))
	for m in missiles:
		if not m.fired:
			for xx in range(0, int(W) - 40, 24):
				draw_rect(Rect2(xx, floorf(m.y) - 1.0, 12, 2), Color(1.0, 0.2, 0.2, 0.4))
			if int(t * 10.0) % 2 == 0:
				panel(Rect2(W - 32.0, m.y - 16.0, 26.0, 32.0), Color(0.95, 0.15, 0.2), 0.95)
				txt("!", W - 32.0, m.y + 8.0, 26.0, 22, Color(1.0, 0.3, 0.3))
		else:
			tspr("missile_%d" % (int(t * 20.0) % 2), Vector2(m.x - 27.0, m.y - 10.0))
	# босс, его атаки и пули самолёта
	draw_boss()
	draw_drones()
	draw_blizzard()
	draw_boss_tele()
	for b in bshots:
		if b.k == "orb":
			draw_orb(b.pos)
		elif b.k == "mine":
			tspr("mine_%d" % (int(t * 4.0) % 2), b.pos - Vector2(16.0, 16.0))
		else:
			var ang := wrapf(atan2(float(b.vel.y), float(b.vel.x)) - PI, -PI, PI)
			draw_set_transform(b.pos + draw_off, ang, Vector2.ONE)
			tspr("missile_%d" % (int(t * 20.0) % 2), Vector2(-27.0, -10.0))
			draw_set_transform(draw_off, 0.0, Vector2.ONE)
	for s in pshots:
		tspr("bullet_plane", s - Vector2(9.0, 4.5))
	for p in trail:
		draw_rect(Rect2(floorf(p.pos.x), floorf(p.pos.y), 4, 4), Color(1, 1, 1, p.life * 0.9))
	if invuln <= 0.0 or int(t * 14.0) % 2 == 0:
		draw_plane(Vector2(PX, py), 3.0, tilt)
	for p in bursts:
		var c: Color = p.col
		draw_rect(Rect2(floorf(p.pos.x), floorf(p.pos.y), 5, 5), Color(c.r, c.g, c.b, clampf(p.life * 2.0, 0.0, 1.0)))


# ------------------------------------------------------------------ рисование: интерфейс
func draw_hud(cfg: Dictionary) -> void:
	for i in 3:
		tspr("heart", Vector2(10.0 + i * 31.0, 8.0), 3.0, Color(1, 1, 1, 1) if i < lives else Color(0.3, 0.3, 0.45, 0.6))
	# кнопка паузы
	panel(pause_rect, Color(1, 1, 1), 0.6)
	draw_rect(Rect2(pause_rect.position.x + 10.0, pause_rect.position.y + 8.0, 5, 14), Color(1, 1, 1))
	draw_rect(Rect2(pause_rect.position.x + 19.0, pause_rect.position.y + 8.0, 5, 14), Color(1, 1, 1))
	var bx := 10.0
	var bw := W - 20.0
	if boss_stage > 0:
		# на время босса шкала колонн заменяется шкалой здоровья босса
		var fb := clampf(float(boss.hp) / float(boss.max), 0.0, 1.0)
		draw_rect(Rect2(bx, 52.0, bw, 12.0), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(bx + 2.0, 54.0, (bw - 4.0) * fb, 8.0), Color(0.9, 0.22, 0.28))
		draw_rect(Rect2(bx + 2.0 + (bw - 4.0) * 0.33, 52.0, 2.0, 12.0), Color(1, 1, 1, 0.8))
		draw_rect(Rect2(bx + 2.0 + (bw - 4.0) * 0.66, 52.0, 2.0, 12.0), Color(1, 1, 1, 0.8))
		draw_rect(Rect2(bx, 52.0, bw, 12.0), Color(1, 1, 1), false, 2.0)
		txt(str(cfg.boss.name), 10.0, 84.0, 250.0, 14, Color(1.0, 0.55, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
		txt("ФАЗА %d / 3" % _boss_phase(), 0.0, 84.0, W - 10.0, 14, Color(1.0, 0.88, 0.2), HORIZONTAL_ALIGNMENT_RIGHT)
	elif endless:
		txt("КОЛОННЫ", 10.0, 70.0, 150.0, 13, Color(0.8, 0.86, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
		txt("%d" % passed_n, 10.0, 106.0, 150.0, 36, Color(1.0, 0.88, 0.2), HORIZONTAL_ALIGNMENT_LEFT)
		txt("РЕКОРД: %d" % maxi(endless_best, passed_n), 0.0, 70.0, W - 10.0, 13, Color(0.8, 0.86, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		# единая шкала прохождения (на босс-уровне — все 20 колонн, босс стоит посередине)
		var total := cur_goal
		var done_n := passed_n
		if cfg.has("post_goal"):
			total = int(cfg.goal) + int(cfg.post_goal)
			done_n = prog_offset + passed_n
		var frac := clampf(float(done_n) / float(total), 0.0, 1.0)
		draw_rect(Rect2(bx, 52.0, bw, 10.0), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(bx + 2.0, 54.0, (bw - 4.0) * frac, 6.0), Color(1.0, 0.88, 0.2))
		draw_rect(Rect2(bx, 52.0, bw, 10.0), Color(1, 1, 1), false, 2.0)
		draw_rect(Rect2(bx + 2.0 + (bw - 4.0) * frac - 2.0, 48.0, 4.0, 18.0), Color(1, 1, 1))
		var fx := bx + bw - 14.0
		draw_rect(Rect2(fx, 36.0, 2.0, 16.0), Color(1, 1, 1))
		for r in 2:
			for c in 3:
				var col := Color(0.08, 0.08, 0.14) if (r + c) % 2 == 0 else Color(1, 1, 1)
				draw_rect(Rect2(fx + 2.0 + c * 4.0, 36.0 + r * 4.0, 4, 4), col)
		if cfg.has("boss"):
			var mx := bx + 2.0 + (bw - 4.0) * float(cfg.goal) / float(total)
			draw_rect(Rect2(mx - 1.0, 50.0, 2.0, 14.0), Color(1, 1, 1, 0.8))
			tspr("boss_flash", Vector2(mx - 13.0, 34.0), 0.5, Color(1.0, 0.3, 0.3) if prog_offset == 0 else Color(0.5, 0.55, 0.65, 0.6))
		txt("УР.%d  %s" % [slot_number(lvl), cfg.name], 10.0, 84.0, 250.0, 14, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT)
		txt("%d / %d" % [done_n, total], 0.0, 84.0, W - 10.0, 14, Color(1.0, 0.88, 0.2), HORIZONTAL_ALIGNMENT_RIGHT)
	# баннеры
	if intro > 0.0 and state == S.PLAY and boss_stage == 0:
		var a := minf(1.0, intro)
		if endless:
			txt("БЕСКОНЕЧНЫЙ РЕЖИМ", 0.0, 240.0, W, 24, Color(1, 1, 1, a))
			txt("Лети как можно дальше!", 0.0, 272.0, W, 16, Color(1.0, 0.88, 0.2, a))
		else:
			txt("УРОВЕНЬ %d" % slot_number(lvl), 0.0, 240.0, W, 30, Color(1, 1, 1, a))
			txt(str(cfg.name), 0.0, 276.0, W, 20, Color(1.0, 0.88, 0.2, a))
			if cfg.has("hint"):
				txt(str(cfg.hint), 0.0, 302.0, W, 13, Color(1, 1, 1, a))
	if stage_t > 0.0 and state == S.PLAY and endless:
		txt(stage_name, 0.0, 150.0, W, 22, Color(1, 1, 1, clampf(stage_t, 0.0, 1.0)))
	if boss_stage == 1 and state == S.PLAY:
		if int(t * 4.0) % 2 == 0:
			txt("ВНИМАНИЕ!", 0.0, 236.0, W, 32, Color(1.0, 0.3, 0.3))
		txt(str(cfg.boss.name), 0.0, 274.0, W, 20, Color(1.0, 0.88, 0.2))
		txt("Самолёт стреляет сам — уклоняйся!", 0.0, 302.0, W, 13, Color(1, 1, 1))
	elif boss_stage == 2 and boss_t < 1.3 and state == S.PLAY:
		txt("В БОЙ!", 0.0, 250.0, W, 34, Color(1.0, 0.88, 0.2, clampf(1.5 - boss_t, 0.0, 1.0)))


func draw_stars_row(y: float, n: int, s: float = 4.0) -> void:
	var w := 7.0 * s
	var total := 3.0 * w + 2.0 * 8.0
	var x0 := (W - total) * 0.5
	for i in 3:
		tspr("star", Vector2(x0 + i * (w + 8.0), y), s, Color(1, 1, 1, 1) if i < n else Color(0.3, 0.3, 0.42, 0.8))


func draw_dialog(title: String, sub: String, col: Color) -> void:
	panel(Rect2(30.0, 190.0, 300.0, 220.0), col, 0.9)
	txt(title, 30.0, 236.0, 300.0, 22, col)
	txt(sub, 30.0, 264.0, 300.0, 15, Color(1, 1, 1))
	for b in get_buttons():
		button(b.r, b.label, col)


func draw_overlays() -> void:
	match state:
		S.PAUSE:
			draw_dialog("ПАУЗА", "* Небо подождёт.", Color(1, 1, 1))
		S.CLEAR:
			draw_dialog("УРОВЕНЬ ПРОЙДЕН!", "* Небо стало чуть ближе.", Color(1.0, 0.88, 0.2))
			draw_stars_row(285.0, last_stars)
		S.OVER:
			if endless:
				draw_dialog("КОНЕЦ ПОЛЁТА", "Колонн: %d   Рекорд: %d" % [passed_n, endless_best], Color(0.95, 0.25, 0.3))
			else:
				draw_dialog("ТЫ РАЗБИЛСЯ...", "* Но так просто не сдаются.", Color(0.95, 0.25, 0.3))
		S.WIN:
			draw_dialog("ВСЁ ПРОЙДЕНО!", "* Все 9 уровней пройдены!", Color(1.0, 0.88, 0.2))
			draw_stars_row(285.0, last_stars)


func draw_menu() -> void:
	# логотип и блёстка
	var lg: Texture2D = TEX["logo"]
	draw_texture(lg, Vector2(floorf((W - lg.get_width()) * 0.5), floorf(134.0 - lg.get_height() * 0.5)))
	tspr("sparkle", Vector2(296.0, 82.0), 2.0, Color(1, 1, 1, 0.55 + 0.45 * sin(t * 4.0)))
	# подзаголовок с чёрточками по бокам
	draw_rect(Rect2(18.0, 188.0, 24.0, 2.0), Color(0.86, 0.92, 1.0, 0.8))
	draw_rect(Rect2(318.0, 188.0, 24.0, 2.0), Color(0.86, 0.92, 1.0, 0.8))
	txt("Облети колонны — доберись до финиша!", 0.0, 194.0, W, 13, Color(0.86, 0.92, 1.0))
	# самолёт со следом
	var yy := 285.0 + sin(t * 2.0) * 8.0
	for i in 10:
		var tx := 124.0 - i * 16.0 - fposmod(t * 90.0, 16.0)
		draw_rect(Rect2(floorf(tx), floorf(yy) + 6.0 + (i % 2) * 4.0, 5, 5), Color(1, 1, 1, 0.85 - i * 0.08))
	draw_plane(Vector2(W * 0.5, yy), 6.0, sin(t * 1.7) * 0.1)
	# кнопки (крупные, под палец)
	var navy := Color8(22, 32, 90)
	var pr := Rect2(36.0, 338.0, 288.0, 66.0)
	draw_pix_btn(pr, true)
	var pc := Vector2(pr.position.x + 38.0, pr.position.y + pr.size.y * 0.5 - 2.0)
	draw_colored_polygon(PackedVector2Array([pc + Vector2(-9.0, -15.0), pc + Vector2(14.0, 0.0), pc + Vector2(-9.0, 15.0)]), navy)
	draw_string(font, Vector2(pr.position.x + 62.0, pr.position.y + 44.0), "ИГРАТЬ", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 30, navy)
	var er := Rect2(36.0, 414.0, 288.0, 56.0)
	draw_pix_btn(er, true)
	var ec := Vector2(er.position.x + 38.0, er.position.y + er.size.y * 0.5 - 2.0)
	draw_arc(ec + Vector2(-8.0, 0.0), 8.0, 0.0, TAU, 24, navy, 3.0)
	draw_arc(ec + Vector2(8.0, 0.0), 8.0, 0.0, TAU, 24, navy, 3.0)
	draw_string(font, Vector2(er.position.x + 62.0, er.position.y + 35.0), "БЕСКОНЕЧНЫЙ РЕЖИМ", HORIZONTAL_ALIGNMENT_CENTER, 216.0, 16, navy)
	var kr := Rect2(36.0, 480.0, 138.0, 62.0)
	draw_pix_btn(kr, false)
	tspr("plane_%d" % skin, Vector2(kr.position.x + kr.size.x * 0.5 - 17.0, kr.position.y + 11.0), 2.0)
	draw_string(font, Vector2(kr.position.x, kr.position.y + 50.0), "САМОЛЁТ", HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, 15, Color(0.84, 0.9, 0.98))
	var sr := Rect2(186.0, 480.0, 138.0, 62.0)
	draw_pix_btn(sr, false)
	var gc := Vector2(sr.position.x + sr.size.x * 0.5, sr.position.y + 21.0)
	var gl := Color(0.84, 0.9, 0.98)
	draw_rect(Rect2(gc.x - 2.0, gc.y - 11.0, 4.0, 22.0), gl)
	draw_rect(Rect2(gc.x - 11.0, gc.y - 2.0, 22.0, 4.0), gl)
	for d in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		draw_line(gc + d * 6.0, gc + d * 10.0, gl, 4.0)
	draw_circle(gc, 7.0, gl)
	draw_circle(gc, 3.0, Color8(58, 84, 128))
	draw_string(font, Vector2(sr.position.x, sr.position.y + 50.0), "НАСТРОЙКИ", HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 15, gl)
	# прогресс
	draw_rect(Rect2(44.0, 594.0, 24.0, 2.0), Color(0.86, 0.92, 1.0, 0.8))
	draw_rect(Rect2(292.0, 594.0, 24.0, 2.0), Color(0.86, 0.92, 1.0, 0.8))
	txt("ПРОЙДЕНО УРОВНЕЙ: %d / %d" % [done_count(), SLOTS], 0.0, 599.0, W, 12, Color(0.84, 0.9, 1.0))


func draw_pix_panel(r: Rect2, navy: Color, hi: Color, mid: Color, lo: Color) -> void:
	# Пиксельная панель любого размера: рамка со срезанными углами, блик сверху, тень снизу.
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	draw_rect(Rect2(x + 3.0, y, w - 6.0, h), navy)
	draw_rect(Rect2(x, y + 3.0, w, h - 6.0), navy)
	draw_rect(Rect2(x + 4.0, y + 4.0, w - 8.0, h - 8.0), mid)
	draw_rect(Rect2(x + 4.0, y + 4.0, w - 8.0, 5.0), hi)
	draw_rect(Rect2(x + 4.0, y + h - 12.0, w - 8.0, 8.0), lo)


func draw_pix_btn(r: Rect2, gold: bool, danger: bool = false) -> void:
	# Кнопки как в главном меню: жёлтая, синяя или красная (для опасных действий)
	if danger:
		draw_pix_panel(r, Color8(70, 12, 34), Color8(255, 150, 150), Color8(204, 62, 74), Color8(150, 36, 52))
	elif gold:
		draw_pix_panel(r, Color8(22, 32, 90), Color8(255, 236, 172), Color8(253, 210, 120), Color8(234, 168, 70))
	else:
		draw_pix_panel(r, Color8(14, 24, 60), Color8(88, 120, 172), Color8(58, 84, 128), Color8(42, 62, 104))


func draw_skin_screen() -> void:
	txt("ВЫБОР САМОЛЁТА", 0.0, 62.0, W, 24, Color(1.0, 0.9, 0.3))
	panel(Rect2(20.0, 86.0, 320.0, 178.0), Color(1, 1, 1), 0.82)
	for i in 6:
		var tx := 130.0 - i * 18.0 - fposmod(t * 90.0, 18.0)
		draw_rect(Rect2(floorf(tx), 166.0 + sin(t * 2.0) * 6.0 + 7.0 + (i % 2) * 4.0, 5, 5), Color(1, 1, 1, 0.8 - i * 0.12))
	draw_plane(Vector2(W * 0.5, 166.0 + sin(t * 2.0) * 6.0), 8.0, sin(t * 1.7) * 0.1, skin)
	txt(str(SKINS[skin][0]), 0.0, 244.0, W, 18, Color(1.0, 0.9, 0.3))
	for b in get_buttons():
		var r: Rect2 = b.r
		if b.id == "back":
			button(r, b.label, Color(1, 1, 1))
		else:
			var k := int(str(b.id).substr(4))
			var on := k == skin
			draw_rect(r, Color(0.05, 0.07, 0.18, 0.95))
			if on:
				draw_rect(r, Color(1.0, 0.88, 0.2, 0.18))
			draw_rect(r, Color(1.0, 0.88, 0.2) if on else Color(0.55, 0.62, 0.8), false, 4.0 if on else 2.0)
			draw_plane(r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5), 3.0, 0.0, k)


func draw_slider(label: String, v: float, label_y: float, track_y: float) -> void:
	# Громкость — одна пиксельная полоска: рамка, золотая заливка с бликом, деления через 10% и квадратный бегунок
	var navy := Color8(14, 24, 60)
	txt(label, TRK_X, label_y, TRK_W, 16, Color(0.86, 0.92, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	txt("%d%%" % int(round(v * 100.0)), TRK_X, label_y, TRK_W, 16, Color(1.0, 0.88, 0.3), HORIZONTAL_ALIGNMENT_RIGHT)
	var tr := Rect2(TRK_X, track_y, TRK_W, 24.0)
	draw_rect(Rect2(tr.position.x + 3.0, tr.position.y, tr.size.x - 6.0, tr.size.y), navy)
	draw_rect(Rect2(tr.position.x, tr.position.y + 3.0, tr.size.x, tr.size.y - 6.0), navy)
	var inner := Rect2(tr.position.x + 4.0, tr.position.y + 4.0, tr.size.x - 8.0, tr.size.y - 8.0)
	draw_rect(inner, Color8(32, 46, 100))
	var fw := floorf(inner.size.x * v / 4.0) * 4.0
	if fw > 0.0:
		draw_rect(Rect2(inner.position.x, inner.position.y, fw, inner.size.y), Color8(253, 210, 120))
		draw_rect(Rect2(inner.position.x, inner.position.y, fw, 4.0), Color8(255, 236, 172))
		draw_rect(Rect2(inner.position.x, inner.position.y + inner.size.y - 4.0, fw, 4.0), Color8(234, 168, 70))
	for i in range(1, 10):
		var tx := floorf(inner.position.x + inner.size.x * i / 10.0)
		draw_rect(Rect2(tx, inner.position.y + 1.0, 2.0, inner.size.y - 2.0), Color(navy.r, navy.g, navy.b, 0.35))
	var kx := floorf(TRK_X + TRK_W * v - 8.0)
	var kr := Rect2(kx, track_y - 7.0, 16.0, 38.0)
	draw_pix_panel(kr, navy, Color8(255, 236, 172), Color8(253, 210, 120), Color8(234, 168, 70))
	draw_rect(Rect2(kr.position.x + 7.0, kr.position.y + 12.0, 2.0, 14.0), navy)


func draw_settings() -> void:
	# заголовок как подзаголовок в меню: чёрточки по бокам и блёстка
	draw_rect(Rect2(24.0, 62.0, 30.0, 3.0), Color(1.0, 0.9, 0.3, 0.9))
	draw_rect(Rect2(306.0, 62.0, 30.0, 3.0), Color(1.0, 0.9, 0.3, 0.9))
	txt("НАСТРОЙКИ", 0.0, 74.0, W, 30, Color(1.0, 0.9, 0.3))
	tspr("sparkle", Vector2(300.0, 36.0), 2.0, Color(1, 1, 1, 0.55 + 0.45 * sin(t * 4.0)))
	draw_pix_panel(Rect2(20.0, 100.0, 320.0, 176.0), Color8(14, 24, 60), Color8(58, 84, 128), Color8(30, 44, 92), Color8(24, 36, 78))
	draw_slider("МУЗЫКА", music_vol, 136.0, 148.0)
	draw_slider("ЗВУКИ", sfx_vol, 210.0, 222.0)
	for b in get_buttons():
		var r: Rect2 = b.r
		if b.id == "back":
			draw_pix_btn(r, true)
			draw_string(font, Vector2(r.position.x, r.position.y + 34.0), "НАЗАД", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color8(22, 32, 90))
		elif b.id == "reset":
			var armed := reset_armed > 0.0
			draw_pix_btn(r, false, armed)
			txt("НАЖМИ ЕЩЁ РАЗ — ТОЧНО?" if armed else "СБРОСИТЬ ПРОГРЕСС", r.position.x, r.position.y + 34.0, r.size.x, 16, Color(1, 1, 1))


func draw_thumb(tr: Rect2, i: int, locked: bool) -> void:
	draw_texture(TEX["thumb_%s" % LEVELS[i].art], tr.position)
	if locked:
		draw_rect(tr, Color(0, 0, 0, 0.6))
		tspr("lock", tr.position + Vector2(14, 14), 4.0)
	draw_rect(tr, Color(1, 1, 1), false, 2.0)


func draw_arrow(c: Vector2, dir: int, enabled: bool) -> void:
	var col := Color(1, 1, 1) if enabled else Color(1, 1, 1, 0.25)
	var pts := PackedVector2Array([c + Vector2(-dir * 10.0, -14.0), c + Vector2(dir * 10.0, 0.0), c + Vector2(-dir * 10.0, 14.0)])
	draw_colored_polygon(pts, col)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0.04, 0.06, 0.18, 0.9 if enabled else 0.3), 3.0)


func draw_slot_card(slot: int, r: Rect2) -> void:
	var li := level_index(SLOT_IDS[slot])
	var boss_slot := slot % 3 == 2
	var x := r.position.x
	var y := r.position.y
	if li < 0:
		panel(r, Color(0.5, 0.5, 0.62), 0.6)
		txt("УРОВЕНЬ %d" % (slot + 1), x + 20.0, y + 44.0, 200.0, 13, Color(0.62, 0.66, 0.82), HORIZONTAL_ALIGNMENT_LEFT)
		txt("БОСС" if boss_slot else "???", x + 20.0, y + 76.0, 200.0, 24, Color(0.95, 0.45, 0.5) if boss_slot else Color(0.62, 0.66, 0.82), HORIZONTAL_ALIGNMENT_LEFT)
		txt("Скоро", x, y + 76.0, r.size.x - 20.0, 16, Color(0.72, 0.74, 0.88), HORIZONTAL_ALIGNMENT_RIGHT)
		return
	var cfg: Dictionary = LEVELS[li]
	var unlocked := is_unlocked(li)
	var done := int(level_stars[li]) > 0
	var is_boss := cfg.has("boss")
	var oc := Color(0.5, 0.5, 0.6)
	if done:
		oc = Color(1.0, 0.88, 0.2)
	elif unlocked:
		oc = Color(1.0, 0.35, 0.4) if is_boss else Color(1, 1, 1)
	panel(r, oc, 0.86 if unlocked else 0.7)
	draw_thumb(Rect2(x + 14.0, y + 28.0, 56.0, 56.0), li, not unlocked)
	var tc := Color(1, 1, 1) if unlocked else Color(0.55, 0.55, 0.65)
	txt("УРОВЕНЬ %d" % (slot + 1), x + 84.0, y + 34.0, 200.0, 12, Color(0.7, 0.75, 0.9) if unlocked else tc, HORIZONTAL_ALIGNMENT_LEFT)
	txt(str(cfg.name), x + 84.0, y + 58.0, 210.0, 17, tc, HORIZONTAL_ALIGNMENT_LEFT)
	if is_boss:
		txt("БОСС", x, y + 34.0, r.size.x - 14.0, 12, Color(1.0, 0.45, 0.5), HORIZONTAL_ALIGNMENT_RIGHT)
	if unlocked:
		var info := "Босс-файт" if is_boss else "Колонн: %d" % int(cfg.goal)
		txt(info, x + 84.0, y + 80.0, 130.0, 12, Color(0.7, 0.75, 0.9), HORIZONTAL_ALIGNMENT_LEFT)
		for k in 3:
			tspr("star", Vector2(r.end.x - 86.0 + k * 25.0, y + 78.0), 3.0, Color(1, 1, 1, 1) if k < int(level_stars[li]) else Color(0.3, 0.3, 0.42, 0.8))
	else:
		txt("Закрыто", x + 84.0, y + 80.0, 120.0, 12, tc, HORIZONTAL_ALIGNMENT_LEFT)


func draw_select() -> void:
	txt("ВЫБОР УРОВНЯ", 0.0, 58.0, W, 26, Color(1.0, 0.9, 0.3))
	txt("Листай свайпом или стрелками", 0.0, 82.0, W, 13)
	var pg0 := int(floor(page_f))
	for pg in [pg0, pg0 + 1]:
		if pg < 0 or pg >= PAGES:
			continue
		var ox: float = (float(pg) - page_f) * W
		for k in 3:
			draw_slot_card(pg * 3 + k, Rect2(30.0 + ox, 100.0 + k * 122.0, 300.0, 112.0))
	draw_arrow(Vector2(56.0, 516.0), -1, page > 0)
	draw_arrow(Vector2(304.0, 516.0), 1, page < PAGES - 1)
	for i in PAGES:
		var cur := i == page
		var sz := 14.0 if cur else 9.0
		draw_rect(Rect2(180.0 + (i - 1) * 26.0 - sz * 0.5, 516.0 - sz * 0.5, sz, sz), Color(1.0, 0.88, 0.2) if cur else Color(0.7, 0.78, 0.95, 0.7))
	button(Rect2(100.0, 574.0, 160.0, 44.0), "НАЗАД", Color(1, 1, 1))


# ------------------------------------------------------------------ главный _draw
func _draw() -> void:
	draw_off = Vector2.ZERO
	if shake > 0.0:
		draw_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake * 16.0
		draw_set_transform(draw_off, 0.0, Vector2.ONE)
	var menu_state := state == S.MENU or state == S.SELECT or state == S.SETTINGS or state == S.SKIN
	var cfg: Dictionary = LEVELS[0 if menu_state else lvl]
	if menu_state:
		draw_menu_background()
	else:
		draw_background(cfg, lvl)
	if state == S.MENU:
		draw_menu()
	elif state == S.SELECT:
		draw_select()
	elif state == S.SETTINGS:
		draw_settings()
	elif state == S.SKIN:
		draw_skin_screen()
	else:
		draw_world(cfg)
		draw_weather_fx(cfg)
		draw_hud(cfg)
		draw_overlays()


