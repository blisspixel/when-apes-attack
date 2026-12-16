# What would we keep from a week at camp?

**A grinning pilot, a set of wheels and an ape about to make a terrible mistake.** The player should see the mistake coming and have a second to turn it into a shortcut.

These are simulated development reviews. They record disagreements, decisions and things we could learn from a prototype. The [research and playtests](DESIGN_RESEARCH.md) distinguish evidence from predictions. Nothing below represents an interview or a player verdict.

## The first meeting

**Combat**  “I can clear the jungle standing under a good spawn. Why did we give this guy rocket wheels?”

**Level design**  “Take his ignition ring and put it on a truck. He'll chase it.”

**Animation**  “Let me show the ring before anybody explains it. Red circle on the salvage claw. Same circle bouncing out of the boss's bag. Then it's sitting on the nose of the ship.”

**Accessibility**  “What if I can't line up the return and the dash that quickly?”

**Combat**  “I want to land the trick because it feels good. You should still be able to beat him the old way.”

**Decision in 0.5.0**  The Palm-Cannon Silverback plants his feet to throw. Return a banana to stagger him for 1.5 seconds. Either rider can wheelie through the opening to snatch the ring. Ordinary damage still works. The automated test exercises the throw, return, partner's approach and the missed opportunity. He still appears after the existing quota. His bag is the first place to test the chase idea.

## A couch and two controllers

**Multiplayer**  “If you drive, shoot and deliver, I can win the relay with my controller on the floor.”

**Arcade**  “Force a handoff at the centre?”

**Accessibility**  “Then a missed jump can strand both of us. Give me a low shelf where I can leave the box. Let either courier pick it up.”

**Producer**  “Before we build another gizmo, let me see who actually did the work.”

**Decision in 0.5.0**  The relay gives credit for powering the line and moving each parcel. The podium in the Cup gives each side a different reason to move. Winning a point plants a spring in your opponent's garden. Try aiming away from it on the next rally.

**Next experiment**  Build the shelf only if players watch their partner finish whole runs. A soft pass across the shutter should beat a perfect solo carry. A dropped parcel should land on the lower route in reach of either player. No synchronized button press.

## Someone wants a new camera

**Art**  “From behind the chair, I can show how far the mail has to fall.”

**Controls**  “A change of camera costs the player everything they learned about where they'll land.”

**Race design**  “Keep steering left and right. Keep the brake. Give them a gold ring, then a blue boost. Only then put a crate next to a faster line. They can always reach the bottom.”

**Decision in 0.5.0**  Re-Entry is a separate time trial, accessible before the first campaign level. Three sectors bring the pyramid, the orange sky and the palms into view. A bend changes the view. It never secretly changes which lane you're in. Compare a straight descent with a steered run. For human players, measure whether they can predict where a jump will land and whether they look for a faster route.

**Campaign test**  Let the player choose the return slide or a freight lift after a boss. Teach where the chair touches down on an empty straight. Cut to a rear view only when parked. In co-op try parallel tracks with a shared clock, individual recoveries and gates that a teammate can open. Offer a side-view route to anyone who finds the change disorienting.

## Why should I care about a bench?

**Story**  “The King bought the post office so that nobody would ever have to wait again. He made the paperwork instantaneous. Now everybody waits forever.”

**Art**  “Show me a person who is waiting.”

**Level design**  “The same little tree is painted on every unclaimed parcel. We see the tree from the ring road. At the very end somebody under it answers our knock.”

**Story**  “What if the three workers holding up PAUSE have been waiting for somewhere to sit since July 2000?”

**Decision**  Play the claim, the bad count, Fig's complaint and the crew's first break in short comics. Keep the past in the images and the camp credits. In the [proposed story](LORE_AND_WORLD.md), let the player carry the thing that finally proves the King wrong. His perfect scoreboard resets to one genuine delivery. Give it a much bigger cheer than 100%.

## The next playable block

Build three minutes of the [crash-site heist](https://github.com/blisspixel/when-apes-attack/issues/12) before expanding the shop. The timings below are design targets.

| Time | What happens | What the second player can do | Recovery |
| --- | --- | --- | --- |
| 0 to 20 s | The claw takes the ring. The truck pulls away, shedding oranges at the first bump. | Jump onto the scale to tip the loading ramp. | The truck stops for a signature. |
| 20 to 55 s | Follow the wheel marks below or return a slow toss to raise the canopy belt. | Hit the socket from the opposite side and maintain momentum. | The lower path curves back under the belt. |
| 55 to 90 s | A sorting clerk sends a crate down the lane you used last. | Carry the crate to a switch or let it crash through the empty fence. | A red stamp on the ground tells you when to move. |
| 90 to 150 s | The Silverback grabs the mailbag. The red ring slips out on a successful return. | Steal the ring while the other courier holds the boss's attention. | Miss the window and the boss tries again. Defeating him releases the ring too. |
| 150 to 180 s | Race up the truck's lift gate. Hear two knocks from inside the last crate. | Knock once in answer and free Dot. | The step folds down if either rider misses. |

## New gear earns its button

Keep the four camp designs. Carry one optional tool alongside the reliable return. Each tool has a traversal use, a combat use and a reason to put it down. These additions are design proposals.

| New fictional gear | Make a route | Turn an encounter around | Tradeoff |
| --- | --- | --- | --- |
| Postmark punch | Stamp a bouncing platform onto an approved crate. | Stamp a charging clerk's bag and spring the next thrown battery back. | One active stamp. Moving it can cost the shortcut. |
| Parcel tape | Join two swinging gondolas for a moment. | Wrap the Vine-Stalker's load to make it swing wide and reveal the next perch. | The joined load is slower. |
| Echo bell | Send a second knock ahead to call the tram. | Draw the Hover-Tank's shield toward an empty stop. | The same sound wakes up the dock crew. |
| Pocket orchard | Plant one Cup spring on a freight stripe. | Bounce a falling parcel into the Warden's latch. | One bounce. Either courier can spend it. |

### A different opponent at each stop

| Place and silhouette | Tell | Answer | Payoff |
| --- | --- | --- | --- |
| Jungle runner with a square bag | Stamps a lane twice | Let it pass, then follow | Parts the tall grass hiding the low road |
| Forest bell ape with a long tail | Tugs the rope of a loaded basket | Ride the empty basket up | Changes the height of the fight |
| City inspector with a wide visor | Points a spotlight at the loudest source | Knock at an empty door | The tank turns and exposes its routing plug |
| Factory clerk with a fan of forms | Prints the last route you took | Take a different route or jump the incoming crate | Its cargo jams the press for one cycle |
| Warden hanging by one glove | Drops a numbered bolt | Return the falling battery to a service lift | A rescued worker brings back a platform |
| King holding the actual title | A letter's shadow leans before he lets go | Ride the rocking C, then launch off the A | The sign becomes the escape ramp |

## What gets cut first

Cut a second arena before cutting the response to a near miss. Cut a redundant upgrade before adding another menu. If people who understand a mechanic still prefer the simpler version, remove the extra step. Track whether the main adventure gets better when the best arcade ideas cross over. The test is whether someone can describe their own clever save and wants to show a friend.
