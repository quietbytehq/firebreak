extends RefCounted
## Painted sprites for Firebreak (0.2.0, front-facing enemies 0.2.1). Draws characters, pickups and
## vehicles from the masters in assets/sprites/, sized so each figure fills its
## gameplay hitbox. Feet-anchored figures sit on the ground point; pickups, FX
## and vehicles are centre-anchored. Light (tint/haze) is applied per depth
## band by shaders/entity_light.gdshader on the layer that draws the sprite.
## Child villager art is never loaded: the game only spawns adults.

const Meta := preload("res://scripts/sprite_meta.gd")
const UNIT_DIR := "res://assets/sprites/units/"
const VEHICLE_DIR := "res://assets/sprites/vehicles/"
## Barrel tips, in master pixels relative to the sprite anchor. Side poses
## (death frames, heli) face right; the 0.2.1 front poses aim out of the
## screen at the player with the barrel drawn left of the body (see FRONT_NATIVE).
const MUZZLE := {
	"stand": Vector2(-13, -345), "stand_tq": Vector2(-24, -338), "kneel": Vector2(-26, -250),
	"mg": Vector2(1, -210), "descend": Vector2(-24, -411), "heli": Vector2(250, 47),
}
## Front/three-quarter sprites are painted turned slightly to the viewer's
## left. They are mirrored for enemies left of centre so every gun turns in
## toward the player, never along the battlefield at other soldiers.
const FRONT_NATIVE := -1.0
## Stage 1 villager walk and hit frames are painted facing left, so they are
## flipped when the figure walks right. Dune Sea robes are painted facing right.
const VILLAGER_NATIVE := -1.0
const VILLAGER_NATIVE_KIND := {
	"farmer": -1.0, "woman": -1.0, "elder": -1.0,
	"robe_man": 1.0, "robe_woman": 1.0,
	"town_man": 1.0, "town_woman": 1.0,
	"wood_man": 1.0, "engineer": 1.0, "worker_man": 1.0, "worker_woman": 1.0,
	"city_man": 1.0, "city_woman": 1.0, "crew_man": 1.0, "crew_woman": 1.0, "dock_man": 1.0, "dock_woman": 1.0,
}
## 0.6.0 / 0.7.0 civilians (walk sheets named <kind>_walk_0N).
const PLAIN_VILLAGER_KINDS := ["wood_man", "engineer", "worker_man", "worker_woman",
	"city_man", "city_woman", "crew_man", "crew_woman", "dock_man", "dock_woman"]
## 0.6.0 rifleman skins; their baked outline is thin at mid/far, so they get
## the screen-space white ring there (white outlines at every depth).
const BOOST_SKINS := ["snow_rifleman", "snowcamo_rifleman", "dam_rifleman", "ash_rifleman",
	"city_rifleman", "air_rifleman", "dock_rifleman"]
const BOOST_TYPES := ["skier", "abseiler", "turret", "flamer", "drone", "rpg", "forklift"]
## Boss sprite per type (all painted facing right).
const BOSS_SPRITE := {"tank": "boss_tank", "snowcat": "boss_snowcat", "gunship": "boss_gunship", "silo": "boss_silo", "gunboat": "boss_speedboat",
	"breach_tank": "boss_breach_tank", "cargo": "boss_cargo", "cutter": "boss_cutter"}

static func villager_native(e: Dictionary) -> float:
	return float(VILLAGER_NATIVE_KIND.get(str(e.get("kind", "farmer")), VILLAGER_NATIVE))
## Hitbox height each reference frame is scaled to (matches StageSim.SIZES).
const TARGET_H := {"rifleman": 360.0, "kneel": 250.0, "villager": 340.0, "mg": 240.0, "paratrooper": 350.0, "sniper": 240.0, "camel": 360.0, "pier_gunner": 250.0, "rusher": 360.0, "grenadier": 250.0,
	"skier": 300.0, "abseiler": 350.0, "turret": 240.0, "flamer": 360.0, "rpg": 360.0}
## On-screen height of the whole descending paratrooper (canopy to boots) at scale 1.
const PARA_TOTAL_H := 712.0
## Every frame an enemy uses while aiming or firing: all face the player.
const FRONT_FRAMES := ["rifleman_front_aim", "rifleman_front_fire", "rifleman_tq_aim", "rifleman_tq_fire",
	"rifleman_kneel_front", "rifleman_kneel_front_flash", "mg_front", "mg_front_flash",
	"paratrooper_front", "paratrooper_front_flash",
	"dune_rifleman_front_aim", "dune_rifleman_front_fire", "dune_rifleman_tq_aim", "dune_rifleman_tq_fire",
	"dune_rifleman_kneel_front", "dune_rifleman_kneel_front_flash", "dune_sniper", "dune_sniper_flash",
	"coral_rifleman_front_aim", "coral_rifleman_front_fire", "coral_rifleman_tq_aim", "coral_rifleman_tq_fire",
	"coral_rifleman_kneel_front", "coral_rifleman_kneel_front_flash", "coast_pier_gunner",
	"coast_rusher_charge", "coast_grenadier_aim", "coast_grenadier_throw",
	"snow_rifleman_front_aim", "snow_rifleman_front_fire", "snow_rifleman_tq_aim", "snow_rifleman_tq_fire",
	"snow_rifleman_kneel_front", "snow_rifleman_kneel_front_flash",
	"snowcamo_rifleman_front_aim", "snowcamo_rifleman_front_fire", "snowcamo_rifleman_tq_aim", "snowcamo_rifleman_tq_fire",
	"snowcamo_rifleman_kneel_front", "snowcamo_rifleman_kneel_front_flash",
	"dam_rifleman_front_aim", "dam_rifleman_front_fire", "dam_rifleman_tq_aim", "dam_rifleman_tq_fire",
	"dam_rifleman_kneel_front", "dam_rifleman_kneel_front_flash",
	"ash_rifleman_front_aim", "ash_rifleman_front_fire", "ash_rifleman_tq_aim", "ash_rifleman_tq_fire",
	"ash_rifleman_kneel_front", "ash_rifleman_kneel_front_flash", "dam_turret", "dam_abseiler",
	"city_rifleman_front_aim", "city_rifleman_front_fire", "city_rifleman_tq_aim", "city_rifleman_tq_fire",
	"city_rifleman_kneel_front", "city_rifleman_kneel_front_flash",
	"air_rifleman_front_aim", "air_rifleman_front_fire", "air_rifleman_tq_aim", "air_rifleman_tq_fire",
	"air_rifleman_kneel_front", "air_rifleman_kneel_front_flash",
	"dock_rifleman_front_aim", "dock_rifleman_front_fire", "dock_rifleman_tq_aim", "dock_rifleman_tq_fire",
	"dock_rifleman_kneel_front", "dock_rifleman_kneel_front_flash",
	"city_sniper", "dock_sniper", "city_rpg_aim", "air_paratrooper_front"]
const PICKUP_ITEM := {
	"rice": "food_rice", "fruit": "food_crate", "canteen": "food_canteen", "ration": "food_medkit",
	"dates": "food_dates", "bread": "food_bread", "waterskin": "food_waterskin",
	"mango": "food_mango", "coconut": "food_coconut", "water": "food_water",
	"ammo": "power_ammo", "grenade": "power_grenade", "rapid": "power_weapon", "spread": "power_weapon",
	"power": "power_weapon", "airstrike": "power_weapon", "cash": "power_cash", "cash_small": "power_cash", "cash_large": "power_cash",
}
const PICKUP_LABEL := {
	"rice": "RICE", "fruit": "FRUIT", "canteen": "WATER", "ration": "MEDKIT", "dates": "DATES", "bread": "BREAD", "waterskin": "WATER",
	"mango": "MANGO", "coconut": "COCONUT", "water": "WATER", "ammo": "AMMO", "grenade": "GRENADES",
	"rapid": "RAPID", "spread": "SPREAD", "power": "POWER", "airstrike": "AIR STRIKE",
	"cash": "$150", "cash_small": "$150", "cash_large": "$400",
}

static var cache := {}

static func meta(name: String) -> Array:
	if Meta.UNITS.has(name): return Meta.UNITS[name]
	return Meta.VEHICLES.get(name, [])

static func tex(name: String) -> Texture2D:
	if cache.has(name): return cache[name]
	if name.contains("child"):
		return null   # adults only
	var path := (UNIT_DIR if Meta.UNITS.has(name) else VEHICLE_DIR) + name + ".png"
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	cache[name] = t
	return t

## Loads every sprite up front so the first appearance of a figure never stalls a frame.
static func preload_all() -> int:
	var n := 0
	for name in Meta.UNITS.keys() + Meta.VEHICLES.keys():
		if tex(str(name)) != null: n += 1
	return n

static func loaded_names() -> Array:
	var out := []
	for k in cache.keys():
		if cache[k] != null: out.append(k)
	return out

## Height of the opaque figure between its top and the anchor (feet).

## Stage-2 militia use dune_rifleman_* frames; missing names fall back to stage 1.
static func _skinned(e: Dictionary, name: String) -> String:
	var skin := str(e.get("skin", ""))
	if skin != "" and name.begins_with("rifleman"):
		var alt := skin + name.substr(8)
		if tex(alt) != null:
			return alt
	return name

static func fig_h(name: String) -> float:
	var m := meta(name)
	return float(m[3] - m[5]) if not m.is_empty() else 1.0

## Draws a sprite with its anchor at pos. k = uniform scale, facing flips x.
static func draw(ci: CanvasItem, name: String, pos: Vector2, k: float, facing: float = 1.0, mod: Color = Color(1, 1, 1), rot: float = 0.0) -> void:
	var t := tex(name)
	if t == null: return
	var m := meta(name)
	ci.draw_set_transform(pos, rot, Vector2(k * facing, k))
	ci.draw_texture(t, Vector2(-m[2], -m[3]), mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Draws only the top `frac` of a feet-anchored figure with the cut on the
## ground line, so soldiers rise from (and sink behind) cover.
static func draw_rising(ci: CanvasItem, name: String, pos: Vector2, k: float, facing: float, mod: Color, frac: float) -> void:
	var t := tex(name)
	if t == null or frac <= 0.0: return
	var m := meta(name)
	var cut: float = float(m[5]) + clampf(frac, 0.0, 1.0) * float(m[3] - m[5])
	ci.draw_set_transform(pos, 0.0, Vector2(k * facing, k))
	ci.draw_texture_rect_region(t, Rect2(-m[2], -cut, m[0], cut), Rect2(0, 0, m[0], cut), mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Stage 1 baked outlines are sized for the near band, so they shrink below a
## pixel at mid and far. A short screen-space ring keeps a ~2px white edge at
## those bands, matching the on-screen width of Dune Sea and Coral Coast
## (whose larger masters already hold that width). Near figures stay baked-only.
const OUTLINE_MIN_WHITE := 2.2
const OUTLINE_MIN_DARK := 1.1

static func outline_boost(e: Dictionary) -> bool:
	if str(e.get("band", "")) == "near":
		return false
	if str(e.type) in BOOST_TYPES:
		return true
	# 0.7.0 per-stage sprites (window snipers, desert paratroopers, the buggy).
	if str(e.get("sprite", "")) != "":
		return true
	# River Village skins and the 0.6.0 skins. Dune/coral/coast art already reads.
	var skin := str(e.get("skin", ""))
	if skin != "":
		return skin in BOOST_SKINS
	return str(e.type) in ["rifleman", "paratrooper", "mg"]

static func _outline_ring(ci: CanvasItem, name: String, pos: Vector2, k: float, facing: float, col: Color, frac: float, radius: float) -> void:
	for i in 16:
		var off := Vector2.from_angle(TAU * float(i) / 16.0) * radius
		if frac < 1.0:
			draw_rising(ci, name, pos + off, k, facing, col, frac)
		else:
			draw(ci, name, pos + off, k, facing, col)

static func draw_sticker(ci: CanvasItem, name: String, pos: Vector2, k: float, facing: float, mod: Color, frac: float = 1.0, boost: bool = false) -> void:
	if boost and mod.a > 0.0:
		var a := mod.a
		_outline_ring(ci, name, pos, k, facing, Color(1.0, 1.0, 1.0, a), frac, OUTLINE_MIN_WHITE + OUTLINE_MIN_DARK)
		_outline_ring(ci, name, pos, k, facing, Color(0.07, 0.05, 0.04, a), frac, OUTLINE_MIN_DARK)
	if frac < 1.0:
		draw_rising(ci, name, pos, k, facing, mod, frac)
	else:
		draw(ci, name, pos, k, facing, mod)

## Splash ring at the waterline. `pos` is the water surface under the figure.
static func ripple(ci: CanvasItem, pos: Vector2, scale: float, alpha: float, t: float, id: int) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 4.2 + float(id))
	var rx := (42.0 + 10.0 * pulse) * scale
	var ry := (10.0 + 3.0 * pulse) * scale
	var col := Color(0.75, 0.92, 0.95, 0.55 * alpha)
	for i in 2:
		var k := 1.0 + float(i) * 0.28
		ci.draw_arc(pos, rx * k, 0.0, TAU, 28, Color(col, col.a * (1.0 - float(i) * 0.35)), 2.0 + (1.0 - float(i)))
	ci.draw_set_transform(pos, 0.0, Vector2(1.0, 0.28))
	ci.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 28, Color(0.55, 0.78, 0.85, 0.35 * alpha), 3.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Foam band drawn over the waist cut so a wader reads as standing in the
## water, not as a half figure floating on it (small far figures most of all).
static func waterline(ci: CanvasItem, pos: Vector2, scale: float, alpha: float, t: float, id: int) -> void:
	var rx := maxf(30.0 * scale, 9.0)
	var sway := sin(t * 3.1 + float(id)) * 0.08
	ci.draw_set_transform(pos, 0.0, Vector2(1.0 + sway, 0.2))
	ci.draw_circle(Vector2.ZERO, rx, Color(0.6, 0.8, 0.84, 0.6 * alpha))
	ci.draw_circle(Vector2.ZERO, rx * 0.72, Color(0.86, 0.95, 0.97, 0.55 * alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## True when this figure should be drawn waist-deep, clipped at the waterline.
static func is_wading(e: Dictionary) -> bool:
	return bool(e.get("wading", false)) and e.state != "dying"

static func flash_mod(e: Dictionary) -> Color:
	# Lift toward a warm highlight. A 1.6 multiplier (peak 2.6) clipped desert
	# camo — and even darker uniforms — to a flat white, which read as a bug.
	var f: float = clampf(float(e.flash), 0.0, 1.0)
	return Color(1.0 + 0.50 * f, 1.0 + 0.42 * f, 1.0 + 0.28 * f, float(e.alpha))

static func scale_for(e: Dictionary, ref: String, target: float) -> float:
	return float(e.scale) * target / fig_h(ref)

static func muzzle_fx(ci: CanvasItem, at: Vector2, k: float, facing: float, mg: bool, id: int, alpha: float) -> void:
	var name := ("fx_muzzle_mg_0%d" if mg else "fx_muzzle_rifle_0%d") % (1 + (id + Engine.get_process_frames() / 3) % 2)
	draw(ci, name, at, k, facing, Color(1.4, 1.3, 1.1, alpha))

static func shadow(ci: CanvasItem, pos: Vector2, w: float, alpha: float) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2(1.0, 0.16))
	ci.draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.28 * alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Pulsing red ring at the barrel while an enemy is about to fire.
static func warn_ring(ci: CanvasItem, at: Vector2, amount: float, t: float, s: float) -> void:
	if amount <= 0.0: return
	var pulse := 0.5 + 0.5 * sin(t * 30.0)
	var r := (46.0 + 8.0 * pulse) * clampf(s * 1.3, 0.45, 1.2)
	ci.draw_arc(at, r, 0, TAU, 32, Color(1, 0.15, 0.08, (0.45 + 0.5 * pulse) * amount), 5.0)
	ci.draw_circle(at, 6.0, Color(1, 0.95, 0.7, amount * pulse))

# ------------------------------------------------------------------ soldiers
## Mirror factor for a front pose so the barrel turns toward the player.
static func front_flip(e: Dictionary) -> float:
	return float(e.facing) * FRONT_NATIVE

## Mirror factor for a villager so the painted (left-facing) walk cycle
## travels in the same direction as e.vx / e.facing.
static func villager_flip(e: Dictionary) -> float:
	return float(e.facing) * villager_native(e)

static func _soldier_frame(e: Dictionary) -> String:
	var kneel: bool = e.get("pose", "") == "kneel"
	var name := "rifleman_front_aim"
	if e.state == "dying":
		# dune_rifleman_fall is the kneel pose, so standing deaths stay on the
		# hit / aim body and slump around the feet instead of popping to a kneel.
		name = "rifleman_kneel_front" if kneel else "rifleman_hit"
	elif kneel:
		name = "rifleman_kneel_front_flash" if e.muzzle > 0.0 else "rifleman_kneel_front"
	elif e.muzzle > 0.0:
		name = "rifleman_tq_fire" if int(e.variant) % 2 == 1 else "rifleman_front_fire"
	return _skinned(e, name)

static func _soldier_k(e: Dictionary, kneel: bool) -> float:
	var ref := _skinned(e, "rifleman_kneel_front" if kneel else "rifleman_front_aim")
	return scale_for(e, ref, TARGET_H.kneel if kneel else TARGET_H.rifleman)

## Public wrapper so tests and the death path share the living pose scale.
static func soldier_draw_k(e: Dictionary) -> float:
	return _soldier_k(e, str(e.get("pose", "")) == "kneel")

## Screen position of the barrel tip for any enemy (used for flashes, the
## warning ring and the start of the shot toward the player).
static func muzzle_point(e: Dictionary, pos: Vector2) -> Vector2:
	match e.type:
		"rifleman", "paratrooper":
			if e.type == "paratrooper" and (e.state == "descend"):
				var kp := float(e.scale) * PARA_TOTAL_H / fig_h("paratrooper_front")
				return pos + Vector2(MUZZLE.descend.x * kp * front_flip(e), MUZZLE.descend.y * kp)
			var kneel: bool = e.get("pose", "") == "kneel"
			var k := _soldier_k(e, kneel)
			var mz: Vector2 = MUZZLE.kneel if kneel else (MUZZLE.stand_tq if int(e.variant) % 2 == 1 else MUZZLE.stand)
			var feet := pos
			if is_wading(e):
				var frame := _soldier_frame(e)
				feet = pos + Vector2(0.0, float(e.get("submerge", 0.48)) * k * fig_h(frame))
			return feet + Vector2(mz.x * k * front_flip(e), mz.y * k)
		"mg":
			var km := scale_for(e, "mg_front", TARGET_H.mg)
			return pos + Vector2(MUZZLE.mg.x * km * front_flip(e), MUZZLE.mg.y * km)
		"sniper":
			var sref := sniper_frame(e)
			var ks: float = scale_for(e, sref, TARGET_H.sniper) if tex(sref) != null else float(e.scale)
			if sref != "dune_sniper":
				# Kneeling window sniper: the scope (master pixels from the feet).
				var sc: Vector2 = SNIPER_SCOPE.get(sref, Vector2(-50, -460))
				return pos + Vector2(sc.x * ks * front_flip(e), sc.y * ks)
			return pos + Vector2(8.0 * ks * front_flip(e), -170.0 * ks)
		"rpg":
			var kr2 := scale_for(e, "city_rpg_aim", TARGET_H.rpg) if tex("city_rpg_aim") != null else float(e.scale)
			return pos + Vector2(14.0 * kr2 * front_flip(e), -663.0 * kr2)
		"camel":
			return pos + Vector2(40.0 * e.scale * e.facing, -280.0 * e.scale)
		"technical", "convoy", "jeep":
			return pos + Vector2(-80.0 * e.scale * e.facing, -200.0 * e.scale)
		"speedboat":
			return pos + Vector2(70.0 * e.scale * e.facing, -110.0 * e.scale)
		"gunboat":
			return pos + Vector2(e.size.x * e.scale * 0.02 * e.facing, -e.size.y * e.scale * 0.66)
		"turret":
			var kt := scale_for(e, "dam_turret", TARGET_H.turret)
			return pos + Vector2(-250.0 * kt * front_flip(e), -380.0 * kt)
		"abseiler":
			var ka := scale_for(e, "dam_abseiler", TARGET_H.abseiler * 1.7)
			if e.state == "descend":
				return pos + Vector2(-60.0 * ka * front_flip(e), -330.0 * ka)
			return pos + Vector2(MUZZLE.stand.x * _soldier_k(e, false) * front_flip(e), MUZZLE.stand.y * _soldier_k(e, false))
		"skier":
			var kk := scale_for(e, "snow_skier", TARGET_H.skier)
			return pos + Vector2(120.0 * kk * e.facing, -470.0 * kk)
		"flamer":
			var kf := scale_for(e, "ash_flamer_walk", TARGET_H.flamer)
			return pos + Vector2(360.0 * kf * e.facing, -470.0 * kf)
		"drone":
			return pos + Vector2(0.0, 60.0 * e.scale)
		"tank", "snowcat", "gunship", "silo":
			return pos
		"pier_gunner":
			var kp: float = scale_for(e, "coast_pier_gunner", TARGET_H.pier_gunner) if tex("coast_pier_gunner") != null else float(e.scale)
			return pos + Vector2(40.0 * kp * front_flip(e), -150.0 * kp)
		"rusher":
			var kr: float = scale_for(e, "coast_rusher_charge", TARGET_H.rusher) if tex("coast_rusher_charge") != null else float(e.scale)
			return pos + Vector2(48.0 * kr * front_flip(e), -220.0 * kr)
		"grenadier":
			var kg: float = scale_for(e, "coast_grenadier_aim", TARGET_H.grenadier) if tex("coast_grenadier_aim") != null else float(e.scale)
			return pos + Vector2(36.0 * kg * front_flip(e), -160.0 * kg)
		"heli":
			var kh: float = e.scale
			return pos + Vector2(MUZZLE.heli.x * kh * e.facing, MUZZLE.heli.y * kh)
	return pos

## Star-shaped flash pointing out of the screen at the player.
static func front_flash(ci: CanvasItem, at: Vector2, size: float, alpha: float, id: int) -> void:
	var spin := float((id * 37 + Engine.get_process_frames()) % 12) * 0.26
	ci.draw_circle(at, size * 0.9, Color(1.0, 0.55, 0.15, 0.35 * alpha))
	for i in 6:
		var ang := spin + TAU * i / 6.0
		var len := size * (1.6 if i % 2 == 0 else 1.0)
		var d := Vector2.from_angle(ang)
		var n := d.orthogonal() * size * 0.22
		ci.draw_colored_polygon(PackedVector2Array([at + n, at + d * len, at - n]), Color(1.0, 0.85, 0.4, 0.85 * alpha))
	ci.draw_circle(at, size * 0.45, Color(1.0, 0.97, 0.8, alpha))

static func soldier(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var kneel: bool = e.get("pose", "") == "kneel"
	var frame := _soldier_frame(e)
	var mod := flash_mod(e)
	if e.state == "dying":
		# Keep the same on-screen height as the living pose and slump around
		# the feet. Sizing from the stage-1 side-view refs (rifleman_aim /
		# rifleman_kneel) blew the taller dune skins up 2-4x, so a mid
		# militiaman looked like a near one floating over the dunes.
		var kd := _soldier_k(e, kneel)
		var fade: float = clampf(e.timer / 0.5, 0.0, 1.0)
		var rot: float = float(e.get("fall_rot", 0.0)) * 1.1 * (1.0 if float(e.facing) >= 0.0 else -1.0)
		draw(ci, frame, pos, kd, e.facing, Color(mod.r, mod.g, mod.b, fade), rot)
		return
	var k := _soldier_k(e, kneel)
	var f := front_flip(e)
	var boost := outline_boost(e)
	if e.get("camo", false):
		# White camouflage reads faint in the blizzard until he fires.
		mod.a *= lerpf(0.42, 1.0, clampf(float(e.get("reveal", 0.0)), 0.0, 1.0))
	if is_wading(e):
		var wet: float = float(e.get("submerge", 0.48))
		ripple(ci, pos, k, e.alpha, t, int(e.get("id", 0)))
		draw_sticker(ci, frame, pos, k, f, mod, 1.0 - wet, boost)
		waterline(ci, pos, k, e.alpha, t, int(e.get("id", 0)))
	else:
		shadow(ci, pos, 60.0 * k, e.alpha * float(e.rise))
		if e.state in ["rise", "duck"] or e.rise < 1.0:
			draw_sticker(ci, frame, pos, k, f, mod, e.rise, boost)
		else:
			draw_sticker(ci, frame, pos, k, f, mod, 1.0, boost)
	var at := muzzle_point(e, pos)
	if e.muzzle > 0.0:
		front_flash(ci, at, 34.0 * float(e.scale) + 6.0, e.alpha, e.id)
	if e.state == "aim" and e.timer < 0.6:
		warn_ring(ci, at, clampf(1.0 - e.timer / 0.6, 0.0, 1.0), t, e.scale)

static func paratrooper(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	if e.state == "descend" or (e.state == "dying" and not e.get("landed", false)):
		if e.state == "dying":
			# Mid-air death: centre-anchored tumble, no extra rotation.
			var kd := float(e.scale) * 300.0 / 520.0
			draw(ci, "paratrooper_death", pos + Vector2(0, -175.0 * e.scale), kd, e.facing, Color(1, 1, 1, clampf(e.timer / 0.5, 0.0, 1.0)))
			return
		var pname := str(e.get("sprite", ""))
		if pname != "" and tex(pname) != null:
			# 0.7.0 desert paratrooper: one front frame, canopy included.
			var kq := float(e.scale) * PARA_TOTAL_H / fig_h(pname)
			var sw2: float = sin(t * 1.4 + e.id) * 0.04
			draw_sticker(ci, pname, pos, kq, front_flip(e), flash_mod(e), 1.0, outline_boost(e))
			var at2 := pos + Vector2(54.0 * kq * front_flip(e), -725.0 * kq)
			if e.muzzle > 0.0:
				front_flash(ci, at2, 30.0 * float(e.scale) + 6.0, e.alpha, e.id)
			if e.timer < 0.6:
				warn_ring(ci, at2, clampf(1.0 - e.timer / 0.6, 0.0, 1.0), t, e.scale)
			return
		var k := float(e.scale) * PARA_TOTAL_H / fig_h("paratrooper_front")
		var sway: float = sin(t * 1.4 + e.id) * 0.04
		draw(ci, "paratrooper_front_flash" if e.muzzle > 0.0 else "paratrooper_front", pos, k, front_flip(e), flash_mod(e), sway)
		var at := muzzle_point(e, pos)
		if e.muzzle > 0.0:
			front_flash(ci, at, 30.0 * float(e.scale) + 6.0, e.alpha, e.id)
		if e.timer < 0.6:
			warn_ring(ci, at, clampf(1.0 - e.timer / 0.6, 0.0, 1.0), t, e.scale)
		return
	# Landed: the collapsed canopy fades behind him, then he fights like a rifleman.
	var since: float = e.age - float(e.get("landed_at", e.age))
	var col := clampf(1.0 - since / 2.5, 0.0, 1.0)
	if col > 0.0:
		var kc := scale_for(e, "paratrooper_body", TARGET_H.paratrooper) * 0.55
		draw(ci, "parachute_collapsed", pos + Vector2(-150.0 * e.scale * e.facing, 0), kc, e.facing, Color(1, 1, 1, col * e.alpha))
	soldier(ci, e, pos, t)

static func mg_nest(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var k := scale_for(e, "mg_front", TARGET_H.mg)
	var mod := flash_mod(e)
	if e.state == "dying":
		var fade: float = clampf(e.timer / 0.6, 0.0, 1.0)
		mod = Color(0.45, 0.4, 0.38, fade)
	var firing: bool = e.state == "burst" and e.muzzle > 0.0
	draw_sticker(ci, "mg_front_flash" if firing else "mg_front", pos, k, front_flip(e), mod, 1.0, outline_boost(e))
	var at := muzzle_point(e, pos)
	if firing:
		front_flash(ci, at, 46.0 * float(e.scale) + 8.0, e.alpha, e.id)
	if e.state == "aim" and e.timer < 0.7:
		warn_ring(ci, at, clampf(1.0 - e.timer / 0.7, 0.0, 1.0), t, e.scale)

static func _villager_frame(kind: String, pose: String) -> String:
	if kind.begins_with("robe_"):
		return "dune_%s_%s" % [kind, pose]
	if kind.begins_with("town_") or kind in PLAIN_VILLAGER_KINDS:
		return "%s_%s" % [kind, pose]
	return "villager_%s_%s" % [kind, pose]

static func villager(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var kind: String = str(e.get("kind", "farmer"))
	if not (kind in ["farmer", "woman", "elder", "robe_man", "robe_woman", "town_man", "town_woman"] + PLAIN_VILLAGER_KINDS):
		kind = "farmer"
	var ref := _villager_frame(kind, "walk_01")
	if tex(ref) == null:
		ref = "villager_farmer_walk_01"
	var k := scale_for(e, ref, TARGET_H.villager)
	var frame := ref
	if e.state == "dying":
		frame = _villager_frame(kind, "hit")
		if tex(frame) == null:
			frame = "villager_farmer_hit"
		k = float(e.scale) * TARGET_H.villager * 0.95 / fig_h(frame)
	else:
		frame = _villager_frame(kind, "walk_0%d" % (1 + int(e.age * 6.0 + e.id) % 4))
		if tex(frame) == null:
			frame = ref
	if is_wading(e):
		var wet: float = float(e.get("submerge", 0.48))
		ripple(ci, pos, k, e.alpha, t, int(e.get("id", 0)))
		draw_rising(ci, frame, pos, k, villager_flip(e), flash_mod(e), 1.0 - wet)
		waterline(ci, pos, k, e.alpha, t, int(e.get("id", 0)))
	else:
		shadow(ci, pos, 50.0 * k, e.alpha)
		draw(ci, frame, pos, k, villager_flip(e), flash_mod(e))

static func pickup(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var is_food: bool = e.type == "food"
	var kind: String = str(e.kind)
	var item: String = PICKUP_ITEM.get(kind, "power_ammo")
	var m := meta(item)
	var used: float = maxf(float(m[6] - m[4]), float(m[7] - m[5])) if not m.is_empty() else 128.0
	var k := (104.0 if is_food else 118.0) / used
	var mod := flash_mod(e)
	if e.state == "fall":
		var sway := sin(t * 1.3 + e.id) * 0.06
		draw(ci, "food_parachute", pos + Vector2(0, -92), 0.62, 1.0, Color(1, 1, 1, e.alpha), sway)
	var glow := Color(0.4, 1.0, 0.45) if is_food else (Color(1.0, 0.35, 0.25) if kind == "airstrike" else Color(1.0, 0.82, 0.25))
	if kind.begins_with("cash"): glow = Color(0.5, 1.0, 0.4)
	var pulse := 0.5 + 0.5 * sin(t * 6.0 + e.id)
	ci.draw_arc(pos, 62 + pulse * 6, 0, TAU, 32, Color(glow, (0.35 + 0.4 * pulse) * e.alpha), 5.0)
	draw(ci, item, pos, k, 1.0, mod)
	if kind in ["rapid", "spread", "power", "airstrike"]:
		ci.draw_circle(pos + Vector2(34, -30), 15, Color(glow, e.alpha))
	var font := ThemeDB.fallback_font
	var txt: String = PICKUP_LABEL.get(kind, "")
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	ci.draw_string_outline(font, pos + Vector2(-w * 0.5, 82), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0, 0, 0, 0.85 * e.alpha))
	ci.draw_string(font, pos + Vector2(-w * 0.5, 82), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, e.alpha))

# ------------------------------------------------------------------ helicopter
static func heli(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var k: float = e.scale
	var f: float = e.facing
	if e.state == "crash":
		var rot: float = f * minf(0.9, float(e.crash_t) * 0.6)
		draw(ci, "heli_crash", pos, k * 1.25, f, Color(1, 1, 1), rot)
		return
	var firing: bool = e.gunner_alive and e.muzzle > 0.0
	var mod := flash_mod(e)
	if e.get("smoking", false):
		mod = Color(mod.r * 0.78, mod.g * 0.74, mod.b * 0.72, mod.a)
	var tilt := -0.05 * f if e.state in ["fly", "leave"] else 0.0
	draw(ci, "heli_gunner" if firing else "heli_idle", pos, k, f, mod, tilt)
	if not e.gunner_alive:
		# Empty doorway once the door gunner is down.
		ci.draw_set_transform(pos, tilt, Vector2(k * f, k))
		ci.draw_rect(Rect2(28, 2, 66, 90), Color(0.09, 0.08, 0.06, 0.92))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var at := muzzle_point(e, pos)
	if firing:
		muzzle_fx(ci, at, k * 0.5, f, true, e.id, 1.0)
		front_flash(ci, at, 22.0, 1.0, e.id)
	if e.gunner_alive and e.burst <= 0.0 and e.aim < 0.6:
		warn_ring(ci, at, clampf(1.0 - e.aim / 0.6, 0.0, 1.0), t, 0.8)

## Scope position of the 0.7.0 kneeling snipers, master pixels from the feet
## (both painted with the rifle turned to the viewer's left, like FRONT_NATIVE).
const SNIPER_SCOPE := {"city_sniper": Vector2(-51, -485), "dock_sniper": Vector2(-58, -441)}
## Sniper master for this entity (stage override, else the Dune Sea prone sniper).
static func sniper_frame(e: Dictionary) -> String:
	var n := str(e.get("sprite", ""))
	return n if n != "" and tex(n) != null else "dune_sniper"

static func sniper(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var sref := sniper_frame(e)
	if sref != "dune_sniper":
		# 0.7.0 window / rooftop / crane sniper: kneeling, white outline at
		# every depth, and a scope glint that brightens while he aims.
		var ks := scale_for(e, sref, TARGET_H.sniper)
		var mod := flash_mod(e)
		if e.state == "dying":
			mod.a = clampf(float(e.timer) / 0.5, 0.0, 1.0)
			draw(ci, sref, pos, ks, front_flip(e), mod, float(e.get("fall_rot", 0.0)))
			return
		draw_sticker(ci, sref, pos, ks, front_flip(e), mod, 1.0, true)
		var at := muzzle_point(e, pos)
		if e.state == "aim":
			var g := 0.55 + 0.45 * sin(t * 9.0 + float(e.id))
			var r := (10.0 + 6.0 * g) * clampf(float(e.scale) * 3.0, 0.6, 1.6)
			ci.draw_circle(at, r * 1.8, Color(1.0, 0.9, 0.6, 0.25 * g))
			ci.draw_line(at - Vector2(r * 2.4, 0), at + Vector2(r * 2.4, 0), Color(1.0, 0.95, 0.75, 0.8 * g), 2.0)
			ci.draw_line(at - Vector2(0, r * 1.6), at + Vector2(0, r * 1.6), Color(1.0, 0.95, 0.75, 0.6 * g), 2.0)
			ci.draw_circle(at, r * 0.45, Color(1.0, 1.0, 0.92, 0.95))
			if e.timer < 0.8:
				warn_ring(ci, at, clampf(1.0 - e.timer / 0.8, 0.0, 1.0), t, maxf(ks * 2.0, 0.5))
		if e.muzzle > 0.0:
			front_flash(ci, at, 30.0 * float(e.scale) + 8.0, e.alpha, e.id)
		return
	var frame := "dune_sniper_flash" if e.muzzle > 0.0 and tex("dune_sniper_flash") != null else "dune_sniper"
	if tex(frame) == null:
		mg_nest(ci, e, pos, t)
		return
	var k := scale_for(e, "dune_sniper", TARGET_H.sniper)
	shadow(ci, pos, 140.0 * k, 0.28 * e.alpha)
	draw(ci, frame, pos, k, front_flip(e), flash_mod(e))
	if e.state == "aim" and e.timer < 0.8:
		warn_ring(ci, pos + Vector2(0, -160.0 * k), clampf(1.0 - e.timer / 0.8, 0.0, 1.0), t, k)

static func camel(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var k: float = scale_for(e, "dune_camel", TARGET_H.camel) if tex("dune_camel") != null else float(e.scale)
	shadow(ci, pos, 200.0 * k, 0.3 * e.alpha)
	if tex("dune_camel") == null:
		return
	draw(ci, "dune_camel", pos, k, e.facing, flash_mod(e))
	if e.muzzle > 0.0:
		muzzle_fx(ci, muzzle_point(e, pos), k, e.facing, false, e.id, e.muzzle)

static func technical(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	_vehicle_sprite(ci, e, pos, t, "dune_technical")

static func convoy(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	_vehicle_sprite(ci, e, pos, t, "dune_convoy")

static func _vehicle_sprite(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float, name: String) -> void:
	if tex(name) == null:
		return
	var m := meta(name)
	var fig := float(m[7] - m[5]) if not m.is_empty() else 300.0
	var k: float = e.size.y * e.scale / maxf(1.0, fig)
	shadow(ci, pos, 280.0 * k, 0.32 * e.alpha)
	var bounce := sin(t * 14.0) * 2.0 if e.state == "drive" else 0.0
	draw(ci, name, pos + Vector2(0, bounce), k, e.facing, flash_mod(e))
	if e.muzzle > 0.0:
		muzzle_fx(ci, muzzle_point(e, pos), k, e.facing, true, e.id, e.muzzle)

static func jeep(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	_vehicle_sprite(ci, e, pos, t, jeep_frame(e))

## Jeep master: Canyon Airfield uses the armed buggy.
static func jeep_frame(e: Dictionary) -> String:
	var n := str(e.get("sprite", ""))
	return n if n != "" and tex(n) != null else "coast_jeep"

## 0.7.0 RPG trooper: rises from cover with the launcher on his shoulder.
static func rpg(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var frame := "city_rpg_aim"
	if tex(frame) == null:
		soldier(ci, e, pos, t)
		return
	var k := scale_for(e, frame, TARGET_H.rpg)
	var mod := flash_mod(e)
	if e.state == "dying":
		var hit := "city_rifleman_hit" if tex("city_rifleman_hit") != null else frame
		var kd := float(e.scale) * TARGET_H.rpg / fig_h(hit)
		mod.a = clampf(float(e.timer) / 0.5, 0.0, 1.0)
		draw(ci, hit, pos, kd, e.facing, mod, float(e.get("fall_rot", 0.0)))
		return
	shadow(ci, pos, 60.0 * k * 2.4, e.alpha * float(e.rise))
	draw_sticker(ci, frame, pos, k, front_flip(e), mod, float(e.rise), outline_boost(e))
	var at := muzzle_point(e, pos)
	if e.muzzle > 0.0:
		front_flash(ci, at, 46.0 * float(e.scale) + 10.0, e.alpha, e.id)
	if e.state == "aim":
		warn_ring(ci, at, clampf(1.0 - e.timer / 1.2, 0.25, 1.0), t, e.scale)

## 0.7.0 forklift rammer (painted facing right, flipped with its travel).
static func forklift(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var name := "dock_forklift"
	if tex(name) == null:
		return
	var m := meta(name)
	var fig := float(m[7] - m[5]) if not m.is_empty() else 300.0
	var k: float = e.size.y * e.scale / maxf(1.0, fig)
	var f := 1.0 if float(e.facing) >= 0.0 else -1.0
	var mod := flash_mod(e)
	if e.state == "dying":
		mod = Color(0.5, 0.44, 0.4, clampf(float(e.timer) / 0.6, 0.0, 1.0))
	shadow(ci, pos, e.size.x * e.scale * 0.5, 0.32 * e.alpha)
	var bounce := sin(t * 16.0 + float(e.id)) * 1.5 if e.state == "drive" else 0.0
	draw_sticker(ci, name, pos + Vector2(0, bounce), k, f, mod, 1.0, outline_boost(e))
	# Amber warning beacon on the cab roof flashes while it charges.
	if e.state == "drive" and int(t * 5.0 + e.id) % 2 == 0:
		var top := pos + Vector2(-f * e.size.x * e.scale * 0.2, -e.size.y * e.scale * 0.98)
		ci.draw_circle(top, 7.0 * float(e.scale) + 3.0, Color(1.0, 0.7, 0.15, 0.9 * e.alpha))

static func speedboat(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	_vehicle_sprite(ci, e, pos, t, "coast_speedboat")

## 0.6.0 cannon speedboat (the Coral Coast arena boss). The cannon gunner and
## the driver are painted on the boat; the view adds soot over a dead crewman.
static func gunboat(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float, dead_rects: Array = []) -> void:
	boss(ci, e, pos, t, dead_rects)
	if e.muzzle > 0.0 and e.get("gunner_alive", false) and e.state != "dying":
		front_flash(ci, muzzle_point(e, pos), 26.0 * float(e.scale) + 6.0, e.alpha, int(e.get("id", 0)) + 17)

static func pier_gunner(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var frame := "coast_pier_gunner"
	if tex(frame) == null:
		frame = "coral_rifleman_kneel_front"
	if tex(frame) == null:
		mg_nest(ci, e, pos, t)
		return
	var k := scale_for(e, frame, TARGET_H.pier_gunner)
	if e.muzzle > 0.0 and tex("coral_rifleman_kneel_front_flash") != null:
		frame = "coral_rifleman_kneel_front_flash"
	shadow(ci, pos, 120.0 * k, 0.28 * e.alpha)
	draw(ci, frame, pos, k, front_flip(e), flash_mod(e))
	if e.state == "aim" and e.timer < 0.8:
		warn_ring(ci, muzzle_point(e, pos), clampf(1.0 - e.timer / 0.8, 0.0, 1.0), t, k)

static func rusher(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var frame := "coast_rusher_charge"
	if e.state == "dying" and tex("coast_rusher_hit") != null:
		frame = "coast_rusher_hit"
	if tex(frame) == null:
		soldier(ci, e, pos, t)
		return
	var k := scale_for(e, frame, TARGET_H.rusher)
	var feet := pos
	var frac := 1.0
	if is_wading(e):
		frac = 1.0 - float(e.get("submerge", 0.48))
		ripple(ci, pos, k, e.alpha, t, int(e.get("id", 0)))
	else:
		shadow(ci, pos, 110.0 * k, 0.28 * e.alpha)
	if frac < 1.0:
		draw_rising(ci, frame, feet, k, front_flip(e), flash_mod(e), frac)
		waterline(ci, pos, k, e.alpha, t, int(e.get("id", 0)))
	else:
		draw(ci, frame, feet, k, front_flip(e), flash_mod(e))

static func grenadier(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var frame := "coast_grenadier_aim"
	if e.state == "recover" and e.muzzle > 0.0 and tex("coast_grenadier_throw") != null:
		frame = "coast_grenadier_throw"
	elif e.state == "recover" and tex("coast_grenadier_throw") != null and e.timer > 1.1:
		frame = "coast_grenadier_throw"
	if tex(frame) == null:
		pier_gunner(ci, e, pos, t)
		return
	var k := scale_for(e, frame, TARGET_H.grenadier)
	shadow(ci, pos, 120.0 * k, 0.28 * e.alpha)
	draw(ci, frame, pos, k, front_flip(e), flash_mod(e))
	if e.state == "aim" and e.timer < 0.8:
		warn_ring(ci, muzzle_point(e, pos), clampf(1.0 - e.timer / 0.8, 0.0, 1.0), t, k)

static func enemy_grenade(ci: CanvasItem, pos: Vector2, shadow_at: Vector2, u: float, alpha: float = 1.0) -> void:
	# Shadow marker at the landing point, sprite in the air.
	var pulse := 0.65 + 0.35 * sin(u * PI * 6.0)
	ci.draw_set_transform(shadow_at, 0.0, Vector2(1.0, 0.42))
	ci.draw_circle(Vector2.ZERO, 22.0 + 6.0 * pulse, Color(0.05, 0.04, 0.03, 0.5 * alpha * pulse))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ci.draw_arc(shadow_at, 18.0 + 8.0 * pulse, 0.0, TAU, 24, Color(1.0, 0.2, 0.1, 0.7 * alpha), 2.5)
	var g := tex("coast_grenade")
	if g != null:
		var k := 42.0 / maxf(1.0, fig_h("coast_grenade"))
		draw(ci, "coast_grenade", pos, k, 1.0, Color(1, 1, 1, alpha), u * 6.0)
	else:
		ci.draw_circle(pos, 10.0, Color(0.35, 0.42, 0.22, alpha))

# ------------------------------------------------------------------ 0.6.0
## Horizontal draw scale sign used for a moving figure (walkers, skiers,
## flamers, camels and path vehicles). Tests compare this against the
## direction each master is painted in, so nobody walks backwards.
static func draw_flip(e: Dictionary) -> float:
	match str(e.type):
		"villager":
			return villager_flip(e)
		"rusher":
			return front_flip(e)
		"rifleman", "paratrooper", "mg", "sniper", "pier_gunner", "grenadier", "turret", "abseiler", "rpg":
			return front_flip(e)
	return 1.0 if float(e.facing) >= 0.0 else -1.0

## Frame a moving figure is drawn with (for the facing tests).
static func walk_frame(e: Dictionary) -> String:
	match str(e.type):
		"villager":
			var kind := str(e.get("kind", "farmer"))
			return _villager_frame(kind, "walk_01")
		"rusher":
			return "coast_rusher_charge"
		"skier":
			return "snow_skier"
		"flamer":
			return "ash_flamer_walk"
		"camel":
			return "dune_camel"
		"technical":
			return "dune_technical"
		"convoy":
			return "dune_convoy"
		"jeep":
			return jeep_frame(e)
		"speedboat":
			return "coast_speedboat"
		"forklift":
			return "dock_forklift"
	return ""

static func skier(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var k := scale_for(e, "snow_skier", TARGET_H.skier)
	var f := 1.0 if float(e.facing) >= 0.0 else -1.0
	var mod := flash_mod(e)
	if e.state == "dying":
		mod.a = clampf(float(e.timer) / 0.5, 0.0, 1.0)
		draw(ci, "snow_skier", pos, k, f, mod, float(e.get("fall_rot", 0.0)) * f)
		return
	shadow(ci, pos, 150.0 * k, e.alpha)
	# Spray of snow behind the skis.
	for i in 4:
		var back := Vector2(-f * (60.0 + 34.0 * i) * k * 4.0, -6.0 - 8.0 * sin(t * 9.0 + i))
		ci.draw_circle(pos + back, (10.0 - i * 2.0) * k * 4.0, Color(0.95, 0.97, 1.0, 0.35 * e.alpha))
	draw_sticker(ci, "snow_skier", pos, k, f, mod, 1.0, outline_boost(e))
	if e.muzzle > 0.0:
		front_flash(ci, muzzle_point(e, pos), 30.0 * float(e.scale) + 6.0, e.alpha, e.id)

static func abseiler(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	if e.state == "descend" or (e.state == "dying" and not e.get("landed", false)):
		var k := scale_for(e, "dam_abseiler", TARGET_H.abseiler * 1.7)
		var top := Vector2(pos.x, float(e.get("rope_top", 250.0)))
		# Rope from the dam crest to his hands.
		var hand := pos + Vector2(0.0, -fig_h("dam_abseiler") * k)
		ci.draw_line(top, hand, Color(0.12, 0.1, 0.08, e.alpha), maxf(2.0, 5.0 * float(e.scale)))
		ci.draw_line(top, hand, Color(0.86, 0.78, 0.55, e.alpha), maxf(1.0, 2.5 * float(e.scale)))
		var mod := flash_mod(e)
		if e.state == "dying":
			mod.a = clampf(float(e.timer) / 0.5, 0.0, 1.0)
		draw_sticker(ci, "dam_abseiler", pos, k, front_flip(e), mod, 1.0, outline_boost(e))
		var at := muzzle_point(e, pos)
		if e.muzzle > 0.0:
			front_flash(ci, at, 28.0 * float(e.scale) + 6.0, e.alpha, e.id)
		if e.state == "descend" and float(e.timer) < 0.6:
			warn_ring(ci, at, clampf(1.0 - float(e.timer) / 0.6, 0.0, 1.0), t, e.scale)
		return
	soldier(ci, e, pos, t)

static func turret(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var k := scale_for(e, "dam_turret", TARGET_H.turret)
	var mod := flash_mod(e)
	if e.state == "dying":
		mod = Color(0.45, 0.4, 0.38, clampf(float(e.timer) / 0.6, 0.0, 1.0))
	draw_sticker(ci, "dam_turret", pos, k, front_flip(e), mod, 1.0, outline_boost(e))
	var at := muzzle_point(e, pos)
	if e.state == "burst" and e.muzzle > 0.0:
		front_flash(ci, at, 40.0 * float(e.scale) + 8.0, e.alpha, e.id)
	if e.state == "aim" and float(e.timer) < 0.7:
		warn_ring(ci, at, clampf(1.0 - float(e.timer) / 0.7, 0.0, 1.0), t, e.scale)

static func flamer(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var k := scale_for(e, "ash_flamer_walk", TARGET_H.flamer)
	var f := 1.0 if float(e.facing) >= 0.0 else -1.0
	var mod := flash_mod(e)
	if e.state == "dying":
		mod.a = clampf(float(e.timer) / 0.5, 0.0, 1.0)
		draw(ci, "ash_flamer_walk", pos, k, f, mod, float(e.get("fall_rot", 0.0)) * f)
		return
	shadow(ci, pos, 70.0 * k * 4.0, e.alpha)
	var frame := "ash_flamer_fire" if e.state == "flame" else "ash_flamer_walk"
	var bob := Vector2(0.0, -absf(sin(float(e.age) * 7.0)) * 6.0 * float(e.scale)) if e.state == "walk" else Vector2.ZERO
	draw_sticker(ci, frame, pos + bob, k, f, mod, 1.0, outline_boost(e) and frame != "ash_flamer_fire")
	var at := muzzle_point(e, pos)
	if e.state == "flare":
		# Telegraph: the pilot flame flares for 0.6 s before the burst.
		var a := 0.5 + 0.5 * sin(t * 40.0)
		ci.draw_circle(at, (18.0 + 10.0 * a) * float(e.scale) * 1.6, Color(1.0, 0.55, 0.12, 0.55 * e.alpha))
		ci.draw_circle(at, 9.0 * float(e.scale) * 1.6, Color(1.0, 0.95, 0.6, e.alpha))
		warn_ring(ci, at, 1.0, t, e.scale)

static func drone(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float) -> void:
	var m := meta("ash_drone")
	var used := float(m[6] - m[4]) if not m.is_empty() else 700.0
	var k: float = e.size.x * float(e.scale) / maxf(1.0, used)
	var mod := flash_mod(e)
	var rot := 0.0
	if e.state == "dying":
		mod.a = clampf(float(e.timer) / 0.5, 0.0, 1.0); rot = float(e.get("fall_rot", 0.0))
	else:
		rot = clampf(float(e.vx) / 1600.0, -0.25, 0.25)
	draw_sticker(ci, "ash_drone", pos, k, 1.0 if float(e.facing) >= 0.0 else -1.0, mod, 1.0, e.state != "dying")
	# Red eye blink.
	if e.state != "dying" and int(t * 4.0 + e.id) % 2 == 0:
		ci.draw_circle(pos + Vector2(0.0, 8.0 * float(e.scale)), 5.0 * float(e.scale) + 2.0, Color(1.0, 0.15, 0.1, 0.9 * e.alpha))

## Arena bosses: painted vehicle with scorch marks over dead parts, the silo
## grows out of its pad.
static func boss(ci: CanvasItem, e: Dictionary, pos: Vector2, t: float, part_rects: Array) -> void:
	var name: String = BOSS_SPRITE.get(str(e.type), "")
	if tex(name) == null:
		return
	var m := meta(name)
	var fig := float(m[7] - m[5]) if not m.is_empty() else 300.0
	var k: float = e.size.y * e.scale / maxf(1.0, fig)
	var f := 1.0 if float(e.facing) >= 0.0 else -1.0
	var mod := flash_mod(e)
	if e.state == "dying":
		mod = Color(0.5, 0.44, 0.4, clampf(float(e.timer) / 0.9, 0.0, 1.0))
	if e.type == "silo":
		draw_rising(ci, name, pos, k, f, mod, clampf(float(e.rise), 0.0, 1.0))
	else:
		if e.type in ["tank", "snowcat", "breach_tank", "cargo"]:
			shadow(ci, pos, e.size.x * e.scale * 0.55, 0.32 * e.alpha)
		var bounce := sin(t * 14.0) * 2.0 if e.state == "drive" else 0.0
		if e.type == "cutter":
			bounce = sin(t * 1.6 + float(e.id)) * 4.0 * float(e.scale)
		elif e.type == "cargo":
			bounce = sin(t * 9.0) * 1.0
		var rot := 0.0
		if e.type == "gunship":
			rot = (-0.06 * f if e.state == "fly" else 0.0) + (f * minf(0.9, float(e.get("crash_t", 0.0)) * 0.6) if e.state == "crash" else 0.0)
		draw(ci, name, pos + Vector2(0, bounce), k, f, mod, rot)
	# Dead gunners and pods: soot and a thin smoke curl over that spot.
	for r in part_rects:
		var rr: Rect2 = r
		var c := rr.get_center()
		ci.draw_circle(c, rr.size.length() * 0.32, Color(0.05, 0.04, 0.03, 0.78 * e.alpha))
		for i in 3:
			var up := Vector2(sin(t * 1.7 + i * 2.0) * 10.0, -fmod(t * 40.0 + i * 22.0, 70.0))
			ci.draw_circle(c + up, rr.size.length() * (0.16 + 0.05 * i), Color(0.2, 0.19, 0.18, 0.32 * e.alpha))

static func boss_part_glow(ci: CanvasItem, rect: Rect2, kind: String, t: float, alpha: float) -> void:
	if kind == "core":
		var p := 0.5 + 0.5 * sin(t * 5.0)
		ci.draw_arc(rect.get_center(), rect.size.length() * 0.42, 0.0, TAU, 28, Color(1.0, 0.45, 0.1, (0.35 + 0.4 * p) * alpha), 4.0)

static func projectile(ci: CanvasItem, kind: String, pos: Vector2, prev: Vector2, shadow_at: Vector2, u: float, alpha: float = 1.0) -> void:
	var pulse := 0.65 + 0.35 * sin(u * PI * 6.0)
	ci.draw_set_transform(shadow_at, 0.0, Vector2(1.0, 0.42))
	ci.draw_circle(Vector2.ZERO, 24.0 + 6.0 * pulse, Color(0.05, 0.04, 0.03, 0.45 * alpha * pulse))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ci.draw_arc(shadow_at, 20.0 + 8.0 * pulse, 0.0, TAU, 24, Color(1.0, 0.2, 0.1, 0.7 * alpha), 2.5)
	var dir := (pos - prev)
	var ang := dir.angle() if dir.length() > 0.01 else 0.0
	match kind:
		"shell":
			ci.draw_circle(pos, 15.0, Color(1.0, 1.0, 1.0, alpha))
			ci.draw_circle(pos, 12.0, Color(0.16, 0.14, 0.12, alpha))
			ci.draw_circle(pos, 6.0, Color(1.0, 0.6, 0.2, alpha * pulse))
		"rocket", "missile":
			var L := 46.0 if kind == "rocket" else 70.0
			var d := Vector2.from_angle(ang)
			var n := d.orthogonal()
			ci.draw_line(pos - d * L * 1.6, pos - d * L * 0.5, Color(0.8, 0.78, 0.74, 0.35 * alpha), 10.0)
			ci.draw_line(pos - d * L * 0.5, pos + d * L * 0.5, Color(1.0, 1.0, 1.0, alpha), 14.0)
			ci.draw_line(pos - d * L * 0.5, pos + d * L * 0.5, Color(0.32, 0.33, 0.3, alpha), 9.0)
			ci.draw_colored_polygon(PackedVector2Array([pos + d * L * 0.5 + n * 5.0, pos + d * L * 0.75, pos + d * L * 0.5 - n * 5.0]), Color(0.75, 0.2, 0.12, alpha))
			ci.draw_circle(pos - d * L * 0.55, 9.0 * pulse, Color(1.0, 0.7, 0.25, alpha))
		_:
			enemy_grenade(ci, pos, shadow_at, u, alpha)
