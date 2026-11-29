extends SceneTree
## 0.6.0 review shots: every stage mid-play (civilians walking, waders),
## each arena boss, and the Snowbound ice / Volcanic flamer beats.
const Scores := preload("res://scripts/scores.gd")

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func capture(main: Node, path: String) -> void:
	await frames(4)
	var img := main.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("wrote ", path)

func advance(main: Node, to_t: float) -> void:
	var sim = main.sim
	while sim.time < to_t and sim.state == "playing":
		sim.health = sim.max_health
		sim.step(1.0 / 30.0)
	sim.health = sim.max_health

func quiet(main: Node) -> void:
	if main.view:
		main.view.title_card = 0.0
		# Fast-forwarding skips view frames, so callouts and the hurt vignette
		# pile up; clear them so the shot shows the scene, not the backlog.
		main.view.popups.clear()
		main.view.hurt = 0.0
		main.view.blood = 0.0
		main.view.screen_flash = 0.0
		# Red edge bars and lower chevron are the incoming-hit side markers
		# (StageView.hit_marks); review shots leave them out.
		main.view.qa_hide_hit_marks = true
		main.view.hit_marks.clear()
		main.view.incoming.clear()
	if main.dialogue:
		main.dialogue.current = {}
		main.dialogue.queue.clear()

func add_civilians(main: Node, n: int) -> void:
	for i in n:
		for band in ["mid", "far", "near"]:
			var p: Vector2 = main.sim.pick_point(band, 200.0, 0.2 + 0.3 * i)
			if p.x >= 0.0 and band != "near":
				main.sim.spawn("villager", band, {"world_x": p.x})
				break

func describe(main: Node) -> String:
	var parts := []
	for e in main.sim.entities:
		var s := "%s/%s x%d f%d" % [e.type, str(e.get("band", "")), int(e.x), int(e.facing)]
		if e.get("wading", false): s += " wade"
		if e.type == "villager": s += " vx%d" % int(e.vx)
		parts.append(s)
	return ", ".join(parts)

func run() -> void:
	var out := str(OS.get_environment("FIREBREAK_SHOT_DIR"))
	if out == "":
		out = "/tmp/firebreak_v060"
	DirAccess.make_dir_recursive_absolute(out)
	Scores.save_player_name("ACE")
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(10)
	main.settings.fullscreen = false
	main.settings.airstrike_hint_seen = true
	if main.view:
		main.view.qa_hide_hit_marks = true
	var plan := {
		1: [60.0], 2: [70.0], 3: [40.0, 100.0],
		4: [14.5, 60.0, 115.0], 5: [45.0, 100.0], 6: [30.0, 80.0, 120.0],
	}
	for n in [1, 2, 3, 4, 5, 6]:
		main.qa = {"seed": 17 + n}
		main.begin_run()
		main.start_stage(n)
		await frames(4)
		main.sim.health = main.sim.max_health
		for t in plan[n]:
			advance(main, t - 3.0)
			add_civilians(main, 2)
			advance(main, t)
			quiet(main)
			await capture(main, out.path_join("s%d_t%03d.png" % [n, int(t)]))
			print("s", n, " t", t, ": ", describe(main))
		if main.sim.has_arena():
			var at := float(main.sim.stage.arena.t)
			advance(main, at + 7.0)
			quiet(main)
			await capture(main, out.path_join("s%d_boss.png" % n))
			print("s", n, " boss: ", describe(main))
			# Knock out a gunner / pod / core so the damaged look is reviewed too.
			var b: Dictionary = main.sim.arena_boss()
			if not b.is_empty():
				for p in b.get("parts", []):
					if p.alive and p.kind != "weak":
						for i in 12: main.sim.damage_entity(b, 3.0, main.sim.boss_part_rect(b, p).get_center())
						break
				if b.type == "gunboat":
					main.sim.damage_entity(b, 9.0, main.sim.gunner_rect(b).get_center())
				advance(main, at + 9.0)
				quiet(main)
				await capture(main, out.path_join("s%d_boss_hit.png" % n))
	print("shot_v060 done")
	quit(0)
