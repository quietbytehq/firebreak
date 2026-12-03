extends SceneTree
## 0.7.0 update notifier: version compare, the snap and non-snap notices,
## and that every failure is silent and never blocks the title.
const Updater := preload("res://scripts/updater.gd")
const TitleScreen := preload("res://scripts/title_screen.gd")
const Scores := preload("res://scripts/scores.gd")
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(label)
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame

var found := []
func _on_found(tag: String, url: String) -> void:
	found.append([tag, url])

func run() -> void:
	# Version compare.
	check(Updater.parse_semver("v0.7.0") == [0, 7, 0], "parses v0.7.0")
	check(Updater.parse_semver("1.10.2") == [1, 10, 2], "parses 1.10.2")
	check(Updater.parse_semver("v0.7").is_empty() and Updater.parse_semver("latest").is_empty() and Updater.parse_semver("v0.7.0-rc1").is_empty(), "rejects tags that are not X.Y.Z")
	check(Updater.compare("v0.7.1", "0.7.0") == 1, "0.7.1 is newer than 0.7.0")
	check(Updater.compare("v0.7.0", "0.7.0") == 0, "same version is not newer")
	check(Updater.compare("v0.6.9", "0.7.0") == -1, "0.6.9 is older than 0.7.0")
	check(Updater.compare("v0.10.0", "0.9.0") == 1, "compares numerically, not as text")
	check(Updater.compare("v1.0.0", "0.99.99") == 1, "major version wins")
	check(Updater.compare("garbage", "0.7.0") == 0, "a bad tag never counts as newer")
	check(Updater.current_version() == "0.7.0", "config/version is 0.7.0")
	# Release list: pre-releases with vX.Y.Z tags count, drafts and odd tags do not.
	var body := JSON.stringify([
		{"tag_name": "v0.9.0", "draft": true, "prerelease": false, "html_url": "https://github.com/quietbytehq/firebreak/releases/tag/v0.9.0"},
		{"tag_name": "v0.8.1", "draft": false, "prerelease": true, "html_url": "https://github.com/quietbytehq/firebreak/releases/tag/v0.8.1"},
		{"tag_name": "v0.8.0", "draft": false, "prerelease": false, "html_url": "https://github.com/quietbytehq/firebreak/releases/tag/v0.8.0"},
		{"tag_name": "nightly", "draft": false, "prerelease": true},
		{"tag_name": "v0.6.0", "draft": false, "prerelease": false}])
	var r := Updater.newer_release(body, "0.7.0")
	check(str(r.get("tag", "")) == "v0.8.1", "picks the newest non-draft release, pre-releases included (got %s)" % str(r))
	check(str(r.get("url", "")).ends_with("/tag/v0.8.1"), "links that release's page")
	check(Updater.newer_release(body, "0.9.0").is_empty(), "no notice when already newest")
	var odd := JSON.stringify([{"tag_name": "v1.0.0", "html_url": "https://example.com/evil"}])
	check(str(Updater.newer_release(odd, "0.7.0").get("url", "")) == Updater.RELEASES_URL, "an off-repo link falls back to the project release page")
	# Messages.
	var snap := Updater.message("v0.8.0", true)
	check(str(snap[0]) == "Update available: v0.8.0", "snap headline")
	check(str(snap[1]).contains("sudo snap refresh firebreak-game"), "snap tells the player to run snap refresh")
	var plain := Updater.message("v0.8.0", false)
	check(str(plain[0]) == "Update available: v0.8.0" and not str(plain[1]).contains("snap"), "non-snap shows a release-page button, no snap command")
	check(Updater.API_URL.begins_with("https://api.github.com/repos/quietbytehq/firebreak/releases"), "asks the project's own releases list")
	# Failure is silent.
	var u = Updater.new(); root.add_child(u)
	u.update_found.connect(_on_found)
	for bad in ["", "not json", "{\"message\": \"API rate limit exceeded\"}", "[]", "[{\"tag_name\": 5}]"]:
		u.handle_body(bad)
	check(found.is_empty() and u.latest_tag == "", "bad or empty replies are ignored silently")
	u._on_completed(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	u._on_completed(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
	u._on_completed(HTTPRequest.RESULT_SUCCESS, 403, PackedStringArray(), body.to_utf8_buffer())
	check(found.is_empty(), "offline, timeout and HTTP errors are silent")
	u._on_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), body.to_utf8_buffer())
	check(found.size() == 1 and str(found[0][0]) == "v0.8.1", "a good reply reports the newer release once")
	# Toggle and once per launch.
	Updater.checked = false
	var off = Updater.new(); root.add_child(off)
	check(not off.start(false, "http://127.0.0.1:9/none") and not Updater.checked, "turned off: no request at all")
	var on = Updater.new(); root.add_child(on)
	var t0 := Time.get_ticks_msec()
	var started: bool = on.start(true, "http://127.0.0.1:9/releases")
	check(Time.get_ticks_msec() - t0 < 200, "starting the check returns at once (non-blocking)")
	check(started and Updater.checked, "the check starts when on")
	check(on.request != null and absf(on.request.timeout - 5.0) < 0.01, "request has a 5 s timeout")
	check(not Updater.new().start(true), "at most one check per launch")
	for i in 120:
		await process_frame
		if on.request == null: break
	check(on.latest_tag == "", "an unreachable server stays silent")
	var defaults := Scores.load_settings()
	check(defaults.has("update_check"), "settings have the update_check toggle")
	# Title notice.
	var ts = TitleScreen.new(); root.add_child(ts); await frames(2)
	check(ts.update_lines().is_empty() and not ts.update_hit(ts.UPDATE_RECT.get_center()), "no notice before a release is found")
	ts.show_update("v0.8.0", Updater.RELEASES_URL, false)
	check(ts.update_lines()[0] == "Update available: v0.8.0", "title shows Update available: v0.8.0")
	check(ts.update_hit(ts.UPDATE_RECT.get_center()), "non-snap notice is a button")
	ts.show_update("v0.8.0", Updater.RELEASES_URL, true)
	check(not ts.update_hit(ts.UPDATE_RECT.get_center()) and str(ts.update_lines()[1]).contains("snap refresh"), "snap notice shows the refresh command, no button")
	check(not ts.UPDATE_RECT.intersects(ts.NAME_RECT) and not ts.UPDATE_RECT.intersects(ts.SCORES_RECT), "notice does not cover the name or the score table")
	# Nine stage tabs fit the score plate as numbers; the full name shows above the table.
	var defs: Array = ts.tab_defs()
	check(defs.size() == 10 and str(defs[9].title) == "9", "nine stage tabs use short numbers")
	ts.select_tab("8")
	check(ts.tab_name() == "Canyon Airfield", "the chosen stage's name is shown above its table")
	var tw: float = (ts.SCORES_RECT.size.x - 24.0) / float(defs.size())
	var tf = ts.ui_font_bold
	var fits := true
	for d in defs:
		if tf.get_string_size(str(d.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > tw - 4.0: fits = false
	check(fits, "every score tab label fits its slot")
	print("Updater: ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)
