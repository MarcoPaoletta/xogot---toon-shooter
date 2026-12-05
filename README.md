# Container Yard

A third person, over the shoulder arena shooter built in **Xogot for Mac** (a native Godot 4.7 editor) by **Claude Opus 5.5**, driven from the Claude desktop app through Xogot's `xo` command line tool. You are the green soldier holding a 76 by 76 container yard against five waves of red bandits and gas tank throwing Hazmats: run between stacked shipping containers, junk piles, sandbag lines and wrecked cars, aim over your shoulder and fire. You start with a blaster, a pistol and a knife and find the other eleven weapons of the kit lying around the yard: revolvers, an SMG, shotguns, snipers, a grenade launcher, a rocket launcher, a second knife and a shovel. A weapon wheel held open with Tab shows all fourteen as their real 3D models, rotating. Bandits arrive on foot from the edges of the yard and shoot in bursts when they see you; a container or a sandbag wall between you and them blocks their shots, but not yours over the sandbags. Hazmats lob gas tanks that leave the ground burning for ten seconds, and anyone standing in the flames catches fire (Hazmats excepted). Watch your step: bear traps snap shut, landmines blow, and a gas can goes up in a cartoon explosion the moment a bullet touches it, which works on bandits too. Clear the five waves for the results screen and the score to beat, or get overrun and see which wave did it.

It starts from an empty project, one free asset pack, one concept image and one design document. Every scene in the game is created and edited inside the Xogot editor by the agent (scene, node, material, particle and UI commands through `xo`), not hand written as `.tscn` text.

Built for the next Letta Corporation video.

## Running it

1. Install [Xogot for Mac](https://xogot.com/mac) (free while it is in beta) or Godot 4.7.
2. Open `project.godot`.
3. Press play. The game opens on the title screen over the live yard; Play starts a run of five waves.

| Input | Action |
|---|---|
| W A S D or the arrow keys | move, relative to the camera |
| Mouse | aim (the camera sits over the right shoulder) |
| Left button | fire (hold for the automatic weapons, press for the others, swing for the melee ones) |
| Right button | aim down the sights: narrower view, tighter spread, a scope for the two snipers |
| Hold Tab, move the mouse, release | the weapon wheel: pick any unlocked weapon (time slows to a quarter while it is open) |
| Mouse wheel / Q | next or previous unlocked weapon / swap back to the last one |
| Escape | pause (resume, restart, menu, music and sound toggles) |
| F1 (development only) | hold to snap to the concept image's camera, with the concept's two bandits posed, for the side by side comparisons |

You start with the blaster, the pistol and the knife; the other eleven weapons are crates around the yard, the strongest ones far out. Walk into one to unlock it; it comes back 45 s later as an ammo refill. Knives and the shovel are held in the left hand, the one the swing uses. Sandbags and containers stop the bandits' shots; theirs come in bursts of three. Bear traps cost 20 health and hold you for a moment, landmines 30; fire burns 10 per second.

### Running the tests

`sh tools/run_tests.sh` with the project open in Xogot runs every suite: the structural ones in `tests/editor/` through `xo test run --root res://tests/editor`, the behaviour ones in `tests/game/` inside a fresh live arena through `xo game eval` (camera, facing, weapons, bandit bounds, cover, crates, wheel, scenes, hazards), and the menu check (`tools/check_menu.py`). `python3 tools/gen_audio.py --verify` checks the three audio rules.

### Error and crash reporting (Sentry)

The game reports to Sentry through the official [Sentry Godot addon](https://github.com/getsentry/sentry-godot) 2.5.1 in `addons/sentry/`, configured in `project.godot` under `[sentry]`: the DSN, the release `toon-shooter@{app_version}` (from `application/config/version`), the scene tree attached to every event, and traces sampled at 100% in debug builds and 10% in release exports (`traces_sample_rate.release`). It starts automatically before any scene loads and needs no code to capture GDScript runtime errors, `push_error()` and native crashes, each with its GDScript stack trace.

The addon is a native GDExtension, so it reports from Godot 4.7 on desktop and from exported builds, not from inside Xogot. That is why no game script names `SentrySDK`: everything goes through `scripts/telemetry.gd`, which does nothing when the SDK is not loaded, so the game runs the same in Xogot. On top of the automatic errors it sends one `scene.load` span per screen switch, and at the end of every run a `Run finished` log plus the `run_finished`, `run_score` and `run_wave_reached` metrics (won, wave, kills, score, time, weapons). The SDK's automatic frame, rendering and memory metrics are on. They sample one frame a second, so `main.gd` also reports every frame slower than 50 ms as `frame_hitch` / `frame_hitch_ms`, tagged with the screen and whether a switch was under way.

### No first-use stalls

Godot builds a material's shader and GPU pipeline the first time the material is used, on the main thread. Measured in the running game, the first kill used to freeze for 299 ms (the first tracer, muzzle flash and impact), the cartoon explosion for 128 ms and the gas tank fire for 37 ms, and every sound was read from disk on its first play (41 files, 396 ms in all). Each of these is free the second time. So the game pays them once, where nobody sees them:

- `scripts/fx/warm_up.gd` shows every effect, colour variant, enemy model and pickup once at boot, behind the black fader. The effects share their materials through static caches, so this covers the whole session.
- `Audio` starts a background load of every sound effect and music loop at boot, and keeps the music loaded.
- `main.gd` loads screens on a background thread during the fade and keeps them cached: back to the menu went from 1.9 to 3.5 s to one 80 ms frame behind black, into the arena from 1.3 s to under 0.3 s.
- The weapon wheel renders its models once when it is created, instead of on the first Tab.

When you add an effect, a material or a sound, add it to `warm_up.gd` (sounds are picked up on their own).

## The game design document

The full spec lives in [`docs/GDD.md`](docs/GDD.md) (also as [`docs/GDD.pdf`](docs/GDD.pdf)). It is written for an implementing agent, not for a human reader, and that changes what goes in it.

### How the GDD was created

1. **Start from what exists, not from a blank page.** The project began as an empty Xogot project plus the Quaternius pack already imported, and a concept image (`docs/concept/concept.png`). The GDD was written with **Claude Opus** in the Claude desktop app. Before writing, the model imported the pack, measured every model through `xo` (bounding boxes, animation clips, materials) and wrote [`docs/asset-inventory.md`](docs/asset-inventory.md), so that every 3D object named in the document is a real file with a known size. `Container_Long` in the GDD means `res://assets/Toon Shooter Game Kit - Dec 2022/Environment/glTF/Container_Long.gltf` in the project. An agent can build from that; it cannot build from "a container".

2. **Specify behaviour, never code.** The GDD says what happens, with numbers: the blaster fires 8 shots per second for 10 damage, a bandit walks at 4.0 units per second and holds at 9 units to fire a burst of 3, the camera sits 1.4 units over the right shoulder with a 50° field of view and no position smoothing. It contains no GDScript. The agent that builds has the whole project in front of it and writes better code than a spec can paste in.

3. **Every pillar and every non trivial mechanic carries an acceptance test.** The look is tested against the concept image with a side by side comparison after every visual milestone (`docs/evidence/`). The camera is tested by moving the player one unit and reading where the camera went the same frame. The enemies are tested by a differential test that fails a bandit which never moves. A test the agent can run is the difference between an agent that declares something finished and one that cannot.

4. **Scope is written down, including what is out.** Section 13 has an explicit cut list and a numbered build order where each step ends with a run in Xogot, a screenshot check and a commit. One thing is reserved on purpose for the live session that follows the build: one new enemy behaviour. Section 14 lists every asset the design needs that the pack does not contain, and what to do instead (audio synthesised by a script, effects and HUD drawn in code, container colours through material overrides).

5. **The document is versioned after each round of play, it is never rewritten.** The first build is one prompt: *create the game, follow @docs/GDD.md*. After playing that build, changes are written as a new section that supersedes the earlier ones, and the agent is pointed at the new section:
   - **1.0** the pre build specification (sections 0 to 15).
   - **1.1** the full arsenal: all fourteen weapons of the kit (section 16).
   - **1.2** three starting weapons, eleven unlocks placed around the yard, and the weapon wheel with rotating 3D models (section 17).
   - **1.3** implementation notes: where the shipped build deviated from 1.0 to 1.2 and why (section 18): the concept region placed again by back projection from the image, the camera at 3.0 / -8°, chain link fences that stop bodies but not bullets, flat colour ambient light, ballistic grenades, the bandits' elliptical spread, and how the tests run.
   - **2.0** after playing 1.3 (section 19): the yard grows to 76 by 76 with a hand placed outer ring, melee weapons move to the left hand, the Hazmat throws gas tanks that set the ground on fire, and bear traps, landmines and exploding gas cans join the yard, with a cartoon explosion. Wave 1 shows all of it within the first seconds.

6. **Iterate with screenshots, not descriptions.** The concept image is the acceptance test for the look, judged in a fixed check order (camera height and horizon, distance and FOV, subject position, silhouettes, props, sky, ground, sun, fog, glow, grade, UI), fixing only the first failing item each time. The agent takes its own screenshots and runs the game through `xo`, so it checks its own work before reporting back.

The commit history of this repo follows the build order in section 13.2 one step per commit, so `git log` reads as the build diary.

## Layout

| Path | What it is |
|---|---|
| `docs/GDD.md`, `docs/GDD.pdf` | the game design document, all versions in one file |
| `docs/asset-inventory.md` | every model in the pack with its `res://` path and measured size |
| `docs/concept/concept.png` | the approved concept image, the acceptance test for the look |
| `docs/evidence/` | the concept comparisons (`comparison-01` to `05`, `comparison-final`), one screenshot per wave of a full run, the results and overrun screens, every weapon firing, the weapon wheel, the yard from above (`yard-top`, `yard-top-v2`), and the 2.0 features (`v2-*`: the first frame of play with a trap, a mine and a gas can in view, the Hazmat's throw, fire on the ground and on characters, the bear trap, the landmine, a gas can going up, the knife in the left hand) |
| `scenes/` | every scene, created in the Xogot editor: `arena.tscn`, `main.tscn`, `audio.tscn`, and `props/` (34 prop prefabs with collision, plus the gas can, bear trap and landmine), `actors/` (player, bandit, Hazmat, pickups), `weapons/` (14 weapons, grenade, rocket, the thrown gas tank), `fx/` (tracer, flash, impact, cartoon explosion, fire patch, burning), `ui/` |
| `scripts/` | GDScript: one script per scene, the shared `weapons/weapon.gd`, the `autoload/` singletons (`Game`, `Audio`), and `telemetry.gd`, the optional bridge to Sentry |
| `addons/sentry/` | the Sentry Godot addon 2.5.1, untouched (native libraries for every platform) |
| `materials/`, `env/`, `fx/`, `shaders/`, `ui/` | container colours and effect materials, the yard environment, particle materials and meshes, the shaders (damage vignette, cartoon flame, scorched ground, toon explosion balls), the UI theme |
| `tests/editor/`, `tests/game/` | the structural suites (`xo test run`) and the behaviour suites run inside the live game (`xo game eval`) |
| `tools/` | `gen_audio.py` (audio synthesiser and `--verify`), `compare.py` (concept comparisons and the value table), `check_menu.py`, `run_tests.sh` |
| `assets/Toon Shooter Game Kit - Dec 2022/` | Quaternius pack, untouched |
| `assets/audio/` | the SFX and music loops synthesised by `tools/gen_audio.py` |
| `.claude/skills/xogot/` | the `xo` skill Xogot installs for external agents |

At the `project-setup` tag only `docs/`, `assets/Toon Shooter Game Kit - Dec 2022/` and `.claude/` exist: the project holds the pack, the design document and nothing else, zero scenes, zero scripts. Everything else is the build.

## License

The project is released under the **MIT License** (see [`LICENSE`](LICENSE)). The `assets/` folder includes third party content that ships under its own license: the Quaternius Toon Shooter Game Kit is **CC0 1.0**. It keeps its license file inside its folder, and [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) lists it.

## Credits

- 3D art: [Toon Shooter Game Kit](https://quaternius.com/packs/toonshootergamekit.html) by Quaternius (CC0).
- Editor: [Xogot for Mac](https://xogot.com/mac).
- Build: Claude Opus 5.5 through the Claude desktop app; design document with Claude Opus.
- Produced by [Letta Corporation](https://lettacorporation.com).
