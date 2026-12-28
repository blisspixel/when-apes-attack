# When Apes Attack | Roadmap

**Play the July 2000 game for as long as you can survive. Play the modern game to get off the planet.** Give each its own rules, score and reason to come back. The original crew's credits belong on the title screen and in the game.

Version **0.19.0** builds on [v0.18.0](https://github.com/blisspixel/when-apes-attack/releases/tag/v0.18.0) with a deep security & file-integrity audit (symlink-safe save reads and atomic `.tmp` cleanup across saves, Lookout export, and Trial ghosts), zero-vector knockback/aim & HUD tween-cleanup bug fixes, repository hygiene (1 clean `main` branch, 0 open PRs), and regression coverage across `verify_combat.gd`, `verify_menu.gd`, `verify_tools.gd`, and `test_invariants.py`.

[10x Design vision](TEN_X_VISION.md) · [Studio review, new gear and encounter sketches](STUDIO_REVIEW.md) · [Automated playthroughs](PLAYTESTING.md) · [The bench at the end of the universe](LORE_AND_WORLD.md)

[Game direction](GAME_DESIGN_2026.md) · [Alternate pitches and research](DESIGN_RESEARCH.md) · [Archive and fidelity](ARCHIVE_2000_ANALYSIS.md) · [Desktop verification](RELEASE_REHEARSAL.md)

## On main after 0.19.0

[Playtest notes](MODES_AND_CONTROLS.md#playtest-notes) now start with a local preview. Copy and Save use the reviewed snapshot. The GitHub link opens only the blank form, keeping sessions out of browser URLs. [Automated checks](PLAYTESTING.md#offline-feedback-replay) cover the menu and file handling. [#22](https://github.com/blisspixel/when-apes-attack/issues/22) and [#29](https://github.com/blisspixel/when-apes-attack/issues/29) still need a consenting tester to try the handoff and a hand count of actual responses.

The [controller tester](MODES_AND_CONTROLS.md#controller-and-deadzone-tester) compares raw movement and aim with gameplay, shows peak travel and lets both riders try settings before saving. The [synthetic replay](PLAYTESTING.md#controller-replay) exercises menu isolation and disconnects. Keep [#23](https://github.com/blisspixel/when-apes-attack/issues/23) open for a physical two-controller pass recorded in [#11](https://github.com/blisspixel/when-apes-attack/issues/11).

[Wheelie Parry in Stage Practice](MODES_AND_CONTROLS.md#wheelie-parry-drill) gives one rider a repeatable Jungle throw. Contact and the dash check now agree on a single parry. Leaving practice restores the previous act timer, counters and Horde wave totals.

The [timing comparison](PLAYTESTING.md#wheelie-parry-comparison) found a four-tick advantage for Retry over reopening the drill. Both use the same setup. The ordinary Act 1 route took about 2.5 times as long. That falls short of the proposed tenfold improvement. Keep [#36](https://github.com/blisspixel/when-apes-attack/issues/36) open until players try a different throw in the ordinary stage and choose whether to keep practising.

## Changes in 0.19.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1–3 | **Security, File Integrity, Bug Fixes & Repo Hygiene**: Enforced `Guard.direct_path(path)` in `GameData.parse_save_from_path()` (blocking symlinked save reads) and removed staging `.tmp` files on every failure path in `GameData._replace_save()`, `FieldTests.local_page()` (with `get_error()`/`flush()`), and `TrialGhost.promote()` (with `get_error()`/`flush()`); guarded zero-length knockback/aim vectors in `enemy_monkey.gd` (`explosive_brains` + `is_instance_valid` refuel), `boss_bananalator.gd` (`_fire_banana_fan`), `mini_boss.gd` (`_find_nearest_player` + `_fire_salvo`), `banana_projectile.gd` (`deflect_with_reward` + `_on_body_entered`), and `player.gd` (`_on_landed` `is_instance_valid`); killed `_intro_tween`/`_lore_tween` in `hud.gd` `_exit_tree()`; closed superseded PR `#34` and removed `origin/release/v0.16.1`. | Human playtests on physical controllers and real browsers (`real_controller`, `real_browser_audio_fps`, `human_fun_verdict` remain `not_run`). |

## Changes in 0.18.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 | **Gameplay & Preservation Bug Fixes**: Included `"power_sockets"` in `player.gd` `_fire_laser_beam()` so firing the `999-Volt Rail` powers overhead Crown Power Sockets live; added `set_last_attacker(player_id)` on Rail-parried bananas; guarded Orbital Wheel-Slam and barrel explosion zero-length knockback vectors; guarded downed revive & Extra Life respawn validity and cleared stale velocity/buffers; restored Act 4 Bananalator conveyor direction (`1.0`) when the mid-boss falls; returned immediately on Original Mode's `_lives <= 0` death tick matching `collision.cpp:124-131` ([#9](https://github.com/blisspixel/when-apes-attack/issues/9)). | Human desktop playtest confirming live Rail socket feel and Original Mode death-tick fidelity ([#9](https://github.com/blisspixel/when-apes-attack/issues/9), [#13](https://github.com/blisspixel/when-apes-attack/issues/13)). |
| 2 | **Diagnostics, Benchmark Telemetry & Compact Audits**: Added live per-seat **Hover Mode (`HOLD` / `TAP`)** preview pill and `PadDiagHoverBtn` cycling inside **Pad Diagnostics** ([#23](https://github.com/blisspixel/when-apes-attack/issues/23)); added in-memory-only `GameData.last_benchmark` + `Benchmark.classify_60hz()` verdict (`60 Hz TARGET MET` / `BEST ON DESKTOP` / `FRAME DROPS DETECTED`) flowing into `PlaytestNote` ([#22](https://github.com/blisspixel/when-apes-attack/issues/22), [#29](https://github.com/blisspixel/when-apes-attack/issues/29), [#30](https://github.com/blisspixel/when-apes-attack/issues/30)); expanded `HudLayoutAudit` with compact `640×360` readability checks across all 8 menu screens plus PNG gallery integrity tests in `test_docs.py` ([#24](https://github.com/blisspixel/when-apes-attack/issues/24)). | Hardware controller Hold/Tap hover confirmation and slow-laptop Benchmark reports via `playtest.yml` ([#23](https://github.com/blisspixel/when-apes-attack/issues/23), [#22](https://github.com/blisspixel/when-apes-attack/issues/22), [#30](https://github.com/blisspixel/when-apes-attack/issues/30)). |
| 3 | **Web Deep-Link Proof & Security/Archive Lockdown**: Bumped `rehearse_web.py` Chromium DevTools readiness deadline to `45 s` with stderr tail capture and one launch retry, and added a second Chromium smoke check proving `?trial=open_belt` boots cleanly with zero errors ([#30](https://github.com/blisspixel/when-apes-attack/issues/30)); locked `archive-2000/` Git tree + `Frodo.exe` SHA-256 + 4 WAV byte-matches, CI `contents: read` / `persist-credentials: false`, pinned `WEB_TEMPLATE_SHA512`, and Wave 1 regression guards in `test_invariants.py`. | Collect real browser FPS/audio verdicts and decide separately whether to enable Pages deploy ([#30](https://github.com/blisspixel/when-apes-attack/issues/30)). |

## Changes in 0.17.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 & 2 | **Reproducible Releases, Attestations & Maintenance**: Fixed `main.tscn` random exported `node_ids` (`unique_id=1`, [#31](https://github.com/blisspixel/when-apes-attack/issues/31)), double-export PCK determinism gate in `rehearse_packaged_linux.sh`, deterministic `SOURCE_DATE_EPOCH` tar/zip packaging across Linux, Windows, macOS, and Web, `actions/attest@v4` provenance on `desktop-candidates` ([#28](https://github.com/blisspixel/when-apes-attack/issues/28)), Python 3.15 + daily Dependabot ([#25](https://github.com/blisspixel/when-apes-attack/issues/25)), ElevenLabs `eleven_text_to_sound_v3` helper update ([#26](https://github.com/blisspixel/when-apes-attack/issues/26)), `AudioServer.PLAYBACK_TYPE_STREAM` on the procedural music player, single-source `SeatInput.MOVE_ZONES`/`AIM_ZONES` in `PlaytestNote`, atomic note writes, zero-knockback guard in `banana_projectile.gd`, and `_andrew_tween` lifecycle safety. | Independently verify `gh attestation verify` and `gh release verify-asset` on `v0.17.0` downloads; decide separately whether to enable Pages deploy or draft-release CI writes. |
| 3 & 4 | **One-Click Feedback Flow & Single-Threaded Web Build**: Added **Controls / Playtest note & feedback** sub-panel (offline `.md` save, clipboard copy, open folder, and prefilled `playtest.yml` GitHub Issue Form URL without `labels=` or home-path leaks, [#29](https://github.com/blisspixel/when-apes-attack/issues/29)), `scripts/tally_playtests.py` Wave 1 rule counter, **Special Delivery** empty-profile and byte-identical save isolation check ([#10](https://github.com/blisspixel/when-apes-attack/issues/10)), expanded `HudLayoutAudit` coverage across Note/Arcade/Trials ([#24](https://github.com/blisspixel/when-apes-attack/issues/24)), **Linux ARM64** desktop build, and **single-threaded Web export** (`when-apes-attack-web.zip`) with allowlisted `?trial=<slug>` deep-links and headless Chromium CDP smoke check ([#30](https://github.com/blisspixel/when-apes-attack/issues/30)). | Run uncoached desktop & browser playtests on the slowest laptop available (checking audible Stream music & frame rate) and record the first human verdicts via `playtest.yml` ([#10](https://github.com/blisspixel/when-apes-attack/issues/10), [#11](https://github.com/blisspixel/when-apes-attack/issues/11), [#13](https://github.com/blisspixel/when-apes-attack/issues/13), [#14](https://github.com/blisspixel/when-apes-attack/issues/14)). |

## Changes in 0.16.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 & 2 | **Endless Horde Overclock Waves**: Clearing each Horde wave opens a 6 s breather that drops health/ammo supplies and resets the overhead Crown Socket; banking a parry or `999-Volt Rail` into the socket arms a **2× Overclock** next wave (`+100` bonus per kill, conveyor surge, extra banana drops, higher enemy cap/pace) without altering campaign saves (`verify_horde.gd`, `hud.gd`, `playtest_note.gd`). | Playtest whether players voluntarily pull Overclock switches between Horde waves to push high scores ([#14](https://github.com/blisspixel/when-apes-attack/issues/14), [#10](https://github.com/blisspixel/when-apes-attack/issues/10)). |
| 3 & 4 | **Tree Cup Match Point, Time Trial Split Receipts & Ghost Hardening**: `TreeCup.is_match_point()` surfaces pulsing Match Point alerts and live 3-dot ballistic lead cues; `Reentry` Time Trial reports `NEW RECORD!` time deltas alongside `600 m` / `1,200 m` sector splits on the finish card; and `TrialGhost.read_best()` enforces `SaveGuard.direct_path()` (`verify_horde.gd`, `test_invariants.py`). | Compare voluntary couch Cup & Time Trial retries with desktop players ([#14](https://github.com/blisspixel/when-apes-attack/issues/14)). |

## Changes in 0.15.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 & 2 | **Wheelie Parry & Smart Courier Aim Assist**: Wheelie Dashing into an un-parried enemy banana triggers **WHEELIE PARRY! +100**, records `act_parries`, refunds `+20` jet fuel, trims `-0.35 s` dash cooldown, propagates `owner_player_id` for airborne kill refuels, and auto-banks into overhead **Crown Power Sockets**; `_apply_aim_assist()` prioritizes incoming deflectable bananas ahead of Bombers behind them, skips lore signs/terminals, and guides the `999-Volt Rail` onto unpowered sockets (`verify_flow.gd`). | Playtest whether aggressive Wheelie Parries feel intuitive and rewarding under combat pressure in solo and couch co-op ([#13](https://github.com/blisspixel/when-apes-attack/issues/13), [#11](https://github.com/blisspixel/when-apes-attack/issues/11)). |
| 3 & 4 | **Co-Op Downed Beacons, Camera Smoothness & Canopy Rally Boost-Starts**: Downed riders clear particle exhaust and buffered inputs, extra lives restore full jetpack fuel and slam/dash state, solo camera look-ahead smoothly interpolates across facing flips, separated co-op riders display a pulsing world-space `REVIVE P1/P2` rescue beacon & lifeline, and **Canopy Rally** awards timed countdown **Perfect Boost-Starts** (with wider Quick-Start timing) plus pause/restart input resets (`verify_flow.gd`). | Verify Co-Op downed rescue legibility and Canopy Rally countdown boost-start feedback with human pairs on desktop hardware ([#11](https://github.com/blisspixel/when-apes-attack/issues/11), [#14](https://github.com/blisspixel/when-apes-attack/issues/14)). |

## Changes in 0.14.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 & 2 | **Offline Playtest Note exporter & live Pad Diagnostics**: `PlaytestNote` (`playtest_note.gd`) writes a privacy-safe session Markdown summary (`user://playtest_notes/...`, `SaveGuard`-checked against traversal and campaign saves); `PadDiagnostics` (`pad_diagnostics.gd`) visualizes P1/P2 seat ownership, `MOVE_ZONES`/`AIM_ZONES` stick plots, trigger thresholds (`0.35`), and unassigned pads live inside **Controls / Controller & deadzone tester**. | Exercise the live tester with physical controllers across Windows, macOS, and Linux ([#11](https://github.com/blisspixel/when-apes-attack/issues/11), [#23](https://github.com/blisspixel/when-apes-attack/issues/23)) and collect uncoached playtest receipts ([#22](https://github.com/blisspixel/when-apes-attack/issues/22)). |
| 3 & 4 | **HUD & Menu Layout Audit (`HudLayoutAudit`)**: Eliminates the top-right `BossPanel` vs `ComboBadge` overlap (`offset_left=184, offset_right=-268`) and `ComboBadge` vs `GoRightBanner` edge touch, verifying `960x540` bounds and disjoint geometry across solo/co-op HUD states, Controls, Pad Diagnostics, Settings, and Scrap Shop (`verify_tools.gd`). | Extend automated UI checks across compact desktop window overrides and updated gallery captures ([#24](https://github.com/blisspixel/when-apes-attack/issues/24), [#16](https://github.com/blisspixel/when-apes-attack/issues/16)). |

## Changes in 0.13.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 & 2 | **Campaign Crown Power Sockets & tactile wheelchair foley**: Acts 1–5 spawn overhead Crown Power Sockets that charge from deflected bananas (`banana_parry`) or `999-Volt Rail` beams (`lasergun`) to emit a courier chime (`"reply"`), refuel both jetpacks, drop two bananas, boost conveyor speed (`+1.45×` for 6 s), and advance stage progress (+2); `player.gd` adds a wheelie cooldown rim arc, low-fuel hover sputter (`"sputter"`), and high-speed brake tire chirp (`"chirp"`), while `AudioEngine` layers combo/boss harmonic shimmer onto phase-continuous beat synthesis. | Observe whether campaign players spot overhead sockets cleanly and purposefully fish for deflects or Rail lines ([#13](https://github.com/blisspixel/when-apes-attack/issues/13), [#1](https://github.com/blisspixel/when-apes-attack/issues/1)). |
| 3 & 4 | **Scrap Shop Act Scorecard & `10x` roadmap**: Between-act Scrap Shop computes and displays `ACT RECEIPT · ... · RANK S/A/B/C` from act speed, Parries, Close Calls, Crown Sockets, and co-op Team Assists without altering campaign save bytes (`verify_tenx.gd`); [10x Design Vision](TEN_X_VISION.md) synthesizes six elevation pillars alongside three follow-up issues. | Playtest whether the Act Receipt sparks friendly replay chase and gather human controller & diagnostic preferences ([#14](https://github.com/blisspixel/when-apes-attack/issues/14), [#11](https://github.com/blisspixel/when-apes-attack/issues/11)). |

## Changes in 0.12.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 & 2 | **Boss telegraphs, HUD cues & input defense**: King Bananalator projects a ground leap-slam bracket, roar arcs, and a `"CROWN STAGGERED!"` recoil banner with `66%`/`33%` HUD phase notches; zero-overlap contact & leap timer failsafes prevent soft-locks; Acts 2–5 mid-bosses charge a `SALVO_WARNING` glow before firing; damaged barrels spark; HUD displays `"AUDIO MUTED"` and critical `<= 25%` HP (`!`) flags; and `hud.gd` / `arcade_actions.gd` strictly enforce `SeatInput.is_device_active_for_current_mode()` on `JOY_BUTTON_B` (`verify_combat.gd`). | Playtest boss readability muted, critical-HP awareness at couch distance, and physical multi-pad pause/overlay handoffs ([#13](https://github.com/blisspixel/when-apes-attack/issues/13), [#1](https://github.com/blisspixel/when-apes-attack/issues/1), [#11](https://github.com/blisspixel/when-apes-attack/issues/11)). |
| 3 & 4 | **Smart co-op Team Heal & deeper static invariants**: Medkits magnetize toward injured players (`< max_health`), full-HP co-op pickups transfer `+30 HP` (`TEAM HEAL +30!`) to an injured living partner, downed riders ignore lore terminals, and `test_invariants.py` adds pause-handler seat-ownership and non-zero boss knockback guards. | Gather two-player campaign feedback on shared medkit recovery and Act 6 finale clarity ([#11](https://github.com/blisspixel/when-apes-attack/issues/11), [#13](https://github.com/blisspixel/when-apes-attack/issues/13)). |

## Changes in 0.11.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 | **Arcade / Field trials / Loading bay / Power steal** (`Trial.STEAL`) adds the second-room delivery prototype: powering the dispatch lift cuts the overhead express belt (`LIFT POWERED! BELT CUT!`) while keeping 120 ms carry grace and Brake parcel tossing (`verify_steal.gd`). | Run pairs through Loading bay, Handoff line and Power steal per [#10](https://github.com/blisspixel/when-apes-attack/issues/10) to compare voluntary stints and cooperation when stealing power cuts the upper belt. |
| 2 & 3 | **Kinematics, live acts & audio DSP**: variable jump cut, apex hang time (synchronized within 0.08 px of `act1_encounter.gd` preview), 100 ms Wheelie Dash buffer and close-call banana grazes (`+35` + fuel); Bomber windups, Cyber rear flank bonus and living Act 2 parachute cargo / Act 3 overhead tram / Act 5 elevator track & floor counter / Act 6 pyramid reaction (`verify_kinematics.gd`); floating-point beat accumulator `_music_beat_pos` avoiding combo tempo clicks; and static asset/reachability/security invariants (`test_invariants.py`). | Playtest variable jumps, banana grazes, enemy readability, elevator hold music and cutscene prompts on desktop hardware ([#13](https://github.com/blisspixel/when-apes-attack/issues/13), [#1](https://github.com/blisspixel/when-apes-attack/issues/1), [#11](https://github.com/blisspixel/when-apes-attack/issues/11)). |

## Changes in 0.10.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 & 4 | **Arcade / Field trials / Tree Cup** alternates **Spring saplings** vs **Decorative trees** (Solo & Versus) with identical serves, speeds and scoring; spring saplings visibly bend and load before contact (`sapling_bend()`). | Alternate Spring vs Plain courts with human players per [#14](https://github.com/blisspixel/when-apes-attack/issues/14) to verify whether rebounds prompt deliberate shot changes. |
| 1 | **Handoff line** adds a 120 ms belt-carry launch grace with a rear tire streak when launching off or past a closing express belt (`_belt_grace`). | Compare late-jump feel during uncoached Loading bay and Handoff line sessions per [#10](https://github.com/blisspixel/when-apes-attack/issues/10). |
| 3 | **999-Volt Rail** beams now deflect thrown bananas mid-air (`enemy_bananas`). Between campaign acts, the **Bananalator Scrap Shop** keeps its three upgrade offers steady across a visit, adds one free `+40 HP` repair per visit and supports **Undo last buy** (`refund_upgrade()`). | Observe whether players experiment with upgrades before confirming and finish full campaign acts with players ([#13](https://github.com/blisspixel/when-apes-attack/issues/13)). |

## Changes in 0.9.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 | **Arcade / Field trials / Loading bay** adds a clockless, spill-free **Loading bay** parcel-tossing sandbox with Brake tossing, trajectory arc preview, central pass shelf, partner catch (`NICE PASS!`) and direct dock landing (`LANDED!`), plus a point-free **Handoff line** with a cycling 2.6 s upper belt (`verify_bay.gd`). | Run uncoached pairs through Loading bay and Handoff line per [#10](https://github.com/blisspixel/when-apes-attack/issues/10) to test whether passing and tossing feel satisfying before obstacles return. |
| 2 | Acts 2–5 mid-bosses get distinct authored silhouettes and parry/flank counters (tangle Vine-Stalker, flank Hover-Tank's rear plug, jam Bananalator Overseer to halt conveyors, trip Warden's crane winch). King Bananalator honors `hit_flash`, threatens all living co-op riders with leap/beam attacks and takes +25 crown-counter damage + recoil (`verify_bosses.gd`). | Review boss readability, audio cues and full-room rebuilds for Acts 2–6 with human players ([#13](https://github.com/blisspixel/when-apes-attack/issues/13)). |
| 3 | Duplicate-hit guards across enemies, props, pickups and projectiles; `Juice.reset()`, co-op King end-of-fight invulnerability, clean HUD/signal teardowns; stricter `save_guard.gd` path checks, `trial_ghost.gd` leaf symlink refusal, Lookout empty-track cleanup, `relay_lab` constant-time invite match, zip-slip guard in desktop packaging and ElevenLabs header validation. | Keep device, controller and physical playtest checks open on Windows, macOS and Linux ([#11](https://github.com/blisspixel/when-apes-attack/issues/11), [#20](https://github.com/blisspixel/when-apes-attack/issues/20), [#21](https://github.com/blisspixel/when-apes-attack/issues/21)). |
| 4 | **Time trial** records live sector splits at 600 m and 1,200 m with ahead/behind deltas against personal best (`split_time()`), and supports toggling the ghost with gamepad `Y` as well as `G` (`verify_ghost.gd`). Documentation reorganized with automated link, version and zip-safety checks (`test_docs.py`). | Compare Time trial voluntary retries against couch Cup rematches ([#14](https://github.com/blisspixel/when-apes-attack/issues/14)). |

## Changes in 0.8.0

| Wave | Available to play or verify | Next evidence needed |
| --- | --- | --- |
| 1 | A double kill through ten advances the camp wave. Controlled overlaps preserve one damage hit per delay. Both belt variants, hidden sound labels and save isolation have checks. | Compare the original with footage and listen on packaged builds. Run the belt and menu comparisons with new players. |
| 2 | The Silverback depot reopens across processes and team sizes. A shared camera boundary, interrupted revive and shop purchase have input tests. | Test controllers and full screen on all three desktop systems, including suspend and replug. Compare Truck chase with the opening before replacing Act 1. |
| 3 | Play all eight stops in Last Post with or without the stamp. Reverse 336, recirculate a miss and send three boards into the lift. Each seat can operate a clutch. | Watch for an intentional second use of the stamp, a voluntary retry and recognition of Fig's destination. Full campaign replacements, boss counters and new sound production depend on the comparison. |
| 4 | The [separate delivery room](../scripts/relay_lab/README.md) tests two local processes, conflicting claims, packet loss, reconnect and host departure. Race rendering reuses a round mask and skips offscreen scenery. | Compare the ghost with a couch rematch. A player request for remote play and cross-platform evidence are still needed before considering public networking. Keep physical webcam validation in [#21](https://github.com/blisspixel/when-apes-attack/issues/21). |

**First session back.** Use the release build with a fresh local profile. Start with the [uncoached delivery test](#the-first-playtest). Compare the two Last Post settings in alternating order. Record the build, hardware, route choices, misses, intentional recoveries and voluntary retries. The [test guide](PLAYTESTING.md) separates simulated runs from physical observations.

## Changes in 0.7.0

Source and packaging now use Godot 4.8. See [migration and platform checks](RELEASE_REHEARSAL.md#source-toolchain-on-main) and [the timing and art study](ROUTE_STUDY.md). [Last Post design notes](LAST_POST.md) cover the jump math, control choices and decisions that still need players.

- **Wave 1** has two point-free Special Delivery runs in Arcade / Field trials. Alternate Switch belt and Open belt with new players. Use Sound check to shuffle and hide the five delivery cues. The Original test checks pitch, three camp sounds and music isolation.
- **Wave 2** adds Continue together, separate health and fuel gauges, stick dead zones and a hit flash toggle. The truck chase in Field trials offers the canopy shortcut and a low road. A visible orange throw precedes the roll. Board together and answer two knocks from crate 336. This remains an early encounter test. Compare it with Act 1 before committing to a longer chapter. Controls now includes two keyboard layouts, controller button swaps, per-seat tap hover and reduced motion. [Save migration](PLAYTESTING.md#controls-and-saves) covers the Act 2 files from both v0.4.0 and v0.5.0.
- **Wave 3** has solo and paired input runs through the current six acts, including the road, three power cores, final boss and victory screen. [Last Post](LAST_POST.md) prototypes the forest catch, tram handoff, [Postmark Punch](https://github.com/blisspixel/when-apes-attack/issues/18), moving lift, sign ramp and escape in Field trials. They stay separate from the campaign pending the opening comparison and a test with players. The factory reversal arrived in 0.8.0. Act-specific campaign boss redesigns remain open.
- **Wave 4** saves the fastest solo time trial as a local ghost. Compare voluntary retries against a second couch race. Lookout 3D has six planetary postcards, five objects to rotate and the 45-second Freight Watch. All unlocks work with keys or touch. Leave [camera hardware validation](https://github.com/blisspixel/when-apes-attack/issues/21) open. Observe whether people revisit the collection after unlocking an object.

[What the checks prove and how to repeat them](PLAYTESTING.md). We still need in-person play, a hardware pass on each desktop and the decisions below.

The three races now mark all ten service roads with mailbox flags. Four gold ramps on Night Shift Express carry recovering riders over continuous walls. The tram bench reappears in the final comic. The [world guide](LORE_AND_WORLD.md#the-copy-with-the-nick-in-it) traces its route.

## Changes in 0.6.0

- [#16 Menu](https://github.com/blisspixel/when-apes-attack/issues/16) uses the crowned banana and one yellow selection shape. Play Original keeps the poster switch. Arcade now pairs each game with its options. Compare the menu at desktop and handheld sizes and check selection from the couch with a second person.
- [#17 Continue](https://github.com/blisspixel/when-apes-attack/issues/17) separates Stage Practice from the saved campaign. New runs ask before replacing a resumable checkpoint. The chapter test now plays practice before the restart and Continue check.
- [#14 Local multiplayer](https://github.com/blisspixel/when-apes-attack/issues/14) now includes Canopy Rally. The forest shop opens onto Royal Freight Road. Finish the delivery to get to Act 3. In Arcade, try the other two roads and the full driver roster.
- **Arcade / Benchmark** drives the same route for frame-time comparisons. Use it alongside the two-player performance checks below.

## What the review changed

The camp game had one jungle, escalating waves and no ending. Its unused drawings suggest an entire trip to space. The modern prototype already has six acts, controller routing, co-op, a shop and a 3-phase finale. The gap is the quality of the decisions inside each room.

| Evidence at v0.4.0 | Production decision |
| --- | --- |
| The [stage data](../game/scripts/autoload/game_data.gd) require 16, 24, 30, 26 and 22 defeats in the first five acts. The [stage controller](../game/scripts/modes/deluxe_game.gd) spawns around P1 and checks the right edge for the exit. | Put survival quotas in Horde. Build campaign objectives that travel, change the scenery and give the player a reason to move. |
| Five named [mid-bosses](../game/scripts/entities/mini_boss.gd) share a monkey sprite and two main movement patterns. The factory boss is another ape with a conveyor reversal. | Give each boss its own outline, rule and recovery pose. Let the factory itself fight back. |
| The elevator reuses Future City with less gravity. The camera tracks horizontally. Escape is a [cutscene](../game/scripts/ui/cutscene_overlay.gd). | Prototype a real ascent and a playable getaway before commissioning the rest of the art. |
| The old chapter check could finish its Museum visit before tick 25, when the first ape spawns. The global secret could change the modern inventory there. | Test an entire original run and isolate input. Keep exactness claims tied to what we can compare. |
| [#2](https://github.com/blisspixel/when-apes-attack/issues/2), [#3](https://github.com/blisspixel/when-apes-attack/issues/3) and [#4](https://github.com/blisspixel/when-apes-attack/issues/4) introduced bosses, story and 2P. [#5](https://github.com/blisspixel/when-apes-attack/issues/5), [#6](https://github.com/blisspixel/when-apes-attack/issues/6) and [#7](https://github.com/blisspixel/when-apes-attack/issues/7) added input and packaging tests. | Keep those checks. Add evidence for full runs, real devices, readability, laughter and deliberate retries. |

## Wave 1 | A playable collection

The game now opens on new cover art. Choosing Play Original restores the camp poster. The modern campaign's opening, factory and closing comics introduce the King's impossible promise and the first genuine delivery. A successful return briefly exposes the Silverback's red ring for either rider. The remaining five-act redesign and the opening truck chase are proposals.

| Play now | Reason to replay | Next decision |
| --- | --- | --- |
| Special Delivery | The assisted return can save a partner's crossing. Results credit each parcel. | Can a pair divide jobs without coaching? |
| The Last Tree Cup | The other player's new garden can suddenly save a weak return. | Do players deliberately work around the tree after seeing it once? |
| Canopy Rally | A forest race breaks up two combat acts. Each driver has a separate view and can take a different line. | Can both players see a shortcut in time to commit? Does the second player ask for a rematch? |
| Time trial | The steering line, hop timing and chain of rings determine the express time. | Can someone beat their own time by changing one decision? |
| Endless Horde | One or two riders survive on the factory floor. | Does a voluntary risk between waves improve the run? |

| Work | In this build | Before closing |
| --- | --- | --- |
| [#9 Original Mode](https://github.com/blisspixel/when-apes-attack/issues/9) | One visible Play Original button, the old poster, secret isolation and a full-loop input test. | Verify capture timing, source differences, sound and physical controls against the [preservation checklist](ARCHIVE_2000_ANALYSIS.md). |
| [#10 Special Delivery](https://github.com/blisspixel/when-apes-attack/issues/10) | Arcade menu, new art, solo or two-player three-parcel relay, two paths, score, instant retry and 2P Horde. | Run the comparison below and keep the field notes. |
| [#8 Desktop builds](https://github.com/blisspixel/when-apes-attack/issues/8) | Linux, Windows and macOS export paths, packaged checks, checksums and candidate staging. | Qualify each actual OS, inspect signing and distribution, then attach approved archives to a release. An export alone proves little about the first ten minutes. |
| [#11 Couch play](https://github.com/blisspixel/when-apes-attack/issues/11) | One-pad seat choice, assist credits and return to P1. Two pads retain their separate seats. | Both HUDs, co-op Continue, rebindings and assists have automated coverage. Check physical reconnection, accessibility, legibility and fatigue with another person. |

### The first playtest

Recruit five first-time solo players and three pairs, including different levels of controller experience. Invite wheelchair users to review the chair motion, controls and portrayal early, with paid participation budgeted. Make it possible to decline or stop. Use local notes with permission. No background telemetry.

1. Hand over the controller at Title. Say only “Deliver three packages.” Record where someone first looks, which way they go, the first miss, first intentional return, and when they can explain the shutter. Don't coach.
2. Compare the relay to a prototype with the belt always on. Alternate order. Hide points for this comparison. A charge is worth 250 points, the same as 2.5 seconds of speed bonus while that bonus remains. Scoring could otherwise decide the result.
3. On the third crossing, watch whether players change their route or time their launch. After a finish, leave Retry and Menu equally accessible. Note voluntary rematches, both players' contributions and any moments of waiting.
4. Ask “What were you trying to do when you missed?” and “What would you try on one more run?” Record concrete answers and a short clip if agreed.

**Decision rule for this small group.** Aim for four of five solo players to finish uncoached and explain the shortcut, three to choose another run, and two of three pairs to deliberately divide jobs and switch once. Any unrecoverable state blocks expansion. If the open belt is equally appealing, keep the fast ride and change the switch. If aiming overwhelms steering, try a wider return window and a wheelie deflection. If one person does everything, try passing the parcel. Change one variable per round.

## Wave 2 | Prove a whole chapter

[The crash-site heist, #12](https://github.com/blisspixel/when-apes-attack/issues/12) follows the relay test. Target a 6 to 9 minute first clear, with a shorter line for experienced players. Ship one chapter privately for feedback before replacing the remaining acts.

1. Extract a reusable room objective with start, changed, complete and retry states. Keep player movement in one controller. Separate run state, per-seat equipment and profile settings. Use authored spawn points and allow room-specific camera boundaries.
2. Keep Continue protected as checkpoints evolve. Practice, interrupted replacement and failed-write tests now cover the existing save format. Continue supports both team sizes. Truck chase now keeps a separate versioned depot file. Keep its fresh-process and malformed-file checks when revisiting campaign checkpoints.
3. Compare the playable truck chase, two approaches, Silverback and moving exit with the [campaign plan](GAME_DESIGN_2026.md). Use ordinary play for each objective. Test a missed catch, a blocked exit and a full restart. Keep both the new boss checkpoint test and the existing chapter test until a replacement proves the entire new path.
4. Finish [#11](https://github.com/blisspixel/when-apes-attack/issues/11). During the first two-player climb, both riders must remain readable. One person can fall, recover and rejoin while the other keeps moving.

**Move on when** strangers can explain the goal with dialogue skipped, complete it solo and together, and choose different routes on replay. Check that no upgrade or second controller is required.

## Wave 3 | Build the trip to orbit

[Campaign, #13](https://github.com/blisspixel/when-apes-attack/issues/13) pairs Forest and City first. Test moving loads and changing routes with temporary shapes. Then build the Plant, vertical lift and King together, starting with the highest risk, a two-player vertical camera. Budget one new world rule, one signature silhouette and one spectacular payoff per act. Cut a repeated boss or room before diluting those moments.

- Review a short playable room, three poses, foreground contrast and a sound sketch before producing each act. Reuse existing art as a reference library. Keep archival pixels in the original.
- [Audio, #1](https://github.com/blisspixel/when-apes-attack/issues/1) follows cue timing. Decide by listening in a busy room, with music, with sound off and on small speakers. No paid pack is required to play or develop.
- Test the entire campaign from a clean profile through the playable escape. Include recovery from a missed objective in every act, a saved restart after each boss, two-player revives and a credits return. Add a short input recording for each gate.

## Wave 4 | Earn repeat visits

[Replay and multiplayer experiments, #14](https://github.com/blisspixel/when-apes-attack/issues/14) build on the Cup and Canopy Rally already available in Arcade. Test the local ghost with its recorded path, tick rate, course and physics versions. Compare with a second couch run on the lunar court. Keep the experiment people request again. Test a private networked relay separately before committing the campaign to online play.

For online tests, isolate a host-owned session with versioned input, parcel ownership, belt state and score. Predict local steering, reconcile to the host and make deliveries idempotent. Try a late packet during handoff, a simultaneous claim, a reconnect, a departed host and incompatible versions. Verify a clean return to solo and untouched guest progress. Use [Godot's multiplayer API](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html) for a LAN experiment. Internet invitations need their own connectivity, privacy, moderation and cost decisions.

## Release checks across waves

- Test Windows x86_64, Intel and Apple silicon Macs, and Linux x86_64. On Linux include a handheld and both Wayland and X11 where available. Record hardware, OS, build digest and device. Try cold launch, window and fullscreen changes, sleep, audio handoff and save reopening.
- Start with a 60 Hz target on declared test hardware. Capture frame times in the busiest two-player room, including first-use effects. Investigate missed 16.7 ms frames and input stalls. Test 60, 120 and 144 Hz displays for consistent timing. Keep the Original Mode simulation at 20 Hz.
- Follow [Godot controller guidance](https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html). Try Xbox-style, DualSense and generic pads, wired and Bluetooth. Test drift, prompts, reconnect, wrong-seat input and every overlay with the mouse untouched. Include keyboard rollover in the shared layout test.
- Require passing syntax, input and packaging checks. Target 80% or higher coverage for new testable logic. Report coverage separately from assertion counts. Review bundled artwork and audio provenance, keep the old executables out of the game packages and match each published asset to a verified manifest.
