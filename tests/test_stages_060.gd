extends SceneTree
## 0.6.0: stages 4-6, arena bosses on stages 2-6, nobody walks backwards and
## nobody walks or stands on lava, in water (civilians) or on the lake ice
## (except the cracking-ice riflemen). 0.7.0 runs the same facing and
## placement checks across all nine stages; Iron Harbour has no waders.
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

## Direction each moving master is painted facing (+1 right, -1 left),
## recorded by eye from the PNGs, independent of SpriteArt's own tables.
const PAINTED := {
	"villager_farmer_walk_01": -1.0, "villager_woman_walk_01": -1.0, "villager_elder_walk_01": -1.0,
	"dune_robe_man_walk_01": 1.0, "dune_robe_woman_walk_01": 1.0,
	"town_man_walk_01": 1.0, "town_woman_walk_01": 1.0,
	"wood_man_walk_01": 1.0, "engineer_walk_01": 1.0, "worker_man_walk_01": 1.0, "worker_woman_walk_01": 1.0,
	"coast_rusher_charge": -1.0,   # front pose turned to the viewer's left
	"snow_skier": 1.0, "ash_flamer_walk": 1.0, "dune_camel": 1.0,
	"dune_technical": 1.0, "dune_convoy": 1.0, "coast_jeep": 1.0, "coast_speedboat": 1.0,
	# 0.7.0
	"city_man_walk_01": 1.0, "city_woman_walk_01": 1.0, "crew_man_walk_01": 1.0, "crew_woman_walk_01": 1.0,
	"dock_man_walk_01": 1.0, "dock_woman_walk_01": 1.0, "air_buggy": 1.0, "dock_forklift": 1.0,
}
const WALKERS := ["villager", "rusher", "skier", "flamer", "camel", "technical", "convoy", "jeep", "speedboat", "forklift"]
const GROUND_FIGURES := ["villager", "rifleman", "rusher", "skier", "flamer", "mg", "sniper", "grenadier", "pier_gunner", "turret", "abseiler", "paratrooper", "rpg"]

func run() -> void:
	_stages_load()
	for n in [1, 2, 3, 4, 5, 6, 7, 8, 9]:
		for seed in [3, 9]:
			_walk_and_place(n, seed)
	_camo_and_ice()
	_bosses()
	_airstrike_dents_boss()
	_silo_cores_first()
	_gunboat_art()
	_civilian_maps()
	print("Stages 0.6.0: ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)

func _stages_load() -> void:
	var quotas := []
	for n in [1, 2, 3, 4, 5, 6, 7, 8, 9]:
		var s := StageData.load_stage(n)
		check(not s.is_empty(), "stage %d loads" % n)
		check(StageData.validate(s).is_empty(), "stage %d validates %s" % [n, str(StageData.validate(s))])
		var sim = StageSim.new()
		sim.setup(n, 1)
		quotas.append(int(sim.quota))
	check(absi(quotas[3] - 140) <= 1, "Snowbound Pass quota about 140 (got %d)" % quotas[3])
	check(absi(quotas[4] - 155) <= 1, "Mountain Dam quota about 155 (got %d)" % quotas[4])
	check(absi(quotas[5] - 170) <= 1, "Volcanic Island Base quota about 170 (got %d)" % quotas[5])
	check(absi(quotas[6] - 185) <= 1, "Night City Ruins quota about 185 (got %d)" % quotas[6])
	check(absi(quotas[7] - 200) <= 1, "Canyon Airfield quota about 200 (got %d)" % quotas[7])
	check(absi(quotas[8] - 215) <= 1, "Iron Harbour quota about 215 (got %d)" % quotas[8])
	for i in range(2, 8):
		check(quotas[i] < quotas[i + 1], "quota rises from stage %d to %d" % [i + 1, i + 2])
	for n in [2, 3, 4, 5, 6, 7, 8, 9]:
		var s2 := StageData.load_stage(n)
		check(str(s2.get("arena", {}).get("type", "")) in StageSim.BOSS_TYPES, "stage %d has an arena boss" % n)
	check(str(StageData.load_stage(2).arena.type) == "tank", "Dune Sea ends with the desert tank")
	check(str(StageData.load_stage(3).arena.type) == "gunboat", "Coral Coast keeps the gunboat type")
	for rule in StageData.load_stage(5).get("ambient", []):
		check(str(rule.type) != "rusher", "no rushers on Mountain Dam (near ground sits in melee range)")

## Full-stage run: every walker faces its travel, nobody stands in lava,
## civilians stay on land, wading only in water, ice only for the ice event.
func _walk_and_place(n: int, seed: int) -> void:
	var sim = StageSim.new()
	sim.setup(n, seed)
	var s: Dictionary = sim.stage
	var prev := {}
	var walked := {}
	var bad_face := []
	var bad_lava := []
	var bad_civ := []
	var bad_wade := []
	var bad_ice := []
	var bad_ground := []
	var bad_water := []
	var ice_band := str(Ground.ice_section(s).get("band", ""))
	var dt := 1.0 / 30.0
	var t := 0.0
	while t < 200.0 and sim.state == "playing":
		sim.health = sim.max_health
		sim.step(dt)
		t += dt
		# Keep bosses from stalling the run: chip them once they are in.
		if fmod(t, 1.0) < dt:
			for b in sim.entities.duplicate():
				if b.type in StageSim.BOSS_TYPES and sim.is_hittable(b) and sim.time > float(s.get("arena", {}).get("t", 140.0)) + 6.0:
					for p in b.get("parts", []):
						if p.alive: sim.damage_entity(b, 4.0, sim.boss_part_rect(b, p).get_center())
					var hb: Rect2 = sim.hitbox(b)
					sim.damage_entity(b, 4.0, Vector2(hb.get_center().x - sim.camera_x, hb.get_center().y))
		for e in sim.entities:
			var id := int(e.id)
			var typ := str(e.type)
			var band := str(e.get("band", ""))
			if e.state == "dying":
				prev.erase(id); continue
			# --- facing
			if typ in WALKERS and prev.has(id):
				var dx: float = float(e.x) - float(prev[id])
				var moving := absf(dx) > 0.2
				if typ in ["rusher", "flamer"]:
					moving = moving and e.get("moving", false)
				if moving:
					var frame := SpriteArt.walk_frame(e)
					var painted := float(PAINTED.get(frame, 0.0))
					walked[typ] = int(walked.get(typ, 0)) + 1
					if painted == 0.0:
						bad_face.append("%s frame %s has no painted direction" % [typ, frame])
					elif signf(SpriteArt.draw_flip(e) * painted) != signf(dx):
						bad_face.append("%s %s dx=%.1f facing=%.0f t=%.1f" % [typ, frame, dx, float(e.facing), sim.time])
			prev[id] = float(e.x)
			# --- placement
			if not (band in ["far", "mid", "near"]):
				continue
			if Ground.feet_off(s, e) < 0.0 and not (typ in ["villager"]):
				continue   # airborne (on the rope, under canopy, flying)
			if typ in StageSim.BOSS_TYPES or typ in ["truck", "technical", "convoy", "jeep", "speedboat"]:
				if Ground.in_lava(s, band, float(e.x)) and typ != "gunboat":
					bad_lava.append("%s x=%.0f" % [typ, float(e.x)])
				continue
			if Ground.in_lava(s, band, float(e.x)):
				bad_lava.append("%s %s x=%.0f t=%.1f" % [typ, band, float(e.x), sim.time])
			if typ == "villager":
				if not Ground.on_land(s, band, float(e.x)) and float(e.alpha) >= 0.99:
					bad_civ.append("villager %s x=%.0f t=%.1f" % [band, float(e.x), sim.time])
				if e.get("wading", false):
					bad_civ.append("villager wading x=%.0f" % float(e.x))
				if band == ice_band and Ground.on_ice(s, float(e.x)):
					bad_civ.append("villager on ice x=%.0f" % float(e.x))
			# Planted snipers (window sills, rooftops, crane beams) stand above the
			# map, not on the waterline under it.
			if typ in GROUND_FIGURES and not e.get("wading", false) and int(e.get("spot", -1)) < 0 and Ground.in_water(s, band, float(e.x), typ) and float(e.alpha) >= 0.99:
				bad_water.append("%s %s standing in water x=%.0f t=%.1f" % [typ, band, float(e.x), sim.time])
			if n == 9 and e.get("wading", false):
				bad_wade.append("%s wading in Iron Harbour x=%.0f" % [typ, float(e.x)])
			if e.get("wading", false) and not e.get("on_ice", false):
				if not Ground.water_under_or_behind(s, band, float(e.x), typ):
					bad_wade.append("%s wading on dry ground x=%.0f" % [typ, float(e.x)])
			if band == ice_band and ice_band != "" and Ground.on_ice(s, float(e.x)) and not e.get("on_ice", false) and typ in GROUND_FIGURES:
				bad_ice.append("%s on the lake ice x=%.0f" % [typ, float(e.x)])
			if e.get("on_ice", false) and not Ground.on_ice(s, float(e.x)):
				bad_ice.append("ice rifleman off the ice x=%.0f" % float(e.x))
			if typ in ["villager", "skier", "flamer"] and not Ground.on_ground(s, band, float(e.x)) and float(e.alpha) >= 0.99:
				bad_ground.append("%s off its ground span x=%.0f" % [typ, float(e.x)])
	var tag := "stage %d seed %d" % [n, seed]
	check(bad_face.is_empty(), tag + ": walkers face their travel " + str(bad_face.slice(0, 4)))
	check(bad_lava.is_empty(), tag + ": nobody stands in lava " + str(bad_lava.slice(0, 4)))
	check(bad_civ.is_empty(), tag + ": civilians stay on land " + str(bad_civ.slice(0, 4)))
	check(bad_wade.is_empty(), tag + ": wading only in water " + str(bad_wade.slice(0, 4)))
	check(bad_ice.is_empty(), tag + ": ice only for the ice event " + str(bad_ice.slice(0, 4)))
	check(bad_ground.is_empty(), tag + ": walkers stay on their ground " + str(bad_ground.slice(0, 4)))
	check(bad_water.is_empty(), tag + ": nobody stands in water " + str(bad_water.slice(0, 4)))
	check(int(walked.get("villager", 0)) > 0, tag + ": civilians actually walked")
	if n == 4:
		check(int(walked.get("skier", 0)) > 0, tag + ": skiers actually skied")
	if n == 6:
		check(int(walked.get("flamer", 0)) > 0, tag + ": flamers actually walked")
	if n == 8:
		check(int(walked.get("jeep", 0)) > 0, tag + ": buggies actually drove")
	if n == 9:
		check(int(walked.get("forklift", 0)) > 0, tag + ": forklifts actually drove")
	check(sim.state == "cleared", tag + ": stage clears (boss beaten), got " + str(sim.state))

func _camo_and_ice() -> void:
	var sim = StageSim.new()
	sim.setup(4, 5)
	sim.stage.ambient = []; sim.stage.waves = []
	var camo := 0
	for i in 60:
		var e: Dictionary = sim.spawn("rifleman", "far")
		if e.is_empty(): continue
		check(str(e.skin) in ["snow_rifleman", "snowcamo_rifleman"], "Snowbound riflemen wear snow skins")
		if e.get("camo", false): camo += 1
		sim.entities.erase(e)
	check(camo > 5 and camo < 40, "some Snowbound riflemen wear white camo (%d/60)" % camo)
	var ice: Dictionary = sim._spawn_on_ice({})
	check(not ice.is_empty(), "an ice rifleman can be planted on the lake")
	if not ice.is_empty():
		check(Ground.on_ice(sim.stage, float(ice.x)) and not ice.get("wading", false), "he stands on the ice before it cracks")
		var cracked := false
		for i in 300:
			sim.health = sim.max_health
			sim.step(1.0 / 30.0)
			if ice.get("cracked", false): cracked = true; break
		check(cracked, "the ice cracks under him")
		for i in 30: sim.step(1.0 / 30.0)
		check(ice.get("wading", false) and float(ice.submerge) > 0.4, "he sinks waist-deep through the crack")

func _bosses() -> void:
	for n in [2, 3, 4, 5, 6, 7, 8, 9]:
		var sim = StageSim.new()
		sim.setup(n, 2)
		sim.stage.ambient = []; sim.stage.waves = []
		var at := float(sim.stage.arena.t)
		sim.skip_to(at - 0.2)
		for i in 60:
			sim.health = sim.max_health
			sim.step(1.0 / 30.0)
		var b: Dictionary = sim.arena_boss()
		check(not b.is_empty(), "stage %d arena boss arrives" % n)
		if b.is_empty(): continue
		check(b.type == str(sim.stage.arena.type), "stage %d boss is the %s" % [n, b.type])
		# Run a while: the stage holds until the boss is destroyed.
		var fired := false
		for i in 900:
			sim.health = sim.max_health
			sim.step(1.0 / 30.0)
			for g in sim.enemy_nades:
				if str(g.get("kind", "")) in ["shell", "rocket", "missile"]: fired = true
		check(sim.state == "playing", "stage %d does not clear while the %s lives" % [n, b.type])
		if b.type != "gunboat" or b.get("gunner_alive", false):
			check(fired, "stage %d %s fires shootable projectiles" % [n, b.type])
		var sx: float = float(b.x) - sim.camera_x
		check(sx > 0.0 and sx < 1920.0, "stage %d boss stays on screen (sx %.0f)" % [n, sx])
		check(not Ground.in_lava(sim.stage, str(b.band), float(b.x)) or b.type in ["gunship"], "stage %d boss not in lava" % n)
		# A shootable projectile can be shot down.
		var shot := false
		for g in sim.enemy_nades:
			if float(g.t) > 0.05 and str(g.get("state", "")) == "fly":
				var p: Vector2 = sim.nade_screen_pos(g)
				shot = not sim.nade_at(p).is_empty()
				break
		if fired:
			check(shot or sim.enemy_nades.is_empty(), "stage %d boss projectile is hittable in flight" % n)

func _airstrike_dents_boss() -> void:
	var sim = StageSim.new()
	sim.setup(2, 4)
	sim.stage.ambient = []; sim.stage.waves = []
	sim.skip_to(150.0)
	var b: Dictionary = sim.spawn("tank", "mid", {"scale": 0.62})
	for i in 150: sim.health = sim.max_health; sim.step(1.0 / 30.0)
	var before := float(b.hp)
	sim.airstrike_impact()
	check(b.state != "dying" and float(b.hp) > 0.0, "an air strike dents the tank but does not kill it")
	check(float(b.hp) < before, "the air strike does some damage to the tank")

func _silo_cores_first() -> void:
	var sim = StageSim.new()
	sim.setup(6, 4)
	sim.stage.ambient = []; sim.stage.waves = []
	sim.skip_to(150.0)
	var b: Dictionary = sim.spawn("silo", "mid", {"scale": 0.62, "world_x": 3420, "world_y": 722})
	for i in 150: sim.health = sim.max_health; sim.step(1.0 / 30.0)
	check(sim.is_hittable(b), "the silo is hittable once raised")
	var hp := float(b.hp)
	var box: Rect2 = sim.boss_box(b)
	var hull := Vector2(box.get_center().x - sim.camera_x, box.position.y + box.size.y * 0.6)
	for i in 10: sim.damage_entity(b, 5.0, hull)
	check(float(b.hp) == hp, "the silo hull ignores hits while a core glows")
	for p in b.parts:
		for i in 10:
			if p.alive: sim.damage_entity(b, 5.0, sim.boss_part_rect(b, p).get_center())
	check(sim.boss_parts_alive(b, "core") == 0, "all three cores can be destroyed")
	check(b.state == "dying" or float(b.hp) <= 0.0, "the launcher goes up with its last core")

func _gunboat_art() -> void:
	check(SpriteArt.tex("boss_speedboat") != null, "cannon speedboat art loads")
	check(StageSim.SIZES.gunboat == Vector2(714, 270), "gunboat hitbox matches the cannon speedboat")
	for name in ["boss_tank", "boss_snowcat", "boss_gunship", "boss_silo"]:
		check(SpriteArt.tex(name) != null, name + " art loads")
	for name in ["snow_skier", "dam_abseiler", "dam_turret", "ash_flamer_walk", "ash_flamer_fire", "ash_drone",
			"snow_rifleman_front_aim", "snowcamo_rifleman_front_aim", "dam_rifleman_front_aim", "ash_rifleman_front_aim"]:
		check(SpriteArt.tex(name) != null, name + " art loads")
	# White outline ring at mid/far for every 0.6.0 figure.
	for skin in SpriteArt.BOOST_SKINS:
		check(SpriteArt.outline_boost({"type": "rifleman", "skin": skin, "band": "far"}), skin + " gets the white outline at far")
	for typ in SpriteArt.BOOST_TYPES:
		check(SpriteArt.outline_boost({"type": typ, "band": "mid"}), typ + " gets the white outline at mid")

func _civilian_maps() -> void:
	# Lava spans never overlap any band's ground spans; water spans never
	# overlap land on the same band (civilians only use land).
	for n in [4, 5, 6, 7, 8, 9]:
		var s := StageData.load_stage(n)
		for band in ["far", "mid", "near"]:
			for lv in Ground.lava_spans(s, band):
				for g in Ground.ground_spans(s, band):
					var overlap := minf(float(lv[1]), float(g[1])) - maxf(float(lv[0]), float(g[0]))
					check(overlap <= 0.0, "stage %d %s ground %s stays off lava %s" % [n, band, str(g), str(lv)])
		for x in range(0, 3840, 40):
			for band in ["far", "mid", "near"]:
				if Ground.on_land(s, band, float(x)):
					check(not Ground.in_lava(s, band, float(x)), "stage %d land is never lava at %s x=%d" % [n, band, x])
