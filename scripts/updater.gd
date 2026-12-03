class_name Updater
extends Node
## 0.7.0 update notifier. Once per launch it asks the public GitHub releases
## list for quietbytehq/firebreak (pre-releases included, drafts skipped) and,
## when a vX.Y.Z tag is newer than config/version, the title screen shows
## "Update available: vX.Y.Z". Under snap the player is told to run
## `sudo snap refresh firebreak-game` (the snap also refreshes by itself);
## elsewhere a button opens the release page in the browser.
##
## It never blocks or delays the game: the request runs in the background
## with a 5 second timeout, and any failure (offline, rate limit, bad reply)
## is dropped silently. Players can turn it off in the title menu. Nothing is
## sent except the request itself; no player data is attached.

signal update_found(tag: String, url: String)

const REPO := "quietbytehq/firebreak"
const API_URL := "https://api.github.com/repos/quietbytehq/firebreak/releases?per_page=30"
const RELEASES_URL := "https://github.com/quietbytehq/firebreak/releases"
const SNAP_NAME := "firebreak-game"
const TIMEOUT := 5.0

## One check per launch, shared by every Updater instance.
static var checked := false

var latest_tag := ""
var latest_url := ""
var request: HTTPRequest

## "v1.2.3" or "1.2.3" -> [1, 2, 3]; anything else -> [].
static func parse_semver(tag: String) -> Array:
	var s := tag.strip_edges()
	if s.begins_with("v") or s.begins_with("V"):
		s = s.substr(1)
	var re := RegEx.create_from_string("^(\\d+)\\.(\\d+)\\.(\\d+)$")
	var m := re.search(s)
	if m == null:
		return []
	return [int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3))]

## -1 if a < b, 0 if equal, 1 if a > b. Unparseable versions compare as equal
## so a bad tag never produces a notice.
static func compare(a: String, b: String) -> int:
	var pa := parse_semver(a)
	var pb := parse_semver(b)
	if pa.is_empty() or pb.is_empty():
		return 0
	for i in 3:
		if int(pa[i]) != int(pb[i]):
			return -1 if int(pa[i]) < int(pb[i]) else 1
	return 0

static func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))

## Newest release in a GitHub releases JSON body that is newer than
## `current`, as {"tag", "url"}; {} when there is none or the body is bad.
static func newer_release(body: String, current: String) -> Dictionary:
	# JSON.new().parse() reports errors through its return value instead of
	# printing them, so a bad reply stays silent.
	var json := JSON.new()
	if json.parse(body) != OK:
		return {}
	var data = json.data
	if not (data is Array):
		return {}
	var best := {}
	for r in data:
		if not (r is Dictionary) or bool(r.get("draft", false)):
			continue
		var tag := str(r.get("tag_name", ""))
		if not tag.begins_with("v") or parse_semver(tag).is_empty():
			continue
		if compare(tag, current) <= 0:
			continue
		if best.is_empty() or compare(tag, str(best.tag)) > 0:
			var url := str(r.get("html_url", ""))
			if not url.begins_with("https://github.com/" + REPO + "/"):
				url = RELEASES_URL
			best = {"tag": tag, "url": url}
	return best

static func is_snap() -> bool:
	return OS.has_environment("SNAP") and OS.get_environment("SNAP") != ""

## The notice lines for the title screen: [headline, how-to].
static func message(tag: String, snap: bool) -> Array:
	if snap:
		return ["Update available: " + tag, "Run: sudo snap refresh " + SNAP_NAME + "  (snaps also update automatically)"]
	return ["Update available: " + tag, "OPEN RELEASE PAGE"]

## Opens the release page the same way the global scores link does
## (xdg-open under snap, OS.shell_open elsewhere).
static func open_release(url: String = RELEASES_URL) -> void:
	if not url.begins_with("https://github.com/" + REPO + "/"):
		url = RELEASES_URL
	Online.open_site(url)

## Starts the background check. Returns false (and does nothing) when it is
## turned off or already ran this launch.
func start(enabled: bool = true, url: String = API_URL) -> bool:
	if not enabled or checked:
		return false
	checked = true
	request = HTTPRequest.new()
	request.timeout = TIMEOUT
	add_child(request)
	request.request_completed.connect(_on_completed)
	var headers := PackedStringArray(["Accept: application/vnd.github+json", "User-Agent: Firebreak/" + current_version()])
	if request.request(url, headers, HTTPClient.METHOD_GET) != OK:
		_drop()
		return false
	return true

func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_drop()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	handle_body(body.get_string_from_utf8())

## Used by the request and by tests: silently ignores anything unusable.
func handle_body(text: String) -> void:
	var found := newer_release(text, current_version())
	if found.is_empty():
		return
	latest_tag = str(found.tag)
	latest_url = str(found.url)
	update_found.emit(latest_tag, latest_url)

func _drop() -> void:
	if request:
		request.queue_free()
		request = null
