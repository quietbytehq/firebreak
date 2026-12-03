extends SceneTree
## Campaign and stage data load, validate, and difficulty rises per stage.
const StageData := preload("res://scripts/stage_data.gd")
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var c := StageData.campaign()
	check(c.get("stages", []).size() == 12, "campaign plans 12 stages")
	var s := StageData.load_stage(1)
	check(not s.is_empty(), "stage 1 loads")
	check(s.get("name", "") == "River Village", "stage 1 is River Village")
	check(float(s.duration) <= 180.0, "stage is at most 3 minutes")
	var problems := StageData.validate(s)
	check(problems.is_empty(), "stage 1 validates: " + str(problems))
	check(ResourceLoader.exists(str(s.background)), "background exists")
	var tex: Texture2D = load(str(s.background))
	check(tex != null and tex.get_height() == 1080, "background is 1080 px tall")
	check(tex != null and tex.get_width() >= int(s.world_width), "background covers the world width")
	var types := {}
	for w in s.waves: types[w.type] = true
	for t in ["rifleman", "mg", "paratrooper", "food", "powerup", "villager"]:
		check(types.has(t) or s.ambient.any(func(r): return r.type == t), "stage uses " + t)
	check(float(s.bands.far.scale) < float(s.bands.mid.scale) and float(s.bands.mid.scale) < float(s.bands.near.scale), "far < mid < near scale")
	check(float(s.bands.far.damage) < float(s.bands.near.damage), "near enemies hit harder")
	check(s.has("ground") and (s.ground.near.points as Array).size() >= 2, "stage 1 has a near ground map")
	var g1: Array = s.ground.near.points[0]
	check(float(g1[1]) <= 940.0, "stage 1 near ground starts at or above the HUD lip")
	var s2 := StageData.load_stage(2)
	check(not s2.is_empty(), "stage 2 loads")
	check(s2.get("name", "") == "Dune Sea", "stage 2 is Dune Sea")
	var p2 := StageData.validate(s2)
	check(p2.is_empty(), "stage 2 validates: " + str(p2))
	var s3 := StageData.load_stage(3)
	check(not s3.is_empty(), "stage 3 loads")
	check(s3.get("name", "") == "Coral Coast", "stage 3 is Coral Coast")
	var p3 := StageData.validate(s3)
	check(p3.is_empty(), "stage 3 validates: " + str(p3))
	for n in [4, 5, 6, 7, 8, 9]:
		var sn := StageData.load_stage(n)
		check(not sn.is_empty() and StageData.validate(sn).is_empty(), "stage %d loads and validates" % n)
	check(StageData.load_stage(10).is_empty(), "unbuilt stages from 10 on are not playable yet")
	check(str(StageData.stage_entry(2).get("name", "")) == "Dune Sea", "stage 2 is named Dune Sea")
	check(StageData.next_playable(1) == 2, "next playable after stage 1 is Dune Sea")
	check(StageData.next_playable(2) == 3, "next playable after stage 2 is Coral Coast")
	check(StageData.next_playable(3) == 4, "next playable after Coral Coast is Snowbound Pass")
	check(StageData.next_playable(6) == 7, "next playable after Volcanic Island Base is Night City Ruins")
	check(StageData.next_playable(8) == 9, "next playable after Canyon Airfield is Iron Harbour")
	check(StageData.next_playable(9) == 0, "no playable stage after Iron Harbour yet")
	var prev := StageData.difficulty(1)
	for n in range(2, 13):
		var d := StageData.difficulty(n)
		for k in ["damage", "density", "fire_rate", "quota"]:
			check(float(d[k]) > float(prev[k]), "difficulty %s rises at stage %d" % [k, n])
		check(float(d.accuracy) >= float(prev.accuracy), "accuracy does not fall at stage %d" % n)
		check(float(d.telegraph) <= float(prev.telegraph), "warning time shrinks at stage %d" % n)
		prev = d
	check(float(StageData.difficulty(12).accuracy) <= 0.85, "accuracy is capped")
	var broken := s.duplicate(true); broken.duration = 200.0; broken.waves.append({"t": 1.0, "type": "dragon"})
	check(StageData.validate(broken).size() >= 2, "validator catches bad stages")
	print("Stage data: ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)
