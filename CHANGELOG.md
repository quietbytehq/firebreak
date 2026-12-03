# Changelog

All notable changes to Firebreak are listed here. Version numbers follow the
game's public releases.

## 0.7.0 — 3 December 2026

- Three new stages: 7 Night City Ruins (quota 185), 8 Canyon Airfield (200)
  and 9 Iron Harbour (215), each harder than Volcanic Island Base (more fire,
  more density). New art made with Grok Imagine; new music, ambience and
  effects made with ElevenLabs.
- Night City Ruins: riot-gear riflemen, window and rooftop snipers with a
  scope glint, RPG teams whose rockets can be shot down, civilians fleeing
  along the street, and a breach tank that smashes out through a wall and
  stops the scroll.
- Canyon Airfield: desert paratroopers, armed airfield buggies, ground crew
  civilians, and a cargo plane boss with four shootable engines; the hull
  ignores hits until every engine is out, and the wing rockets come faster as
  engines die.
- Iron Harbour: dock riflemen, crane and container snipers, forklift rammers
  that hit hard if they reach the line, dock-worker civilians, and a patrol
  cutter on the water with a roof gun and a searchlight. Nobody wades in Iron
  Harbour.
- Rayan and Command radio, story beats and boss lines for all three stages.
- Update notifier: on startup the game asks GitHub, in the background, for the
  newest Firebreak release (pre-releases included). If a newer vX.Y.Z exists,
  the title screen shows "Update available: vX.Y.Z". Snap installs are told to
  run `sudo snap refresh firebreak-game` (snaps also update on their own);
  other installs get a button that opens the release page. 5 s timeout, at
  most one check per launch, silent if offline, and an "Update check" toggle
  in the title menu. It never blocks or delays the game.
- The facing and placement test suite now covers all nine stages (walkers face
  their travel, nobody on water or lava, civilians on land only, waders only
  where designed).
- Fixes: a Dune Sea machine-gun nest stood on the oasis water (moved onto the
  sand); radio text shrinks to fit the dialogue plate instead of running off
  its edge; the title-screen score tabs show stage numbers plus the stage name
  so nine stages fit.
- Campaign route: Honour Gate, Storm Jetty and Ember Yard follow (stages
  10–12, not yet playable).

## 0.6.0 — 29 November 2026

- Three new stages: 4 Snowbound Pass (quota 140), 5 Mountain Dam (155) and
  6 Volcanic Island Base (170), each harder than the one before. New art made
  with Grok Imagine; new music, ambience and effects made with ElevenLabs.
- Snowbound Pass: ski troopers who cross the screen and fire once, white-camo
  riflemen who read faint in the blizzard until they fire, riflemen on the
  frozen lake who sink waist-deep when the ice cracks, woodcutter civilians,
  and an armoured snowcat boss with two gunners.
- Mountain Dam: abseilers on ropes, shielded catwalk turrets at three heights,
  engineer civilians, and a gunship boss whose rocket pods can be shot off and
  whose rockets can be shot down.
- Volcanic Island Base: flamethrower troops who flare for 0.6 s before a
  burst, drone swarms of three, captured-worker civilians, and a missile
  launcher that rises from its silo; its three glowing cores must all go
  before it does. Missiles can be shot down. Nobody ever stands on the lava.
- Stage 2 now ends with a desert tank on the track (the scroll stops until it
  is destroyed); the convoy is a mid-stage fight. Stage 3's gunboat is
  replaced by an armed cannon speedboat with a wider surge.
- Bosses have shootable gunners, pods or cores, a weak hatch, scorch and smoke
  over destroyed parts, and an air strike only dents them (35% of the hull).
- Everyone who walks, runs or skis faces the way they move; rushers face their
  run and only turn to the player once they stop. Per-stage ground maps keep
  everyone off lava, civilians on land only, wading only in water, and the
  lake ice only for the cracking-ice event. A new test suite checks facing and
  placement across all six stages.
- Coral Coast radio, callouts and the kill banner now name the cannon speedboat
  ("SPEEDBOAT SUNK!"). Waders get a foam band at the waterline so small far
  figures read as standing in the sea, not floating on it.
- White sticker outlines at every depth on the new figures. Campaign route
  reordered: Iron Harbour, Night Market, Blackout City, Honour Gate, Storm
  Jetty and Ember Yard follow.

## 0.5.1 — 25 November 2026

- The GLOBAL SCORES link on the title screen opens the public board
  (https://firebreak.quietbytehq.uk) in the default browser, using
  `OS.shell_open` on the host and `xdg-open` from PATH inside the snap so the
  desktop portal can open it. The snap lists the `desktop` and `desktop-legacy`
  plugs as well as the gnome extension's auto-connected ones.
- Air strike is fixed. Pressing E or middle-click had no effect when leftover
  GUI focus (the name-entry LineEdit after Start) swallowed the key, because
  the action was only handled in `_unhandled_input`. The action is now also
  polled in `_process`, focus is released when a stage starts, and the AIR
  STRIKE HUD panel is clickable. A short on-screen hint appears the first time
  a strike is ready; the radio says so if none are left. `tools/README-player.md`
  has a short how-to. One charge is still issued each stage; bindings were
  already correct.
- More on-screen dialogue on all stages, text only (no new voice, no ElevenLabs):
  radio chatter, Rayan lines on stage start, low health, a civilian hit, the
  gunboat appearing and going down, and low ammo, plus a few short story beats.
  One line at a time, on a radio plate under the top HUD (y=118), never on the
  y=280 banners, never blocking play.
- Coral Coast has two new enemy types, with sticker-outlined art in the same
  lineup style: a machete rusher who wades out of the shallows and charges,
  dealing melee damage if not shot; and a pier grenadier who lobs grenades with
  a shadow marker. The player can shoot those grenades in the air. A landed
  grenade hurts only the player, never civilians. Both follow the water and
  land rules and face the player.
- Stage 1 (River Village) mid and far riflemen, and the MG nest, now keep a
  visible ~2px white sticker outline at every depth band. The baked edge was
  sized for the near band, so it shrank below a pixel farther out. Mid and far
  River Village figures get a screen-space ring to match the on-screen width
  already seen on Dune Sea and Coral Coast. Near figures stay baked-only.
- The radio plate no longer covers the stage title. The opening line waits
  until the title card has faded, and the plate is narrower so it stays left
  of the longest name ("River Village"). A test asserts the two rects do not
  overlap, and callouts are pushed off the plate.
- Far Coral Coast riflemen on the opening bay now wade waist-deep. The left
  far "land" span had run out over open water, so figures near the horizon
  stood on the sea. That span is gone; only the harbour far shore stays dry.

## 0.5.0 — 24 November 2026

- Stage 3, Coral Coast, is playable. A Caribbean bay at golden hour: an open
  beach, a pastel town with a long wooden pier, and a harbour. After Dune Sea
  the travel map offers Coral Coast next; clearing it previews Iron Harbour as
  coming soon.
- New enemies: gang riflemen, pier gunners, weaving speedboats and a beach jeep
  with a bed gunner. Townspeople walk the sand and must not be shot.
- The gunboat is a stop-the-scroll arena boss. The camera holds on the harbour
  from 2:20, and the stage ends only when the gunboat is destroyed (or you fall).
  Meeting the kill quota or running past three minutes does not clear the stage
  while the gunboat is still afloat. The gunboat is larger and closer, out in
  the deep harbour basin, with more health and a second deck gunner.
- Stage 3 is harder than Dune Sea: quota 128, and fire rate and spawn density
  are raised a further 15% on top of the campaign curve. Ammo drops stay rare,
  and there are more civilians in the crossfire.
- Anyone standing in the water is waist-deep: the sprite is clipped at the
  waterline with a ripple, and they shoot from there. Boat crews stay in their
  boats. River Village and Dune Sea are audited the same way. On Coral Coast,
  near figures may only stand on the parapet where sand is directly behind
  them; over the harbour they wade at the shore waterline instead of standing
  on the sandbag lip with open sea behind their feet.
- Civilians walk only on land, always facing the way they are going. Killing
  3 civilians fails the stage on every map, with an on-screen "CIVILIAN DOWN"
  warning after the first and second. The result screen names the reason.
- Each run has 3 continue diamonds on the HUD. Failing a stage (by dying or by
  the civilian rule) offers Continue, which spends one diamond and restarts
  that stage. With none left it is game over, and the run high score is saved
  as it stands. There is no store or real-money tie-in. The result screen
  clears the stage title and "TOO MANY CIVILIANS" banners so they cannot
  overlap the result title.
- Stage music is "Caribbean Steel Drums 2" by Tozan (CC0). Bay ambience and
  vehicle loops are also CC0; credits are in NOTICE. No ElevenLabs audio.
- The 0.4.1 name-at-start and automatic high-score save still apply, including a
  per-stage tab for Coral Coast.

## 0.4.1 — 24 November 2026

- After you press Start, the game asks for your name once, before the mission.
  The box is filled with the last name you used, so you can usually just press
  Enter. A Change name option on the title menu lets you edit it later.
- The result screen no longer asks for a name. Qualifying stage scores are saved
  automatically under the name you chose. The overall run table is written only
  when a run ends (you fail, finish the last stage, or leave for the title).
  The optional global top 100 uses the same name and still never blocks.
- The title screen shows a tabbed local board (the run top ten, plus a top ten
  for each playable stage) and a Change name control above it.

## 0.4.0 — 22 November 2026

- Stage 2, Dune Sea, is playable. High noon over dunes, an oasis and a mud-brick
  village. After River Village, the travel map offers Dune Sea next; clearing
  Dune Sea previews Coral Coast as coming soon.
- New enemies: militia in shemaghs, rooftop snipers, camel scouts (at most two
  at once) and a pickup technical with a bed gunner. A convoy truck is the
  mid-boss. There is no helicopter on this stage.
- Robed adult civilians still cost a health and score penalty. Dates, bread and
  a waterskin drop as health pickups, alongside ammo.
- A cheap heat-shimmer on the panorama, and a short dust-storm beat near the
  village. Near, mid and far bands, sticker outlines, head shots and catchphrases
  work as they did on stage 1. Near enemies still stand above the bottom HUD.
- Campaign scoring is unchanged: totals add across a run, and the optional
  global board still ranks one campaign score with a 40,000-point cap per stage.
- Stage 2 music and desert effects are third-party CC0 recordings (see NOTICE):
  Darbuka Delight by Adiutorium, with Desert Loop by iamoneabe as a backup, plus
  truck, wind, gust, camel and falling-brick sounds. No new ElevenLabs audio.
- The Godot app icon (`assets/ui/icon.png`) now uses the same palette-quantised
  512 px artwork as the store icon, so it stays under the Snap Store's 256 kB
  listing limit.

## 0.3.7 — 22 November 2026

- One START button. The skippable Ember Ring briefing plays the first time you
  start; rewatch it with F1 on the title or from the pause menu.
- Near enemies stand above the health and weapon bars and draw in front of the
  first-person gun, so they stay fully visible.
- A spoken announcer call, "FIREBREAK! Cut the Ember Ring.", plays once per
  launch over the title music.
- The title shows this computer's local high scores and a GLOBAL SCORES control
  that opens the public board in the system browser.
- The briefing's dark text panel fades into the map.
- App icon: a flaming F in the title's action-comic style, shipped as 512×512 and
  256×256 PNG plus an SVG, and used as the window, desktop, snap and listing icon.
- Linux packaging: tar.gz, `.deb` and (in CI) an AppImage, plus a Snap Store
  package named `firebreak-game` (network plug for the scoreboard). A tag push
  builds the packages, attaches them to a GitHub pre-release, and uploads the
  snap to the `edge` channel. A Windows zip is also produced; it is untested
  and not supported.

## 0.3.6 — 22 November 2026

- Cinematic title theme (intro plus loop).
- Opening briefing and a 12-stage travel map for the Ember Ring campaign.
- Compact military HUD plates, icons and the Barlow Condensed typeface.
- Title subtitle: "CUT THE EMBER RING".

## 0.3.5 — 22 November 2026

- Rayan is blended into the mission-failed and stage-clear screens.
- Bullet tracers removed; larger muzzle flash, sparks and barrel smoke.

## 0.3.4 — 22 November 2026

- Civilians face the way they walk; white sticker outlines on characters.
- First-person rear firing views, with a side reload pose on magazine guns.
- Head shots with a CLEAN SHOT bonus; popping score and streak callouts.
- Pricier guns never hit softer than cheaper ones of the same type.
- Eleven Rayan catchphrases that unlock as stages are cleared.

## 0.3.3 — 22 November 2026

- Optional global top 100 for campaign scores (minimum 2,000), with a
  Cloudflare Worker and a name-entry opt-out.

## 0.3.1 — 16 November 2026

- First-person view of the selected weapon in Rayan's arms.
- Pausing freezes game audio and plays a pause-menu track.

## 0.3.0 — 16 November 2026

- 19 original weapons in a 3-slot loadout, cash economy and Store.
- Ink outlines on characters, the helicopter and pickups.
