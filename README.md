# When Apes Attack

[![CI](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml/badge.svg)](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml)

In July 2000, a team at DigiPen Summer Computer Camp made a game in a week. A grinning guy in a wheelchair, five very fast monkeys and a strip of orange ground made it into the build. A banana factory, a city, an orbital hangar and a plan for four weapons survived in the folder.

**Original Mode** keeps the game they finished. **Campaign and Arcade** explore the game those drawings suggest.

[Roadmap and GitHub issues](docs/ROADMAP.md) · [Game direction](docs/GAME_DESIGN_2026.md) · [Research and playtests](docs/DESIGN_RESEARCH.md) · [Road physics, perception and art](docs/ROUTE_STUDY.md) · [Camp archive](docs/ARCHIVE_2000_ANALYSIS.md) · [Studio review and next levels](docs/STUDIO_REVIEW.md)

![Title menu with Campaign selected beside the modern cover](docs/screenshots/01-title-menu.png)

## Play

**[Download the latest release](https://github.com/blisspixel/when-apes-attack/releases/latest)**. Version 0.8.0 adds a checkpoint for Truck chase, an eighth stop in Last Post, a no-stamp challenge and a co-op camera that keeps both chairs in sight. Choose the archive for your system. The Windows build is unsigned and the Mac build uses an ad hoc signature without notarization. See [verification and launch guidance](docs/RELEASE_REHEARSAL.md) before opening a download.

| System | From an extracted release | From source with Godot 4.8 |
| --- | --- | --- |
| Windows x86_64 | Open `play-windows.bat` with the EXE and PCK together | Double-click `play.bat` or `open-editor.bat` |
| macOS, Apple silicon or Intel | Open `When Apes Attack.app` or use `play-macos.command` | Open `game/project.godot` in Godot and press F5 |
| Linux x86_64 | Run `./play-linux.sh` in the extracted directory | Run `godot --path game` from the repository root |

For source builds on Linux, use glibc 2.34 or later. On Windows, set `GODOT_BIN` to select a specific executable. The launchers also recognize a verified local 4.8 cache, WinGet and `godot.exe` on PATH.

For a new source checkout, run `godot --headless --path game --import` first or let the editor import resources. Godot is unnecessary for an exported build.

## Choose a game

Campaign continues the six-act story. Field trials are short, replayable experiments. You can play them before starting a campaign.

| Mode | Players | What to try |
| --- | --- | --- |
| **Play Original** | 1 | Survive the original jungle. Ten kills gets you to level two. The monkeys get faster. |
| **Campaign** | 1 or 2 local | Roll from the crash site through six acts of Simia-9. Parry thrown bananas, find five logs, buy chair upgrades and face King Bananalator in low gravity. |
| **Arcade / Special Delivery** | 1 or 2 local | Get three boxes to the lit docks. Shoot a crowned banana back to power the express belt. Missed it? Drop down, wheelie or hover over the spill, then jump back up. |
| **Arcade / The Last Tree Cup** | 1 or 2 local rivals | Lob on contact, wheelie to drive deep or hover to drop short. Aim for three marked stripes solo. In versus, each point plants a springy sapling on the other side. First to three wins. |
| **Arcade / Canopy Rally** | 1 or 2 local rivals | Pick one of six drivers and three roads. Race a field of six solo or on split screen. |
| **Arcade / Time trial** | 1 | Beat the last post over 1,800 m in under 42 seconds. Chain rings, ride the blue strips and hop cargo. |
| **Arcade / Endless Horde** | 1 or 2 local | Hold the Banana Plant floor for as long as you can. No exit objective. |
| **Arcade / Lookout 3D** | 1 | Turn the globe, find six postmarks, inspect 3D souvenirs or play Freight Watch. All rewards are available with keys or touch. |
| **Arcade / Field trials** | 1 or 2 local | Catch the ring truck, deliver Fig's bench in Last Post, compare factory routes or try a listening test. |
| **Arcade / Benchmark** | Automatic | Watch Frodo take the ring line and measure frame times on this machine. |
| **Stage Practice** | 1 | Jump into any of the six acts, retry it or choose another. Your campaign and records stay intact. |

**Upgrading from 0.5.0?** Existing campaign checkpoints still work. Use Stage Practice to revisit an act without replacing Continue.

A fresh profile highlights **Campaign**. **Continue** appears first from Act 2 onward. Choose **Continue solo** or **Continue together**. With one controller, assign it to either rider. Starting a new solo or couch campaign then asks before replacing the checkpoint. Highlight **Play Original** to see the July 2000 poster, then select it to open the camp game.

Move with the arrows, D-pad or mouse. Choose with Enter, A or a click. Esc or B goes back. In Arcade, move up or down to choose a game and left or right to choose how to play. **Controls** lets you change the modern layouts. **Camp Credits** shows the crew and the original controls.

In Campaign, send a banana back at the Palm-Cannon Silverback. When the red ring pops out, either rider has 1.5 seconds to wheelie in and steal it. Ordinary damage still works. The new comics advance with Space, A or click. Esc or B skips them.

Special Delivery, the Cup and Arcade races leave campaign progress alone. Relay scores last until you leave. The time trial keeps your fastest complete run in a separate local ghost file. Press **G** to hide or show the ghost. Changes to the course or physics can retire an old record. Online play and a full rebuild of the six acts are [future work](docs/ROADMAP.md).

### Lookout 3D and Field trials

Choose **Arcade / Lookout 3D / Open in browser** or open [game/lookout.html](game/lookout.html) locally. It works offline.

| Stop | Controls | Reward |
| --- | --- | --- |
| Globe | Drag to turn Simia-9. Choose a pin, Previous / Next or Q / E. Hold A / D, an arrow key or the indicated side of the scene. | Two postmarks earn the ignition ring. Four earn the King's stamp. All six earn Fig's bench. |
| Collection | Drag a model or hold A / D to turn it. Choose Previous or Next to see what's missing. | The banana battery is yours from the start. |
| Freight Watch | Choose Play with keys. Peek around the freight and hold each tag in view. Center between tags. | Tag three in a row in 45 seconds to earn the Night crown. |

The page saves only the collection flags in local browser storage when available. Another browser or a different file path may have a separate collection. If storage is blocked, keep the tab open to keep your finds.

**Use webcam** is optional in each room. Sit centered until the scene responds. Choose Recenter to try again. Video stays in memory. There is no microphone, recording or upload. Esc, stopping, changing rooms or leaving the page releases the camera. A camera session ends at round completion or after 90 seconds. Hardware checks are [pending in #21](https://github.com/blisspixel/when-apes-attack/issues/21).

| Simia-9 | Collection |
| --- | --- |
| ![A raised postal route on the globe and Dot's first postcard](docs/screenshots/18-globe.png) | ![The 3D banana battery in Lost and Found](docs/screenshots/19-battery.png) |

### Last Post

Open **Arcade / Field trials / Last Post**. Choose Solo or Co-op with **Postmark Punch** or **No stamp**. With the punch, both riders share one stamp. Fire while standing on a numbered crate, then jump. Leave the stamp on the first crate and your partner can take the same shortcut. Move it to another crate and the first one loses its spring.

| Return to sender | Flight home |
| --- | --- |
| ![The sorting clerk targets crate 2 while P1 waits on a spring](docs/screenshots/22-stamp.png) | ![Two escape pods approaching their numbered beacons](docs/screenshots/23-flight.png) |

Catch three falling route cards. Jump to meet the last tram. In the sorting office, stamp the warned crate before the parcel hits to send it back. Stamp a stuck rider's crate to get them moving again. You can always take the stairs.

Next, run **Bananalator 336** backwards. Stand at the numbered clutch and press Fire when the box is between the brackets. Watch the King's signature come off. A miss sends the same parcel around again. Get all three boards into the lift.

![The third clutch is ready in the reverse factory](docs/screenshots/24-reverse.png)

Climb seven moving decks. The net brings back anyone who falls behind. Fire beside the three bolts to fold the sign into a ramp. Look under the tree before you leave. In the escape pods, use Jump to climb and Brake to cut thrust. Each pilot needs three beacons. A missed beacon comes around again.

### Truck chase

In **Arcade / Field trials**, the King's driver has stolen the ignition ring. Roll right, dodge oranges and move off the clerk's striped drop zone. Take the low road or fire at a banana to power the canopy belt. At the truck, return a toss and wheelie into the loose ring, or keep firing. Board the lift together. Wait for two knocks from crate 336, then tap fire once. Reaching the Silverback saves a separate **Resume Truck chase** entry in Field trials. Return solo or with a partner. Retry from a resumed run takes you back to the boss. Answering Dot clears the bookmark. A new chase replaces it only when you reach the depot again.

| Lookout 3D | Truck chase |
| --- | --- |
| ![Peeking left to reveal a tag](docs/screenshots/16-lookout.png) | ![Two couriers follow the ring truck](docs/screenshots/17-chase.png) |

### Canopy Rally

After the Act 2 shop, take the apes' freight road from the forest through the market to Neo-Simian City. The race gets its own Continue point. Finish anywhere to enter Act 3. The best human finish earns 30, 20 or 10 bananas for first, second or third, paid once when you leave for the city.

In **Arcade**, choose **1P race** or **2P race**. Pick Royal Freight Road to learn the turns, Pip's Market Run for the gold service lanes or Night Shift Express for jumps over full rows of cargo. Look for raised red mailbox flags at shortcuts. Take the gold ramps with two painted tracks to clear cargo walls. Choose a driver each. Frodo and Dot accelerate quickly, Turbo and Lou get longer boosts, and Pip and Bananalator steer more sharply.

| Action | Player 1 | Player 2 | Controller |
| --- | --- | --- | --- |
| Steer | A / D | J / L | Stick or D-pad |
| Start or jump | Space | I | A |
| Brake or drift while turning | S | K | B |
| Use a parcel | Shift | O | LB |

Acceleration is automatic. Follow close behind another kart for a slipstream, release a drift when the sparks turn blue, or line up a ramp to clear cargo. Try the gold service lanes for a faster line. A battery gives a burst of speed. A coconut targets the next racer ahead. A shield absorbs one hit.

### Take the benchmark for a spin

Choose **Arcade**, move down to **Time trial**, then right to **Benchmark**. After a two-second warmup, Frodo drives the same 1,800 m route each time. The [results screen](docs/screenshots/13-benchmark.png) shows average FPS, the 99th percentile frame time and how many frames took longer than the 60 Hz budget. Select **Run again** to compare runs, or press Esc or B to return to Arcade.

The game requests VSync off for the run and restores the prior setting on finish or exit. Use the same window size and CRT setting for comparisons. The numbers describe this time trial. Other modes have different workloads.

| Arcade selection | Special Delivery |
| --- | --- |
| ![Arcade menu and the new illustration](docs/screenshots/07-arcade.png) | ![Powered belt carrying Frodo and his parcel across the factory](docs/screenshots/08-special-delivery.png) |
| **Choose a driver** | **Split-screen rally** |
| ![The six couriers and apes](docs/screenshots/14-drivers.png) | ![Two drivers on Royal Freight Road](docs/screenshots/15-rally.png) |
| **Royal Freight Road time trial** | **The Last Tree Cup** |
| ![Racing the last post along the forest road](docs/screenshots/11-reentry.png) | ![Two rivals and the lunar garden](docs/screenshots/09-last-tree-cup.png) |
| **The new opening comic** | **The July 2000 menu poster** |
| ![A delivery error](docs/screenshots/10-crash-site.png) | ![Choosing Play Original restores the camp poster](docs/screenshots/12-play-original.png) |
| **July 2000 recreation** | **Modern campaign** |
| ![Frodo and two apes on the original jungle screen](docs/screenshots/05-og-2000-mode.png) | ![Six-act campaign in the jungle](docs/screenshots/02-act1-jungle.png) |
| **Bananalator 336** | **Space Banana Citadel** |
| ![Factory power cores](docs/screenshots/03-act4-banana-plant.png) | ![King Bananalator in the orbital arena](docs/screenshots/04-act5-boss.png) |

### Original Mode controls

The Museum runs a Godot recreation at 640 × 480 with 20 simulation ticks per second. The July 28 build, project, sources, drawings and recordings remain in [archive-2000](archive-2000/). The old executable stays out of the desktop packages.

Select Start using the mouse, Left/Right and Enter, or D-pad and A. Use **A / D** to move, **Space** to jump, **arrow keys** to shoot, **P** to pause and **Esc** to leave. With a controller, move with the left stick or D-pad, jump with A, fire with the right stick, pause with Start and exit with Back. The first jump is higher on purpose. See [preserved quirks and compatibility changes](docs/ARCHIVE_2000_ANALYSIS.md).

### Campaign and Arcade controls

With one controller, choose its player when starting a two-player game. Two connected controllers have separate assignments. You can also share a keyboard. In Campaign, close the gap when you see **Stay together**. If someone goes down, roll close and stay there for 1.4 seconds to bring them back without losing a shared life.

| Action | P1 keyboard and mouse | Gamepad | P2 keyboard |
| --- | --- | --- | --- |
| Move | A / D | Left stick or D-pad | J / L |
| Jump and hold to hover | Space or W | A | I |
| Wheelie | Shift | LB or LT | O |
| Brake or drop | S | B | K |
| Aim and fire | Mouse and left click or arrows | Right stick, stick click or RT | U facing forward |
| Cycle team gear in Campaign or Horde | 1 to 4, Q / E or mouse wheel | RB / Y or X | Shared |
| Pause | P or Esc | Start on either assigned pad | P or Esc |

These are the defaults. Open **Controls** and choose a keyboard or controller. Select a row and press a replacement. A used key swaps with its previous action, even across players. Esc or a click cancels listening. Restoring keyboards resets both and their hover modes. W, Esc, the other three aim arrows, weapon shortcuts, analog sticks and triggers keep their fixed jobs. Original Mode and menu navigation keep their own bindings.

Choose **Hover mode** per player for Hold or Tap. With Tap, a second press, braking, landing or running out of fuel ends hover. Last Post uses ordinary jumps on land and the same preference for flight thrust. **Reduced motion** suppresses camera shake, hitstop and selected motion effects. Adjust flashes and vibration separately in Settings.

Press F11 or Alt+Enter for fullscreen. Settings include stick dead zones, hit flashes, aim assist, vibration, screen shake, hitstop, in-game CRT and separate music and effects levels. Use Left and Right to adjust levels. Try typing `andrew` on the main title. Original Mode, Special Delivery, the Cup and Canopy Rally ignore it. In the Cup use Right Arrow or RT to serve. In the time trial press Space or A to start.

## Verify from source

Run the [automated playthroughs](docs/PLAYTESTING.md) with Python 3.11 or newer and Godot 4.8. Use the console executable on Windows.

```sh
python scripts/playthrough.py --godot godot
python -m unittest scripts.test_playthrough
```

The first command imports a disposable copy, boots all six acts and exercises the original game, the Silverback, a real first chapter and checkpoint reopen, co-op, a split-screen race, the road checkpoint, the court, the relay, menu navigation, practice isolation and the automated benchmark route. It writes a JSON summary, logs and receipts under `builds/playthrough-*`. The controls are simulated. The later campaign acts have smoke coverage. The [playtest plan](docs/DESIGN_RESEARCH.md#playtest-field-notes) covers human feedback.

More detail is in the [world reference](docs/LORE_AND_WORLD.md), [new artwork](docs/ART_DIRECTION.md), [optional sound pack](docs/AUDIO_AND_ELEVENLABS.md) and [release rehearsal](docs/RELEASE_REHEARSAL.md).

## Original July 2000 DigiPen crew

Andrew Piper (lead programmer), Brennen Jones (programmer), Nick Seal (menu art and `weapons.cpp`), Raj Foro (Frodo and backgrounds), Russ Malloy (monkeys) and Alistar L. B. Patrick (game tester).
