extends SceneTree
## 0.7.0: Night City Ruins, Canyon Airfield and Iron Harbour. Snipers sit on
## painted spots, RPG troopers fire shootable rockets, forklifts ram the line,
## the three bosses stop the scroll (tank through a wall, cargo plane engines,
## patrol cutter on the water) and every new figure has art and an outline.
const StageSim := preload("res://scripts/stage_sim.gd")
const StageData := preload("res://scripts/stage_data.gd")
const Ground := preload("res://scripts/stage_ground.gd")
const SpriteArt := preload("res://scripts/sprite_art.gd")
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(label)
func _initialize() -> void: call_deferred("run")

var _events := []
func _on_event(name: String, data: Dictionary) -> void:
	_events.append(name)

func run() -> void:
	_campaign()
	_difficulty()
	_sniper_spots()
	_rpg_rocket()
	_forklift_ram()
	_breach_tank_wall()
	_cargo_engines()
	_cutter_on_water()
	_harbour_maps()
	_art()
	_audio()
	print("Stages 0.7.0: ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)

func _campaign() -> void:
	var want := {7: ["night_city", "Night City Ruins", "breach_tank"], 8: ["canyon_airfield", "Canyon Airfield", "cargo"], 9: ["iron_harbour", "Iron Harbour", "cutter"]}
	for n in want:
		var entry := StageData.stage_entry(n)
		check(str(entry.get("id", "")) == want[n][0], "stage %d id is %s" % [n, want[n][0]])
		check(str(entry.get("name", "")) == want[n][1], "stage %d is %s" % [n, want[n][1]])
		var s := StageData.load_stage(n)
		check(not s.is_empty() and StageData.validate(s).is_empty(), "stage %d loads and validates %s" % [n, str(StageData.validate(s))])
		check(str(s.get("arena", {}).get("type", "")) == want[n][2], "stage %d ends with the %s" % [n, want[n][2]])
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue.json"))
	for n in ["7", "8", "9"]:
		for k in ["stage_start", "boss_appears", "boss_down"]:
			check(str(d.rayan[k].get(n, "")) != "", "Rayan has a %s line for stage %s" % [k, n])
		check(d.radio.get(n, []).size() >= 3, "stage %s has radio chatter" % n)
		check(d.story.get(n, []).size() >= 3, "stage %s has story beats" % n)
	# No stale names from the old plan, and no dialogue about the wrong place.
	var raw := FileAccess.get_file_as_string("res://data/dialogue.json")
	for stale in ["Night Market", "Blackout City"]:
		check(not raw.contains(stale), "dialogue does not mention " + stale)
	check(str(d.rayan.boss_appears["7"]).to_lower().contains("tank"), "Night City boss line names the tank")
	check(str(d.rayan.boss_appears["8"]).to_lower().contains("engine"), "Airfield boss line names the engines")
	check(str(d.rayan.boss_appears["9"]).to_lower().contains("cutter"), "Harbour boss line names the cutter")

func _difficulty() -> void:
	var six := StageData.load_stage(6)
	for n in [7, 8, 9]:
		var s := StageData.load_stage(n)
		var dm: Dictionary = s.get("diff_mult", {})
		var d6: Dictionary = six.get("diff_mult", {})
		check(float(dm.get("fire_rate", 1.0)) > float(d6.get("fire_rate", 1.0)), "stage %d fires faster than Volcanic Island Base" % n)
		check(float(dm.get("density", 1.0)) > float(d6.get("density", 1.0)), "stage %d is denser than Volcanic Island Base" % n)

func _sniper_spots() -> void:
	for n in [7, 9]:
		var sim = StageSim.new()
		sim.setup(n, 6)
		sim.stage.ambient = []; sim.stage.waves = []
		var spots: Array = sim.stage.get("sniper_spots", [])
		check(spots.size() >= 6, "stage %d has painted sniper spots (%d)" % [n, spots.size()])
		var placed := 0
		var on_spot := 0
		for t in [10.0, 40.0, 80.0, 120.0]:
			sim.skip_to(t)
			for i in 3:
				var e: Dictionary = sim.spawn("sniper", "far")
				if e.is_empty(): continue
				placed += 1
				var k := int(e.get("spot", -1))
				if k >= 0 and k < spots.size() and absf(float(e.x) - float(spots[k].x)) < 1.0 and absf(float(e.y) - float(spots[k].y)) < 1.0:
					on_spot += 1
				check(str(e.get("sprite", "")) == str(sim.stage.sniper_sprite), "stage %d sniper uses %s" % [n, sim.stage.sniper_sprite])
			for e in sim.entities.duplicate():
				if e.type == "sniper": sim.entities.erase(e)
		check(placed > 0 and on_spot == placed, "stage %d snipers stand on their window/roof/crane spots (%d/%d)" % [n, on_spot, placed])

func _rpg_rocket() -> void:
	var sim = StageSim.new()
	sim.setup(7, 3)
	sim.stage.ambient = []; sim.stage.waves = []
	sim.skip_to(40.0)
	_events.clear()
	sim.event.connect(_on_event)
	var e: Dictionary = sim.spawn("rpg", "mid")
	check(not e.is_empty(), "an RPG trooper spawns in Night City")
	var rocket := false
	for i in 150:
		sim.health = sim.max_health
		sim.step(1.0 / 30.0)
		for g in sim.enemy_nades:
			if str(g.get("kind", "")) == "rocket": rocket = true
	check(rocket and "rpg_fire" in _events, "the RPG trooper fires a rocket after his aim telegraph")
	check(not e.is_empty() and Ground.on_ground(sim.stage, "mid", float(e.x)), "the RPG trooper stands on the street")
	sim.event.disconnect(_on_event)

func _forklift_ram() -> void:
	var sim = StageSim.new()
	sim.setup(9, 3)
	sim.stage.ambient = []; sim.stage.waves = []
	sim.skip_to(60.0)
	_events.clear()
	sim.event.connect(_on_event)
	var e: Dictionary = sim.spawn("forklift", "mid", {"from": "right"})
	check(not e.is_empty(), "a forklift spawns on the dock")
	var hp0 := float(sim.health)
	var dock_ok := true
	for i in 400:
		sim.step(1.0 / 30.0)
		if e in sim.entities and not Ground.on_ground(sim.stage, "mid", float(e.x)): dock_ok = false
		if "forklift_ram" in _events: break
	check("forklift_ram" in _events and float(sim.health) < hp0, "an unstopped forklift rams the line for damage")
	check(dock_ok, "the forklift stays on the dock")
	var f2: Dictionary = sim.spawn("forklift", "mid", {"from": "left"})
	check(not f2.is_empty() and float(f2.facing) > 0.0, "a forklift from the left faces right")
	var hits := 0
	var hb: Rect2 = sim.hitbox(f2)
	while f2.state != "dying" and hits < 12:
		sim.damage_entity(f2, 1.0, Vector2(hb.get_center().x - sim.camera_x, hb.get_center().y)); hits += 1
	check(f2.state == "dying" and hits <= 6, "a few hits stop a forklift (%d)" % hits)
	sim.event.disconnect(_on_event)

func _arena(n: int) -> Array:
	var sim = StageSim.new()
	sim.setup(n, 2)
	sim.stage.ambient = []; sim.stage.waves = []
	sim.skip_to(float(sim.stage.arena.t) - 0.2)
	_events.clear()
	sim.event.connect(_on_event)
	for i in 240:
		sim.health = sim.max_health
		sim.step(1.0 / 30.0)
	sim.event.disconnect(_on_event)
	return [sim, sim.arena_boss()]

func _breach_tank_wall() -> void:
	var r := _arena(7)
	var sim = r[0]; var b: Dictionary = r[1]
	check(not b.is_empty() and b.type == "breach_tank", "the Night City tank arrives")
	check("wall_break" in _events, "the tank smashes through the wall")
	if b.is_empty(): return
	var cx := float(sim.camera_x)
	for i in 60: sim.health = sim.max_health; sim.step(1.0 / 30.0)
	check(absf(float(sim.camera_x) - cx) < 0.5, "the scroll stops for the tank")
	check(sim.boss_parts_alive(b, "gunner") >= 1 or sim.boss_parts_alive(b) >= 1, "the tank has a gunner and a hatch")
	check(Ground.on_ground(sim.stage, str(b.band), float(b.x)) or str(b.get("path", "")) == "street", "the tank is on the street")

func _cargo_engines() -> void:
	var r := _arena(8)
	var sim = r[0]; var b: Dictionary = r[1]
	check(not b.is_empty() and b.type == "cargo", "the cargo plane arrives")
	if b.is_empty(): return
	check(sim.boss_parts_alive(b, "core") == 4, "the cargo plane has four shootable engines")
	var hp := float(b.hp)
	var box: Rect2 = sim.boss_box(b)
	var hull := Vector2(box.get_center().x - sim.camera_x, box.position.y + box.size.y * 0.5)
	for i in 10: sim.damage_entity(b, 5.0, hull)
	check(float(b.hp) == hp, "the fuselage ignores hits while an engine turns")
	for p in b.parts:
		for i in 12:
			if p.alive: sim.damage_entity(b, 5.0, sim.boss_part_rect(b, p).get_center())
	check(sim.boss_parts_alive(b, "core") == 0, "every engine can be shot out")
	check(b.state == "dying" or float(b.hp) <= 0.0, "the plane goes down with its last engine")

func _cutter_on_water() -> void:
	var r := _arena(9)
	var sim = r[0]; var b: Dictionary = r[1]
	check(not b.is_empty() and b.type == "cutter", "the patrol cutter arrives")
	if b.is_empty(): return
	var spans: Array = Ground.water_spans(sim.stage, "far")
	check(Ground.in_spans(spans, float(b.x)), "the cutter sits on open water (x %.0f)" % float(b.x))
	var sx: float = float(b.x) - sim.camera_x
	check(sx > 300.0 and sx < 1900.0, "the cutter stays on screen (sx %.0f)" % sx)
	check(sim.boss_parts_alive(b) >= 2, "the cutter has a roof gun and a searchlight")

func _harbour_maps() -> void:
	var s := StageData.load_stage(9)
	check(not bool(s.get("water_combat", true)), "Iron Harbour has no wading combat")
	for band in ["far", "mid", "near"]:
		for x in range(0, 3840, 20):
			if Ground.on_land(s, band, float(x)):
				check(not Ground.in_spans(Ground.water_spans(s, "far"), float(x)) or band != "far", "harbour far land is never open water at x=%d" % x)
	for rule in s.get("ambient", []) + s.get("waves", []):
		check(not bool(rule.get("wading", false)), "no Iron Harbour rule asks for waders")

func _audio() -> void:
	# ElevenLabs music (instrumental) and effects; Canyon Airfield falls back
	# to the player's chosen track until its own piece is generated.
	for name in ["music_night_city", "music_iron_harbour", "ambience_city", "ambience_airfield", "ambience_harbour",
			"rpg_launch", "wall_break", "prop_engine", "forklift_engine", "cutter_horn"]:
		check(ResourceLoader.exists("res://assets/audio/%s.ogg" % name), name + " audio is present")
	for n in [7, 8, 9]:
		var s := StageData.load_stage(n)
		check(ResourceLoader.exists("res://assets/audio/%s.ogg" % str(s.get("ambience", ""))), "stage %d ambience is present" % n)

func _art() -> void:
	for name in ["boss_breach_tank", "boss_cargo", "boss_cutter", "air_buggy", "dock_forklift", "city_sniper", "dock_sniper",
			"city_rpg_aim", "air_paratrooper_front",
			"city_rifleman_front_aim", "air_rifleman_front_aim", "dock_rifleman_front_aim",
			"city_man_walk_01", "city_woman_walk_01", "crew_man_walk_01", "crew_woman_walk_01", "dock_man_walk_01", "dock_woman_walk_01"]:
		check(SpriteArt.tex(name) != null, name + " art loads")
	for skin in ["city_rifleman", "air_rifleman", "dock_rifleman"]:
		for band in ["far", "mid"]:
			check(SpriteArt.outline_boost({"type": "rifleman", "skin": skin, "band": band}), skin + " gets the white outline at " + band)
	for typ in ["rpg", "forklift"]:
		check(SpriteArt.outline_boost({"type": typ, "band": "far"}), typ + " gets the white outline at far")
	check(SpriteArt.outline_boost({"type": "sniper", "sprite": "city_sniper", "band": "far"}), "the city sniper gets the white outline")
	check(SpriteArt.outline_boost({"type": "paratrooper", "sprite": "air_paratrooper_front", "band": "mid"}), "the desert paratrooper gets the white outline")
	# Stage skins per stage, and no wrong-stage enemies.
	var want := {7: "city_rifleman", 8: "air_rifleman", 9: "dock_rifleman"}
	for n in want:
		var sim = StageSim.new()
		sim.setup(n, 1)
		sim.stage.ambient = []; sim.stage.waves = []
		sim.skip_to(30.0)
		var e: Dictionary = sim.spawn("rifleman", "mid")
		check(not e.is_empty() and str(e.skin) == want[n], "stage %d riflemen wear %s" % [n, want[n]])
		var types := {}
		for rule in StageData.load_stage(n).get("ambient", []) + StageData.load_stage(n).get("waves", []):
			types[str(rule.type)] = true
		for bad in ["flamer", "skier", "camel", "speedboat", "gunboat", "abseiler", "drone", "turret"]:
			check(not types.has(bad), "stage %d has no %s" % [n, bad])
		if n != 9:
			check(not types.has("forklift"), "forklifts only in Iron Harbour (stage %d)" % n)
		if n != 7:
			check(not types.has("rpg"), "RPG teams only in Night City (stage %d)" % n)
