extends SceneTree
const StageSim := preload("res://scripts/stage_sim.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	for n in [1,2,3,4,5,6]:
		var sim = StageSim.new()
		sim.setup(n, 11)

		var types := {}
		var t := 0.0
		var boss_seen := false
		while t < 200.0 and sim.state == "playing":
			sim.health = 100.0
			sim.step(1.0/30.0)
			t += 1.0/30.0
			for e in sim.entities:
				types[e.type] = int(types.get(e.type, 0)) + 1
				if e.type in sim.BOSS_TYPES: boss_seen = true
			if boss_seen and fmod(t, 0.5) < 0.034:
				# Shoot the boss parts to make sure it can die.
				for e in sim.entities.duplicate():
					if e.type in sim.BOSS_TYPES and sim.is_hittable(e):
						var hb: Rect2 = sim.hitbox(e)
						sim.damage_entity(e, 3.0, Vector2(hb.get_center().x - sim.camera_x, hb.get_center().y))
						for p in e.get("parts", []):
							if p.alive:
								sim.damage_entity(e, 3.0, sim.boss_part_rect(e, p).get_center())
		var ks := types.keys(); ks.sort()
		print("stage ", n, " state=", sim.state, " t=", snapped(t, 0.1), " kills=", sim.kills, " boss=", boss_seen, " arena_done=", sim.arena_done if "arena_done" in sim else "?", " types=", ks)
	quit(0)
