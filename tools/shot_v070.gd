extends SceneTree
## 0.7.0 review shots: Night City Ruins, Canyon Airfield and Iron Harbour
## mid-play (civilians, snipers on their spots, RPG teams, buggies,
## paratroopers, forklifts), the title card, each arena boss and its damaged
## look, plus the title-screen update notice.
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
		# Particles only age on view frames, so backblast puffs from every RPG
		# shot fired during the fast-forward would hang in the air.
		main.view.particles.clear()
		main.view.blasts.clear(); main.view.flashes.clear(); main.view.rings.clear()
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

func add_snipers(main: Node, n: int) -> void:
	for i in n:
		main.sim.spawn("sniper", "far")

func run() -> void:
	var out := str(OS.get_environment("FIREBREAK_SHOT_DIR"))
	if out == "":
		out = "/tmp/firebreak_v070"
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
	# Title-screen update notice (non-snap button).
	main.title_screen.show_update("v0.7.1", "https://github.com/quietbytehq/firebreak/releases", false)
	await frames(6)
	await capture(main, out.path_join("title_update.png"))
	main.title_screen.show_update("v0.7.1", "https://github.com/quietbytehq/firebreak/releases", true)
	await frames(6)
	await capture(main, out.path_join("title_update_snap.png"))
	main.title_screen.show_update("", "", false)
	var plan := {7: [20.0, 60.0, 105.0], 8: [25.0, 70.0, 110.0], 9: [20.0, 65.0, 110.0]}
	for n in [7, 8, 9]:
		main.qa = {"seed": 27 + n}
		main.begin_run()
		main.start_stage(n)
		await frames(30)
		# Title card with the radio plate (must not overlap).
		await capture(main, out.path_join("s%d_title.png" % n))
		main.sim.health = main.sim.max_health
		for t in plan[n]:
			advance(main, t - 3.0)
			add_civilians(main, 2)
			if n in [7, 9]: add_snipers(main, 3)
			if n == 8:
				main.sim.spawn("paratrooper", "mid")
				main.sim.spawn("jeep", "near")
			if n == 9: main.sim.spawn("forklift", "mid")
			if n == 7:
				advance(main, t - 1.5)
				main.sim.spawn("rpg", "mid")
			advance(main, t)
			quiet(main)
			await capture(main, out.path_join("s%d_t%03d.png" % [n, int(t)]))
			print("s", n, " t", t, ": ", describe(main))
		var at := float(main.sim.stage.arena.t)
		advance(main, at + 2.0)
		quiet(main)
		await capture(main, out.path_join("s%d_boss_in.png" % n))
		advance(main, at + 8.0)
		quiet(main)
		await capture(main, out.path_join("s%d_boss.png" % n))
		print("s", n, " boss: ", describe(main))
		var b: Dictionary = main.sim.arena_boss()
		if not b.is_empty():
			var knocked := 0
			for p in b.get("parts", []):
				if p.alive and p.kind != "weak" and knocked < 2:
					for i in 12: main.sim.damage_entity(b, 3.0, main.sim.boss_part_rect(b, p).get_center())
					knocked += 1
			advance(main, at + 10.0)
			quiet(main)
			await capture(main, out.path_join("s%d_boss_hit.png" % n))
	print("shot_v070 done")
	quit(0)
