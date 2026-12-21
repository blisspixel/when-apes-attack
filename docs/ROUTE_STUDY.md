# Can you read a delivery at speed?

Three questions shaped this build. Can a rider act in time? Can a second rider see the same opportunity on half a screen? Can someone who skips the dialogue explain why a bench went to the moon?

The numbers below come from this game's code and fixed-step tests. The papers suggest what to measure. They cannot tell us whether the game is fun.

## What happens between seeing an orange and clearing it?

[Lee's analysis of visual braking](https://journals.sagepub.com/doi/10.1068/p050437) asks what information vision supplies about the time left before contact. [Interception studies](https://journals.sagepub.com/doi/10.1068/p190223) also consider when simple timing estimates fail. Our side view gives us exact positions, so we can check the interval directly. In the [truck rehearsal](../game/scripts/modes/truck_chase.gd) the orange first rolled at x = 650. A rider already against the front stop sits at 565. Contact begins inside a 32-unit interval.

```text
time until contact for a stationary rider = (650 - 565 - 32) / 223
                                          = 0.238 seconds
```

That's about 15 ticks at 60 Hz. The chair must already have risen 46 units to clear it. Jump velocity starts at 620 units/s and gravity removes 1100 units/s². With the actual velocity-first integrator and step h, height after n ticks is

```text
y(n) = 620 n h - 1100 h² n(n + 1)/2
y(4) = 38.28           y(5) = 47.08           h = 1/60
```

The old throw left about ten ticks for noticing it and choosing to jump. The orange now travels in an arc for 0.65 seconds before it rolls. Its landing stripe fills during the arc. The first spill in both scripted runs came **53 ticks** after the signal, leaving roughly 48 for input. The difference between the continuous estimate and the simulation includes the tick that both releases and moves the orange. Wheelies, retreating and the overhead belt change the calculation. No universal human reaction time enters it.

**Watch for an early jump.** If people jump as soon as the throw starts and land on the fruit, shorten the arc or make the landing stripe more predictive. Check with sound muted. A louder hit cannot fix a late warning.

## Which jumps can we promise?

[Smith, Whitehead and Mateas](https://users.soe.ucsc.edu/~ejw/papers/smith-tanagra-fdg2010.pdf) used constraints to connect sequences of actions with playable terrain in a platformer. Our roads are hand-authored. We can still give each important pair of gates a physical test.

On [Night Shift Express](../game/scripts/modes/rally_course.gd), a ramp starts a flight of T = 0.82 s. For elapsed flight fraction u = t/T, the [driver](../game/scripts/modes/rally_driver.gd) clears cargo when

```text
4u(1 - u) >= 0.32
(1 - sqrt(0.68))/2 <= u <= (1 + sqrt(0.68))/2
0.0719 s <= t <= 0.7481 s
```

| Ramp to wall, metres | Gap | Constant speed needed before descent | Time at 52 m/s |
| --- | ---: | ---: | ---: |
| 252 to 283 | 31 m | 41.44 m/s | 0.596 s |
| 550 to 583 | 33 m | 44.11 m/s | 0.635 s |
| 1129 to 1162 | 33 m | 44.11 m/s | 0.635 s |
| 1513 to 1548 | 35 m | 46.79 m/s | 0.673 s |

A recovering kart could reach the ramp at 22 m/s. A boost that gradually accelerates towards 61 m/s gives no guarantee about the distance flown. The four gold ramps now supply a minimum 52 m/s during flight. The longest crossing takes at most 41 movement ticks at 60 Hz. At the high end, 66 m/s needs about 0.47 s for the shortest gap. Both ends leave room for sampling and gate overshoot.

The [test](../scripts/verify_menu.gd) starts just before each launch and drives normally through the wall. Four ramps times six drivers times five entry speeds (10, 22, 43, 61 and 66 m/s) gave **120 clears**. Measured lift at the wall ranged from **0.556 to 0.952**. The two slow entries include hit recovery. This checks the ramp once taken. The approach still requires steering. An off-centre miss can be saved with a manual hop or a trip onto the slower verge.

There was a second problem. Crate centres are 0.64 lane units apart and ordinary hit zones span 0.52. A gap of 0.12 looks like solid freight on the screen. A full row now acts as one barrier over the paved interval [-1, 1]. The rail joins the three pictures. Seven test lines at each wall cover the seams, the road boundaries and the verge. A shield pays once.

## How do drivers find the good line?

- [Accot and Zhai's steering law](https://chi1997.acm.org/proceedings/paper/ja.html) uses an integral of distance divided by available width along a constrained path. Their experiments involved input devices. A kart has inertia, rival traffic and optional shortcuts. Use the idea to compare widths on the same road. Never plug the study's fitted coefficients into our race clock.
- A driver moving from lane centre to a launch one lane over needs a lateral change of at least 0.64 - 0.26 = 0.38. With full ordinary steering at 2.0 units/s, that costs at least 0.19 s on a straight even before steering builds up. At 61 m/s, that's 11.6 m of road. Holding drift cuts the rate to 48%, increasing the ideal distance to 24.1 m. The two rails of paint reach 27 m up the approach. Look for cases where another kart obscures both.
- The [Mario Kart World developers](https://www.nintendo.com/en-ca/whatsnew/ask-the-developer-vol-18-mario-kart-world-part-4/) describe pulling attention towards landmarks and letting the shape of the ground signal turns. Their [discussion of transitions](https://www.nintendo.com/au/news-and-articles/ask-the-developer-vol-18-mario-kart-world-chapter-2/) also treats the approach to a district as part of its identity. Here a yellow mailbox with a raised red flag marks each of the ten service lanes. It replaces the closest scenery anchor at or before the turnoff. The tooth-shaped tower leads into tram shelters with orange benches.
- [Pelli and Tillman](https://www.nature.com/articles/nn.2187) describe how surrounding shapes interfere with peripheral recognition. [Mitchell, Francke and Eng](https://cdn.steamstatic.com/apps/valve/2007/NPAR07_IllustrativeRenderingInTeamFortress2.pdf) describe using value and hue to communicate shape. We use a squared stamp and round lenses for the clerk, a pointed silver crest for the thrower, a broken double line for a launch and a continuous rail for a wall. Test silhouettes from a couch. Viewing distance and visual angle matter, so a screen pixel count alone cannot settle the question.

## What moves when you move?

[Arthur, Booth and Ware](https://scholars.unh.edu/ccom/929/) separated head coupling and stereo in a spatial tracing task. Lookout uses a single screen and a horizontal offset. Its camera input estimates the displacement of a small patch of the image. It has no calibrated eye position, physical screen dimensions or stereo pair. Any benefit for finding freight needs its own test.

[Lookout](../game/lookout.html) uses three ways to convey depth.

1. **Globe.** A point at longitude λ and latitude φ starts at (cos φ sin λ, −sin φ, cos φ cos λ). Two rotations bring a selected site towards the viewer. The sign of z separates the hemispheres. Surface patches and pins share the rotation. The Last Tree is on a separate moon. Stop order follows the postal route. Distances on this diagram have no racing scale.
2. **Collection.** Vertices turn in three dimensions. The projection multiplier is 1.1 × 920 / (920 − z). Near faces grow and move farther with a lean. A depth buffer compares interpolated inverse distance at every pixel. This matters where an iron support passes behind Fig's long slats. Sorting whole faces by their centres let a rear leg appear in front.
3. **Freight Watch.** The crates move 185 pixels per unit of lean and the tag layer moves 80. Their relative shift is 105 pixels. The sign of that difference determines which edge reveals the tag. Smoothing uses 1 − exp(−10 Δt) so the response depends on elapsed time. A step from rest to full lean reaches 0.63 in about 0.10 s. Globe stamps require a further 0.48 s held in range. Freight tags use their own 0.67 threshold and 0.32 s hold.

Motion controls remain optional. [Physical validation in #21](https://github.com/blisspixel/when-apes-attack/issues/21) remains open. The browser and synthetic tests can establish input rules and stream cleanup. They cannot establish comfort or tracking quality on hardware.

## What does the racing renderer spend?

The 0.8.0 road renderer reuses one small disc texture for solid circles, stretched shadows and clouds. The renderer can group repeated draws. Spectators and stalls outside the viewport are skipped, with room allowed for the widest palm frond. The same projection, course and vehicle physics still drive play.

At 1280 by 720 with the Windows OpenGL compatibility renderer and an RTX 4090, three fixed camera positions gave these application draw counts. The capture held the simulation still, waited nine frames and averaged the next 80.

| Metres | 0.7.0 | Shared mask | Shared mask and culling |
| ---: | ---: | ---: | ---: |
| 285 | 1,130 | 849 | 849 |
| 856 | 1,004 | 702 | 654 |
| 1,326 | 1,074 | 749 | 743 |

The mask changes how circle edges are sampled. After that change, turning on culling produced identical PNG bytes at each of these three positions. Those are spot checks. Frame rate on a busy machine varied between runs, so a reduction in draw calls cannot establish a sustained frame rate. Repeat the [live benchmark](PLAYTESTING.md#benchmark-checks) on the target device.

## Who would go back for a second look?

[Guadagnoli and Lee](https://doi.org/10.3200/JMBR.36.2.212-224) distinguish a task's nominal demands from the difficulty a particular person experiences. [Deci, Koestner and Ryan](https://pubmed.ncbi.nlm.nih.gov/10589297/) found different effects for different kinds of rewards and feedback. Their studies cannot predict what a player will do for a digital souvenir. Give everyone the banana immediately. Let a player inspect a model, leave, or look for more. The crown is the only streak reward. No campaign power depends on it.

[Henry Jenkins](https://www.anabiosispress.org/VM606/1stPerson_hjenkins.pdf) describes how players can reconstruct events from evidence left in a place. The same nick appears on the tram bench, the model and the seat under the tree. In the truck, the answer to two knocks comes from the player's own hand. Try asking where the bench came from and who answered the crate before explaining either.

### A small, falsifiable playtest

| Question | Keep fixed | Record per person or pair | Reason to revise |
| --- | --- | --- | --- |
| Did the sign teach the turn? | Same road and driver. Alternate which build shows the mailbox first. | First intentional entry, missed turn, ability to point to the cue. | Players steer into the post or confuse it with an item. |
| Does the warning help? | Same front position. Alternate audio on and off. | Which event prompted the first jump, earliest spill and next attempt. | A clean jump on an apparent cue still lands on the orange. |
| Is the collection worth revisiting? | Start with the battery. Offer leaving and another activity equally. | Voluntary inspection after the first unlock, including zero returns. | Riders grind to unlock a prize they never turn around. |
| Did the story travel? | Offer comic skip. Avoid mentioning a bench or a moon. | First unprompted description of destination, recipient and purpose. | Players remember a number or a crown but cannot describe the delivery. |

Counterbalance order across groups. Keep first attempts separate from learned runs. The two riders in a pair share one decision about a rematch. Count them once for that question. Report raw counts with denominators and paired changes. With a few households, use repeated mistakes to choose the next revision. Those observations cannot establish population preferences. Record no camera images or names.

## Kinematics, phase-continuous audio and static invariants (0.11.0)

1. **Variable jump, apex hang time and synchronized preview.** In [player.gd](../game/scripts/entities/player.gd), releasing Jump early in Hold hover mode multiplies upward velocity by `JUMP_CUT_MULT = 0.56` once, while un-jetpacked airtime within `|vy| < 75 px/s` (`APEX_VEL_BAND`) scales gravity by `0.62` (`APEX_GRAV_MULT`) and horizontal acceleration by `1.22` (`APEX_ACCEL_MULT`). Once jetpack hover activates (`_jump_cut_applied = true`), releasing Jump cleanly cuts thrust instead of firing a late jump chop. Mirroring those exact constants in [act1_encounter.gd](../game/scripts/modes/act1_encounter.gd) keeps the 60 Hz hover preview apex locked to actual character physics within **0.08 px** (`verify_kinematics.gd`).
2. **Phase-continuous Chiptune DSP.** [AudioEngine](../game/scripts/autoload/audio_engine.gd) advances a floating-point beat phase `_music_beat_pos` (modulo 16 beats) rather than dividing an integer sample counter by an integer `step_samples` length. When `GameData.combo >= 10` raises tempo by 6%—or when transitioning into Act 5's dedicated 96 BPM `"elevator"` track—notes and percussion step continuously without phase discontinuities or clicks, and muted states bypass synthesis cleanly.
3. **Analytical platform reachability and static invariants.** [test_invariants.py](../scripts/test_invariants.py) verifies every `"res://..."` reference across `.gd` and `.tscn` files, enforces zero native binaries or `archive-2000` inclusions under `game/`, checks signal disconnect/unregistration symmetry and absence of external/network calls (`OS.execute`, `HTTPRequest`, `JavaScriptBridge`), and solves the discrete 60 Hz jump + un-upgraded jetpack vertical envelope (`ground_y`, `gravity_scale`, `JUMP_VELOCITY`, `JETPACK_THRUST`) to confirm every authored platform across all six acts is mathematically reachable without upgrades.
