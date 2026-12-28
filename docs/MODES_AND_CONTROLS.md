# Modes, controls and gallery

Full manual for **When Apes Attack (0.19.0)**. See the [roadmap](ROADMAP.md) and [10x design vision](TEN_X_VISION.md) for active milestones, [game direction](GAME_DESIGN_2026.md) for campaign plans and [playtesting](PLAYTESTING.md) for automated verification.

## Profile, Continue and Stage Practice

A fresh profile highlights **Campaign**. **Continue** appears first from Act 2 onward. Choose **Continue solo** or **Continue together**. With one controller, assign it to either rider. Starting a new solo or couch campaign asks before replacing an existing checkpoint. Highlight **Play Original** to see the July 2000 poster, then select it to open the camp game.

**Upgrading from 0.5.0?** Existing campaign checkpoints still work. Use **Stage Practice** to jump into any of the six acts, retry it or choose another without replacing Continue.

Move through menus with the arrows, D-pad or mouse. Choose with Enter, A or a click. Esc or B goes back. In **Arcade**, move up or down to choose a game and left or right to choose how to play. **Controls** lets you change the modern layouts, test seats and dead zones live in **Controller & deadzone tester**, or open **Playtest note & feedback**. **Camp Credits** shows the crew and the original controls.

### Wheelie Parry drill

On `main`, choose **Stage Practice / Wheelie Parry** below Act 6. The Bomber throws once after three beats. Watch the stripes at the end of the platform. As the falling banana reaches them, tap **Shift** or **LB** once, or squeeze **LT**. The action follows your remapped Wheelie button. The chair faces the thrower automatically. Only the wheelie is active in this drill.

A successful return lights the Crown Socket. On a miss, try the timing hint on the result card. **Retry** sets up the same throw. **Practice** returns to the list. Pause with Esc or Start at any point during the countdown or throw. The result waits for your choice. No points, upgrades, streak or best time carry out of the drill.

### Playtest notes

On `main`, open **Controls / Playtest note & feedback**. Use **Next page** with Enter, A or a click to review the local Markdown. The last page returns to the first. You can leave without writing anything.

- **Copy note to clipboard** requests a copy of every page. **Save offline note** writes the same text to a new Markdown file on desktop. Both use the snapshot you opened, even if a controller disconnects. Return to Controls and reopen the panel to refresh it.
- **Open notes folder** shows the existing desktop folder. The save row displays just the filename. Two saves in the same second use different names.
- **Open blank GitHub form** contacts GitHub with the public template name only. Your session stays out of the URL. If you choose to share, review and edit the copied text locally first. GitHub issues and your account name are public. The game never submits an issue.

The setup reflects the current controls. The act page shows available counters, with a computed rank only when act time has elapsed. A benchmark appears only after one has run. Add the actual mode, route and observations yourself in a local editor or on the form. A score or benchmark can't tell us whether you'd play again.

**Playing v0.19.0?** Use the blank form for this workflow. Its separate prefilled option sends session data to GitHub when the browser opens.

## Campaign boss counters

| Act | Boss | How to counter or open an armor gap | Reward or effect |
| --- | --- | --- | --- |
| 1 | Palm-Cannon Silverback | Return a thrown banana while he can survive the hit. | Red ring pops out for 1.5 s; either rider can wheelie in to steal it and end the fight. |
| 2 | Vine-Stalker Mecha-Chimp | Return a banana. | **VINE TANGLED!** 1.6 s stagger taking 2× follow-up damage. |
| 3 | Cyber-Ape Hover-Tank | Flank the amber rear routing plug (`1.75×`) or return a banana. Frontal shield dampens shots to `0.75×`. | **PLUG EXPOSED!** 1.4 s stagger taking 2× follow-up damage. |
| 4 | Bananalator 336 Overdrive | Return a banana. | **PRESS JAMMED!** 1.8 s stagger taking 2× follow-up damage and halting factory conveyors. |
| 5 | Orbital Elevator Warden | Return a banana. | **WINCH TRIPPED!** 1.6 s stagger dropping the Warden from hover to deck height for 2× follow-up damage. |
| 6 | King Bananalator | Return a banana. | **CROWN CRACKED!** Adds +25 bonus damage and interrupts `beam_windup` or `stalk` into a `"CROWN STAGGERED!"` recoil opening. Airborne leap slams project a ground hazard bracket, roars radiate visual rings, and King's HUD bar marks `66%`/`33%` phase transitions. |

Ordinary weapons still damage every mid-boss if you prefer not to parry (including the **999-Volt Rail**, which now deflects thrown bananas mid-air just like projectiles). You can also **Wheelie Parry** (`Shift` / `LB` / `LT`) straight through an incoming enemy banana for **WHEELIE PARRY! +100**, automatically banking the parry toward nearby overhead Crown Power Sockets while refunding jetpack fuel and dash cooldown. Acts 1–5 also hang an overhead **Crown Power Socket**: charge it with a deflected enemy banana or a **999-Volt Rail** beam to refuel both jetpacks, pop two golden bananas, surge factory conveyors forward for 6 seconds and nudge stage objectives forward (`POWER SURGE! +250`). Your chair shows a rear-wheel recharge arc while Wheelie Dash is on cooldown, emits a low-fuel pneumatic sputter below 22% hover fuel, and chirps on hard floor braking. Acts 2–5 mid-bosses flash a glowing throw charge before multi-banana salvos, damaged barrels show sparks before detonating, the HUD flags `"AUDIO MUTED"` when both volumes are muted and marks critical HP (`<= 25%`) with `!`, and collecting a medkit at full HP in 2P co-op automatically transfers `+30 HP` (**TEAM HEAL +30!**) to an injured partner. Releasing Jump early produces a crisp low hop while holding engages hover jets with extra hang time near peak height, Wheelie Dash buffers up to 100 ms before cooldown clears, and skimming past an unparried banana mid-air or mid-wheelie triggers a **Close Call** (`+35` score and `+15` jetpack fuel). In regular campaign waves, Bomber Apes plant their feet and raise a glowing banana during a short windup before lobbing, Cyber Apes expose an amber rear routing plug (`1.35×` damage from behind), Act 2 drops optional parachute cargo overhead, Act 3's Skyway Mail Tram drops bonus pickups and Act 5 plays dedicated orbital elevator hold music as floor numbers climb. Between campaign acts, the **Bananalator Scrap Shop** summarizes your Act Receipt (**Parries**, **Close Calls**, **Sockets**, **Team Assists** and `S`/`A`/`B`/`C` rank), holds its three upgrade offers steady across a visit, includes **one free `+40 HP` repair** (additional repairs cost 3 bananas), and provides an **Undo last buy** button so you can compare upgrades before moving on. In Campaign, close the gap when you see **Stay together**. If someone goes down, a pulsing **REVIVE** beacon points back toward them; roll close and stay there for 1.4 seconds to bring them back without losing a shared life. Comics advance with Space, Enter, A or click (Esc or B skips them), showing active controller or keyboard prompts with seat-isolated joypad input (also enforced on Pause and Arcade `B` buttons).

## Lookout 3D and Field trials

### Lookout 3D

Choose **Arcade / Lookout 3D / Open in browser** or open [game/lookout.html](../game/lookout.html) locally. It works offline.

| Stop | Controls | Reward |
| --- | --- | --- |
| Globe | Drag to turn Simia-9. Choose a pin, Previous / Next or Q / E. Hold A / D, an arrow key or the indicated side of the scene. | Two postmarks earn the ignition ring. Four earn the King's stamp. All six earn Fig's bench. |
| Collection | Drag a model or hold A / D to turn it. Choose Previous or Next to see what's missing. | The banana battery is yours from the start. |
| Freight Watch | Choose Play with keys. Peek around the freight and hold each tag in view. Center between tags. | Tag three in a row in 45 seconds to earn the Night crown. |

The page saves only the collection flags in local browser storage when available. Another browser or a different file path may have a separate collection. If storage is blocked, keep the tab open to keep your finds.

**Use webcam** is optional in each room. Sit centered until the scene responds. Choose Recenter to try again. Video stays in memory. There is no microphone, recording or upload. Esc, stopping, changing rooms or leaving the page releases the camera. A camera session ends at round completion or after 90 seconds. Hardware checks are [pending in #21](https://github.com/blisspixel/when-apes-attack/issues/21).

| Simia-9 | Collection |
| --- | --- |
| ![A raised postal route on the globe and Dot's first postcard](screenshots/18-globe.png) | ![The 3D banana battery in Lost and Found](screenshots/19-battery.png) |

### Loading Bay, Handoff line and Power steal

Open **Arcade / Field trials / Loading bay** to compare three variations from [#10](https://github.com/blisspixel/when-apes-attack/issues/10):

- **Loading bay (No clock, Solo or Co-op):** A spill-free room with no countdown or quota where you can roll, carry, jump onto a central pass shelf and press **Brake** (`S` for P1, `K` for P2, `B` on gamepad) to arc-toss the parcel with a dotted trajectory preview. Catch a partner's toss for a **NICE PASS!** credit or land a box directly onto **Dispatch** (`LANDED!`), flipping the target dock each time without ending the sandbox.
- **Handoff line (3 parcels, Solo or Co-op):** Delivers three point-free boxes with no spill hazard. The overhead express belt cycles on a 2.6 s cadence (1.8 s running with a 0.45 s warning flash before opening into a 0.8 s gap) and grants a brief **120 ms belt-carry grace** with a tire streak on launch, inviting pairs to compare riding the timed upper belt against tossing across the lower floor and central pass shelf.
- **Power steal (3 parcels, Solo or Co-op):** Combines the open belt, parcel tossing and 120 ms carry grace with a dispatch **lift**. Shooting a tossed crowned battery into the overhead socket toggles power between the express belt and the rising lift (`LIFT POWERED! BELT CUT!` / `BELT POWERED!`), so riding the lift steals power from a rider crossing above unless they leap cleanly.

### Tree Cup comparison

Open **Arcade / Field trials / Tree Cup** to alternate **Spring saplings** and **Decorative trees** Solo or Versus with identical serves, speeds and scoring per [#14](https://github.com/blisspixel/when-apes-attack/issues/14). On the spring court, saplings visibly bend and glow as an incoming seed drops into bounce range; on the plain court, planted saplings stay decorative so players can compare whether trees improve tactical shot choice. During live volleys, subtle directional lead dots trace the next fraction of the seed's arc and **MATCH POINT!** flashes once either side reaches two points.

### Last Post

Open **Arcade / Field trials / Last Post**. Choose Solo or Co-op with **Postmark Punch** or **No stamp**. With the punch, both riders share one stamp. Fire while standing on a numbered crate, then jump. Leave the stamp on the first crate and your partner can take the same shortcut. Move it to another crate and the first one loses its spring. See [Last Post design notes](LAST_POST.md) for jump tuning and layout rationale.

| Return to sender | Flight home |
| --- | --- |
| ![The sorting clerk targets crate 2 while P1 waits on a spring](screenshots/22-stamp.png) | ![Two escape pods approaching their numbered beacons](screenshots/23-flight.png) |

Catch three falling route cards. Jump to meet the last tram. In the sorting office, stamp the warned crate before the parcel hits to send it back. Stamp a stuck rider's crate to get them moving again. You can always take the stairs.

Next, run **Bananalator 336** backwards. Stand at the numbered clutch and press Fire when the box is between the brackets. Watch the King's signature come off. A miss sends the same parcel around again. Get all three boards into the lift.

![The third clutch is ready in the reverse factory](screenshots/24-reverse.png)

Climb seven moving decks. The net brings back anyone who falls behind. Fire beside the three bolts to fold the sign into a ramp. Look under the tree before you leave. In the escape pods, use Jump to climb and Brake to cut thrust. Each pilot needs three beacons. A missed beacon comes around again.

### Truck chase

In **Arcade / Field trials**, the King's driver has stolen the ignition ring. Roll right, dodge oranges and move off the clerk's striped drop zone. Take the low road or fire at a banana to power the canopy belt. At the truck, return a toss and wheelie into the loose ring, or keep firing. Board the lift together. Wait for two knocks from crate 336, then tap fire once. Reaching the Silverback saves a separate **Resume Truck chase** entry in Field trials. Return solo or with a partner. Retry from a resumed run takes you back to the boss. Answering Dot clears the bookmark. A new chase replaces it only when you reach the depot again.

| Lookout 3D | Truck chase |
| --- | --- |
| ![Peeking left to reveal a tag](screenshots/16-lookout.png) | ![Two couriers follow the ring truck](screenshots/17-chase.png) |

## Canopy Rally

After the Act 2 shop, take the apes' freight road from the forest through the market to Neo-Simian City. The race gets its own Continue point. Finish anywhere to enter Act 3. The best human finish earns 30, 20 or 10 bananas for first, second or third, paid once when you leave for the city.

In **Arcade**, choose **1P race** or **2P race**. Pick Royal Freight Road to learn the turns, Pip's Market Run for the gold service lanes or Night Shift Express for jumps over full rows of cargo. Look for raised red mailbox flags at shortcuts. Take the gold ramps with two painted tracks to clear cargo walls. Choose a driver each: Frodo and Dot accelerate quickly, Turbo and Lou get longer boosts, and Pip and Bananalator steer more sharply.

| Action | Player 1 | Player 2 | Controller |
| --- | --- | --- | --- |
| Steer | A / D | J / L | Stick or D-pad |
| Start or jump | Space | I | A |
| Brake or drift while turning | S | K | B |
| Use a parcel | Shift | O | LB |

Acceleration is automatic. Hop during the gold countdown ring (**HOP NOW FOR BOOST!**) for a **Perfect Boost-Start** (Quick-Start drivers Frodo and Dot have a wider window), follow close behind another kart for a slipstream, release a drift when the sparks turn blue, or line up a ramp to clear cargo. A battery gives a burst of speed, a coconut targets the next racer ahead and a shield absorbs one hit.

In **Arcade / Endless Horde**, clear each ape wave to open a brief 6-second breather with dropped health and ammo supplies, then choose whether to parry a banana or fire the `999-Volt Rail` into the overhead **Crown Power Socket** to arm a high-pace **2× Overclock** wave (`+100` score per kill and extra banana drops) without touching campaign saves.

## Time trial and Benchmark

In **Arcade / Time trial**, beat the last post over 1,800 m in under 42 seconds. Chain rings, ride the blue strips and hop cargo. Your fastest complete run is saved locally in a separate ghost file. Press **G** on keyboard or **Y** on an assigned gamepad to toggle the ghost. Crossing 600 m and 1,200 m shows live sector split times and ahead/behind deltas against your personal best when a ghost record is loaded, and the finish card summarizes both sector splits alongside any **NEW RECORD!** time delta.

Choose **Arcade**, move down to **Time trial**, then right to **Benchmark**. After a two-second warmup, Frodo drives the same 1,800 m route each time. The [results screen](screenshots/13-benchmark.png) shows average FPS, the 99th percentile frame time and how many frames took longer than the 60 Hz budget. Select **Run again** to compare runs, or press Esc or B to return to Arcade.

The game requests VSync off for the run and restores the prior setting on finish or exit. Use the same window size and CRT setting for comparisons. The numbers describe this time trial. Other modes have different workloads.

## Original Mode controls

The Museum runs a Godot recreation at 640 × 480 with 20 simulation ticks per second. The July 28 build, project, sources, drawings and recordings remain in [archive-2000](../archive-2000/). The old executable stays out of the desktop packages.

Select Start using the mouse, Left/Right and Enter, or D-pad and A. Use **A / D** to move, **Space** to jump, **arrow keys** to shoot, **P** to pause and **Esc** to leave. With a controller, move with the left stick or D-pad, jump with A, fire with the right stick, pause with Start and exit with Back. The first jump is higher on purpose. See [preserved quirks and compatibility changes](ARCHIVE_2000_ANALYSIS.md).

## Campaign and Arcade controls

With one controller, choose its player when starting a two-player game. Two connected controllers have separate assignments. You can also share a keyboard.

| Action | P1 keyboard and mouse | Gamepad | P2 keyboard |
| --- | --- | --- | --- |
| Move | A / D | Left stick or D-pad | J / L |
| Jump and hold to hover | Space or W | A | I |
| Wheelie | Shift | LB or LT | O |
| Brake or drop (or toss parcel) | S | B | K |
| Aim and fire | Mouse and left click or arrows | Right stick, stick click or RT | U facing forward |
| Cycle team gear in Campaign or Horde | 1 to 4, Q / E or mouse wheel | RB / Y or X | Shared |
| Pause | P or Esc | Start on either assigned pad | P or Esc |

These are the defaults. Open **Controls** and choose a keyboard or controller. Select a row and press a replacement. A used key swaps with its previous action, even across players. Esc or a click cancels listening. Restoring keyboards resets both and their hover modes. W, Esc, the other three aim arrows, weapon shortcuts, analog sticks and triggers keep their fixed jobs. Original Mode and menu navigation keep their own bindings.

Choose **Hover mode** per player for Hold or Tap. With Tap, a second press, braking, landing or running out of fuel ends hover. Last Post uses ordinary jumps on land and the same preference for flight thrust. **Reduced motion** suppresses camera shake, hitstop and selected motion effects. Adjust flashes and vibration separately in Settings.

Press F11 or Alt+Enter for fullscreen. Settings include stick dead zones, hit flashes, aim assist, vibration, screen shake, hitstop, in-game CRT and separate music and effects levels. Use Left and Right to adjust levels. Try typing `andrew` on the main title. Original Mode, Special Delivery, the Cup and Canopy Rally ignore it. In the Cup use Right Arrow or RT to serve. In the time trial press Space or A to start.

Special Delivery, the Cup and Arcade races leave campaign progress alone. Relay scores last until you leave. Changes to a course or physics can retire an old ghost record. Online play and a full rebuild of the six acts are [future work](ROADMAP.md).

### Controller and deadzone tester

On `main`, open **Controls / Controller & deadzone tester**. Let both sticks rest. The first number is the raw input and the second is what the game accepts. If the second number stays at zero, drift won't move the rider or fire a shot. Try the smallest dead zone that gives you a steady rest.

- Roll the left stick sideways. The two lines show the edges of the movement dead zone. Moving straight up or down won't roll the chair.
- Circle the right stick. Aim starts outside the gold ring. Squeeze LT and RT past the white marks to light the bars. **Peak** shows the greatest travel seen since opening the tester or changing the controller in that seat.
- Press the Jump key or button shown on either card. Hold lights up while pressed. Tap stays lit until the next press. Try both players together.

Use the arrow keys and Enter or click a row. Controller buttons start in test mode so pressing A or B won't change settings or leave the screen. Press **View / Select** on P1 to use the D-pad, A and B for the menu. Press it again to test buttons. P2 can keep testing. Unassigned controllers are counted and ignored.

**Stick dead zone** cycles through Small, Standard and Large. **Hover mode** cycles through the four pairs of Hold and Tap. **Undo preview** restores the last saved choices. **Back** or Esc discards unsaved changes. **Save changes** applies both choices together. The game doesn't store the test readings or include controller numbers in playtest notes.

## Screenshot gallery

| Arcade selection | Special Delivery |
| --- | --- |
| ![Arcade menu and the new illustration](screenshots/07-arcade.png) | ![Powered belt carrying Frodo and his parcel across the factory](screenshots/08-special-delivery.png) |
| **Choose a driver** | **Split-screen rally** |
| ![The six couriers and apes](screenshots/14-drivers.png) | ![Two drivers on Royal Freight Road](screenshots/15-rally.png) |
| **Royal Freight Road time trial** | **The Last Tree Cup** |
| ![Racing the last post along the forest road](screenshots/11-reentry.png) | ![Two rivals and the lunar garden](screenshots/09-last-tree-cup.png) |
| **The new opening comic** | **The July 2000 menu poster** |
| ![A delivery error](screenshots/10-crash-site.png) | ![Choosing Play Original restores the camp poster](screenshots/12-play-original.png) |
| **July 2000 recreation** | **Modern campaign** |
| ![Frodo and two apes on the original jungle screen](screenshots/05-og-2000-mode.png) | ![Six-act campaign in the jungle](screenshots/02-act1-jungle.png) |
| **Bananalator 336** | **Space Banana Citadel** |
| ![Factory power cores](screenshots/03-act4-banana-plant.png) | ![King Bananalator in the orbital arena](screenshots/04-act5-boss.png) |
