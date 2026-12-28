# Playthroughs and release checks

Run from the repository root with Python 3.11+ and Godot 4.8. No network or account is needed once the engine is installed.

```sh
python scripts/playthrough.py --godot godot
python -m unittest discover -s scripts
node --test scripts/test_lookout.cjs
```

On Windows use the full path to the Godot console executable or `--godot godot_console` if it is on PATH. Supply `--out builds/review-01` to select an empty destination. A nonempty destination is rejected. The default creates its own directory under `builds/`.

The runner imports a temporary project, redirects the user profile, gives each test a scratch save, runs at 60 fixed frames per second and removes the temporary project. Chapter and reopen share a save. Delivery receives a copy of that checkpoint, while package checks start with an empty profile. The ghost test reopens the separate time-trial record in another process. A missing marker, engine error, timeout or invalid receipt fails the run. Inspect `report.json`, the per-suite logs, `chapter/chapter_replay.json` and `reentry_receipt.json`. The command outputs a nonzero status on failure.

## What the source checks do

| Run | Checks | Evidence and limits |
| --- | ---: | --- |
| Smoke | Separate | Starts all six acts and exercises the boss, local co-op, secret and camp scene. No later-act completion claim. |
| Original | 36 | Titles, inputs, early level progression, death, restart, isolation, fatal death-tick early return and the three camp sound selections at original pitch. A controlled double hit after the replay checks the wave threshold and contact delay. |
| Silverback | 8 | A controlled encounter with a real return and second rider's wheelie. Also tests timeout and normal damage. |
| Boss counters | 14 | Distinct counter windows and multipliers for Acts 2–5 mid-bosses, conveyor halt on Bananalator Overseer jam, King Bananalator `hit_flash` respect, crown-counter +25/recoil interrupt and 2P beam checks. |
| Menu | 108 on Windows, 110 on Linux | Keyboard and pointer navigation, practice retry and return, confirmation, settings, backup recovery, driver select, item counters, benchmark route, path/symlink/device save guards (including symlinked save read refusal on Linux) and timing math. Fixtures trigger practice clear and the forest shop. Continue reopens on the road and a complete race reaches Act 3. |
| Controls and saves | 40 | Real menu inputs, keyboard swaps, synthetic pad events, both hover modes, legacy progress and future format protection. All six landmarks and intro rectangles fit the 960 by 540 canvas. A separate fixture drives apart, interrupts and completes a revive and buys one shared upgrade. |
| Last Post | 45 | Launch both seat counts, disconnect and resume by keyboard, finish all eight stops, retry and exit. Solo takes the stairs. The pair shares a spring, misses and redirects parcels, rescues a rider and recovers on the lift. Both runs miss a clutch, then recover all three boards. |
| Loading Bay & Handoff line | 18 | Clockless, spill-free sandbox with pass shelf, Brake tossing, partner pass credit, dispatch landing and Handoff line's 2.6 s cycling express belt with three point-free deliveries and unchanged campaign saves. |
| Power steal & enemy tells | 15 | `Trial.STEAL` belt-vs-lift power toggle with 120 ms belt-carry grace, climbing dispatch lift and unchanged campaign save; Bomber windup telegraph before throwing; Cyber Ape `1.35×` rear-plug flank bonus; and dynamic keyboard/gamepad cutscene prompts with unassigned-pad isolation. |
| Kinematics & DSP | 11 | Variable jump height cut vs held jump, Act 1 preview apex alignment within `0.08 px` of real 60 Hz player hover+apex physics, 100 ms dash buffer, one-shot `Close Call +35` banana graze, floating-point `_music_beat_pos` accumulator, Act 5 `"elevator"` music, Act 2/3/5 environmental setpieces and `>= 280 px` 2P co-op wall-edge enemy spawn clearance. |
| Combat telegraphs & HUD | 18 | King Bananalator zero-X horizontal push, leap-state stalk failsafe, `banana_parry` crown stagger recoil, mid-boss `SALVO_WARNING` window, King-only HUD phase notches, `"AUDIO MUTED"` badge toggle, critical HP (`<= 25%`) label flag, `B`-button seat-ownership defense across HUD Pause & `ArcadeActions`, full-HP P1 to P2 Team Heal medkit transfer, downed-rider lore terminal safety, zero-offset Orbital Wheel-Slam facing knockback, Extra Life velocity/buffer reset, Act 4 Bananalator conveyor restore, and zero-vector safety for King fan, mid-boss salvo, banana parry and `explosive_brains`. |
| 10x Courier & Foley | 11 | Crown Power Sockets ignoring pistol shots while charging from deflected bananas or live `999-Volt Rail` beams (plus Rail banana parry `owner_player_id`), Act 1 socket jetpack refuel & `+250` score reward, offline `"reply"`/`"chirp"`/`"sputter"` cues, low-fuel hover sputter, brake chirp, Scrap Shop Act Receipt (`S`–`C`) preserving `ShopNextBtn` focus, Team Heal `act_team_assists` tracking and save-isolated `reset_act_metrics()`. |
| 10x Playtest & Layout | 18 | Opt-in local Markdown `PlaytestNote` export (`user://playtest_notes/...`), traversal & `save_path` overwrite refusal, preservation of existing and pending notes, blank form without session data, local Markdown preview parity, **Benchmark 60 Hz verdict** classification into `PlaytestNote`, **Special Delivery** empty-profile and byte-identical campaign save isolation, live `PadDiagnostics` seat, unassigned-pad & **Hover Mode (`Hold`/`Tap`) preview** monitor in Controls, deadzone cycling across `MOVE_ZONES`/`AIM_ZONES`, `960x540` HUD non-overlap checks across Solo/Co-Op Boss + Mute + Lore + Combo + Go-Right states, HUD `_exit_tree()` tween cleanup, Menu & Scrap Shop bounds checks plus compact `640x360` readability audits across all 8 menu screens, and negative overlap/clipping self-checks. |
| Offline feedback | 22 | [Review, copy, save, reopen and verify the blank form target](#offline-feedback-replay) with simulated clipboard and browser actions. |
| Controller tester | 83 | [Synthetic input replay](#controller-replay) from the title through Controls, remapping, save protection, preview isolation and gameplay. |
| Wheelie Parry drill | 33 | [Timing controls and 100 retries](#wheelie-parry-comparison), stage restarts and profile isolation. |
| Kinetic Flow & Fixes | 13 | Single reward on contact, the 34-pixel limit and spent projectile rejection. **Wheelie Parry** (`+100`, `+20` fuel, `-0.35 s` cooldown, upward Crown Socket bank, parried-banana airborne kill attribution), smart priority Aim Assist (deflectable bananas > Bombers, skips lore signs/terminals, guides `999-Volt Rail` onto unpowered sockets), downed thruster/input cleanup, extra-life fuel/state reset, smooth solo camera look-ahead, co-op downed beacon check, and **Canopy Rally** countdown **Perfect Boost-Start** + edge-flag resets. |
| Horde Overclock & Arcade | 10 | **Endless Horde** wave clearing, 6 s breather & supply drops, optional Crown Socket **2× Overclock** activation (`+100` kill bonus, conveyor surge, Overclock Game Over & `PlaytestNote` wave telemetry), campaign save isolation, `TreeCup.is_match_point()` cues, `Reentry` finish-card record deltas & sector splits, and `TrialGhost.read_best()` `SaveGuard.direct_path()` traversal check. |
| Polish & comparisons | 19 | Tree Cup spring vs decorative-tree comparison (`sapling_bend()` pre-contact bend vs rigid plain tree), Handoff line 120 ms belt-carry grace after belt cutoff, 999-Volt Rail mid-air banana parry and Campaign Shop stable offers + one free repair + undo (including `kevlar_chair` max-HP revert). |
| Chapter | 19 | A failed gate attempt, actual Act 1 progression, shop, save, Original visit and return from Act 1 practice with the same save bytes. Captures the input sequence. |
| Reopen | 9 | A separate process checks the save, Continue focus, solo and paired movement, independent fuel, unlocked stages and Original isolation. |
| Co-op | 38 | Both controller seats, an unrelated pad, pause, replacement, one-pad choice and keyboard. |
| Special Delivery | 50 | Two routes, assisted delivery, credits, a spill, retry, reconnection, both belt trials, save bytes, offline page inclusion and sound fallbacks. |
| Last Tree Cup | 34 | A full solo win with a lob, drive and hover. Two-pad rally and controlled landings for scoring, rebound and rematch. |
| Canopy Rally | 37 | Two complete time trials followed by a two-player race with a simulated controller and keyboard, a parcel, independent inputs, pause, rematch and unchanged save. |
| Depot save and resume | 4 + 12 | Two processes share a copy of the chapter save. Play to the boss, return later, retry solo, switch to co-op, wait for both riders and free Dot. Compare the campaign file hashes. |
| Ghost | 17 | Read back a complete personal run. Check ordered 600 m / 1,200 m split times, `G` and gamepad `Y` toggles, older-rule rejection, invalid samples, partial records and missing finish. Replaying an identical tick count preserves the record. |
| Truck chase | 25 | Finish solo on the low road and together on the belt. Test a spill, a missed ring, normal damage, a wheelie steal, a late partner, the orange warning, two knocks, a fresh answer and retry. |
| Solo campaign | 15 | Start fresh. Reach each shop, finish the kart race, destroy all three cores, clear the bosses and return to the title from victory. |
| Paired campaign | 16 | Play the same campaign with two simulated pads and require a finish for both drivers. |

The source runner checks **798 assertions on Windows** plus smoke. Linux runs 3 symbolic-link checks in place of 1 Windows reserved-device check (**800 total**). The menu suite runs a [120-case grid of wall jumps](ROUTE_STUDY.md) and checks all ten mailbox locations. Campaign completion requires each checkpoint, objective, road finish and victory in order, even if a log contains a success banner. Native packages exercise smoke, chapter, reopen, co-op, relay, Cup and rally for **187 assertions**, plus missing-data and archive checks. The campaign scripts read scene positions to drive simulated sticks. They never change health, spawn enemies or force objectives. The shop check takes the default next-act choice. The shorter chapter and reopen tests cover a purchase and a cross-process restart.

The separate [loopback relay](../scripts/relay_lab/README.md) runs **24 additional checks** in CI. Its project has no campaign autoloads and is excluded from desktop packages. Python `unittest` (`scripts/test_*.py`) verifies playthrough receipts, ElevenLabs audio generator fail-closed guards (including `eleven_text_to_sound_v3`), Markdown link/anchor integrity, version alignment, zip-traversal safety, deterministic ZIP packaging, `playtest.yml` tally rules (`tally_playtests.py`), single-threaded Web bridge/bundle guards (`rehearse_web.py`), `res://` asset integrity, analytical 60 Hz stage platform reachability and static security invariants.

### Offline feedback replay

[verify_feedback.gd](../scripts/verify_feedback.gd) enters Controls from the native title with keyboard and synthetic pad input. It checks the unplayed state, full act and benchmark pages, wrapping at compact size, controller disconnect during review, refresh on reopening, repeated saves and byte equality between the reviewed note, clipboard request and saved file. It rejects protected save paths, traversal and linked directories on Linux or reserved names on Windows. Clipboard, folder and browser requests are captured in memory. No test opens a real form, reads the clipboard or counts a player verdict.

For a human check, ask a consenting tester to review a note, find the saved file and decide what to share. Time the steps without coaching. Keep private observations local. If testers independently choose to submit public forms, compare the first five with a hand count before relying on the tally.

### Controller replay

[verify_pads.gd](../scripts/verify_pads.gd) drives the native menus using a disposable profile and synthetic keyboard and controller input. It repeats a signed sweep at each edge and 0.001 above and below. Movement accepts equality on the horizontal axis. Aim uses radial distance and must exceed its edge. Both triggers must exceed 0.35. The saved preview is checked against the gameplay router. Additional checks cover stationary drift, diagonals, overshoot, button swaps, a third controller, disconnection, keyboard fallback, a protected newer save and unchanged backup bytes.

**Physical checks pending.** With two controllers, compare hands-off drift, full travel, slow trigger pulls and simultaneous Hold and Tap in the [tester](MODES_AND_CONTROLS.md#controller-and-deadzone-tester). Try a spare controller on the Save row. Disconnect P1 while holding Jump and verify that P2 keeps working. Reconnect and compare the chosen settings in a couch game. Record the build, platform and outcomes in [#11](https://github.com/blisspixel/when-apes-attack/issues/11) without device identifiers. Automated checks cannot confirm physical comfort or drift.

### Wheelie Parry comparison

The [input replay](../scripts/verify_wheelie.gd) enters from the title with a scratch Act 2 checkpoint and ghost. It uses normal menu and gameplay input. The [runner](../scripts/playthrough.py) independently checks all 100 numbered retry rows, alternating keyboard and synthetic pad. Dash at ticks 146, 176 and 191 for the early, bank and late cases. Each input and timing pair must reproduce its finish tick. Only the bank may power the socket. The comparison also checks held inputs, pause, reconnect, remapped controls, trigger travel, a no-input break, Original and restoration of the live campaign, save bytes and ghost.

At 60 fixed ticks per second with seed `20000728`, the Windows headless run counted from a resolved miss to the next scripted wheelie press that actually powered a socket. The scripted player chose immediately. Menu input and the countdown are included. These are simulation times for one route, with no human decision time.

| Route | Successful samples | Median ticks | Seconds |
| --- | ---: | ---: | ---: |
| Pause and restart ordinary Act 1, roll toward the socket, hover and bank a different throw | 3 | 441 | 7.35 |
| Exit to the focused drill row and enter again | 3 | 181 | 3.02 |
| Select Retry on the result card | 34 | 177 | 2.95 |

Retry and direct entry share one setup. The four-tick saving gives little reason to add a separate repeat mode. In a voluntary playtest, alternate the starting route. After five attempts, offer the ordinary stage at a new distance. Record the first attempt, voluntary retries, confusion, breaks and desire to continue. A rehearsed bank alone cannot show learning. Physical pad feel and human transfer remain untested.

### Controls and saves

Create an Act 2 save with 7,850 points, 58 bananas, two lives, 33 kills, the shotgun and twin jets. The v0.4.0 and v0.5.0 writers produced identical bytes for this input using Godot 4.8. [The fixture](../scripts/verify_access.gd) uses their text. On first read the file stays intact. Changing a setting creates a versioned save and retains the previous bytes in the backup. Remove the final completion marker to simulate a truncated write at a valid field boundary. Reopening must recover the previous run. A recognized newer format must leave both files untouched, even when the newer body uses unknown syntax.

For the device pass, reassign P1 right and P2 left, swap Jump and Wheelie on the pad and enable Tap for just one player. Restart. Try these together in each seat, pause from either seat and try the fixed menu controls. Test a shared key swap, cancellation, rollover, physical disconnect during flight and both restore options. Check the intro lettering, including the last line, at actual couch distance.

### Lookout 3D

The 19 Node tests run offline. They exercise the globe, projected objects, face occlusion, unlocks, keyboard and pointer input, blocked storage, narrow screens, empty-track cleanup and mocked video streams. The synthetic shift test uses a generated pixel pattern. No test needs a real camera.

1. Start with a new browser profile and leave the camera off. Turn the globe, inspect all six postcards and earn each stamp. Check the ring at two, stamp at four and bench at six. Revisit a stop. It should still have just one stamp.
2. Rotate the battery. At the bench, check that the back supports stay behind both planks from the front. Rotate to see them from behind. Try narrow portrait view and reduced motion.
3. Get three consecutive tags in Freight Watch, then look for the Night crown. Verify that a miss resets the streak. Reload in the same browser at the same address. With storage unavailable, check the session-only notice.
4. Reserve camera tracking, permission prompts, varied lighting, unplugging, recentering and hardware release for [#21](https://github.com/blisspixel/when-apes-attack/issues/21). Include a room change and the 90-second timeout. Report browser, system and behavior in words. No video is needed.

### Field trials

In Arcade, select **Field trials**. Alternate the order of **Switch belt** and **Open belt** between participants. Both hide points and leave the low path available. Give no tips before the first attempt. Record intentional returns, jobs, retries and which rider recovered a missed pickup. Use **Sound check** to compare the five hidden calls.

Try **Truck chase** without coaching. In a second run, compare the lower path and the powered canopy. Check whether the group can explain the red ring, anticipate a falling crate, help a second rider board and answer Dot. Quit at the Silverback, restart the game and use **Field trials / Resume Truck chase**. The adjacent `.depot` file holds elapsed time, powered-belt time, who powered it and spills. Only the boss entrance is saved. Check that a late partner can still board, that holding Fire through both knocks is insufficient and that a fresh reply clears the checkpoint. Try a longer route only after players choose the shortcut without coaching.

Try [Last Post](LAST_POST.md) with a new pair. Record who chose a stamp, who used it, the first missed shipment and the first recovery. Choose **No stamp** for the second run and take the stairs. Reverse the order for the next pair. Keep the music muted for one run. Ask where the bench was left, which deck moved and how each pilot knew which gate to take. Keep the test separate from the campaign.

### Benchmark checks

The headless menu test checks the automatic line, rerun, cancel and known frame intervals. It expects 19 rings and no bumps in about 31.38 seconds of simulation. Fixed FPS and headless runs do not measure display performance.

For a real run, open Arcade and select Benchmark next to Time trial. Check that the two-second warmup is excluded. Timing uses the monotonic clock between successive Godot post-draw signals. The report divides the number of intervals by their total duration, uses the nearest rank for the 99th percentile and counts intervals above 1/60 second. It measures application frame pacing, including CPU work and waits. Keep window size, focus, display mode and CRT settings fixed. Check VSync restoration after completion and cancellation.

### A tuning check that can fail

On the fixed 1,800 m course, record a coasting baseline and a driver that steers towards the next useful gate and hops over crates. Both should finish. In the reference run, coasting took 48.58 s with 8 rings and 12 bumps. Steering took 31.38 s with 19 rings and zero bumps. The automated driver can see upcoming gate coordinates. It checks that steering buys time and that the target can be beaten. Never tune a beginner's time limit against that driver alone.

If both strategies beat 42 s, look for a safe lane that trivializes the route. If neither does, check speed loss and gate spacing. If first-time riders continually brake at blue arrows, revise the art and compare the same route before touching speed. Try one change per session. Record the course revision and keep the same controller for both runs.

### Human review

Use [field notes](DESIGN_RESEARCH.md#playtest-field-notes) and [decision criteria](ROADMAP.md#the-first-playtest). Ask whether the rider could see the contact patch, predict the next turn and understand the score. Offer a rematch and leaving with equal prominence in the comparison. Count voluntary returns separately from instructed attempts. No remote telemetry is collected.

## Before attaching a build

1. Confirm the commit, read the [desktop results](RELEASE_REHEARSAL.md), verify checksums and inspect each archive. Never ship a developer profile, key, source archive or camp executable in the game packages.
2. Check that the workflow has read-only permissions and does not persist checkout credentials. Windows and Mac packaging verify downloaded archives with SHA-512 before caching them and verify cache hits. See [GitHub's workflow security guidance](https://docs.github.com/en/actions/reference/security/secure-use).
3. A direct chapter or reopen test without a separate save is refused. The automation intentionally writes to paths supplied on the command line. Use fresh output filenames in a directory you own. Keep the real player profile out of all test arguments. Save and receipt arguments must use direct paths without parent traversal or links. Outputs must also avoid the save, its backup, temporary files and ghost. The checks guard against mistakes and existing aliases. A concurrent local process with write access to the folder could still replace a path after validation.
4. Confirm the public download digest for each file against the reviewed manifest. Keep signing and OS trust separate from integrity checks. Document warnings without advising people to disable protections.
5. Rehearse a physical controller handoff, focus loss, resume from sleep, audio output change and first launch on clean devices. Keep missing device evidence visible in [#11](https://github.com/blisspixel/when-apes-attack/issues/11).

## Count first visits without pooling repeat attempts

Use the [playtest form](../.github/ISSUE_TEMPLATE/playtest.yml) for one first visit per solo player or pair in the Special Delivery trial. Select Other session for repeats or other modes. Never add names to link participants. Check for repeat visitors with the facilitator before interpreting the results.

Run `python scripts/tally_playtests.py` for all issue pages, or `python scripts/tally_playtests.py --input cohort.json --json` for an offline list of issue objects from a single trial. Use one build per decision. Each object needs number, title, labels and body. Keep the input private.

The [Wave 1 rule](ROADMAP.md#the-first-playtest) requires the same four of five solo visitors to finish uncoached and explain the shortcut. Three of five must voluntarily retry. The same two of three pairs must divide and swap jobs. Larger groups must still meet those fractions. Duplicate issue numbers, ambiguous fields and legacy forms lacking the new answers need review before a passing verdict. A reported stuck state still blocks expansion. A script cannot verify that different issues represent different people or establish how the game felt.
