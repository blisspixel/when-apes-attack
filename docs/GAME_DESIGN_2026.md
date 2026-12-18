# When Apes Attack | Game direction

**You are a courier in a jet-powered wheelchair on a planet where every banana is a battery. You need a ride home. The apes have a shipping department.**

The [camp game](ARCHIVE_2000_ANALYSIS.md) and the existing six-act campaign are both playable. The scenes, Silverback counter and Arcade games below are in 0.6.0. In 0.7.0, Truck chase and [Last Post](LAST_POST.md) let players try the heist and the later route in Arcade / Field trials. The longer campaign rebuild is still proposed. See the [studio review](STUDIO_REVIEW.md) for the decisions and the [roadmap](ROADMAP.md) for production order.

![Frodo takes a wheelie through the Banana Plant as the King watches his power supply fly past](../game/assets/arcade/special_delivery.png)

## The moment worth building around

An ape winds up. You're on the wrong side of a gap. You can dodge downstairs, knock its banana back at it or put that banana in the crown socket overhead. You choose the socket. A pulse runs along a cable. The conveyor kicks, your front wheels lift and you sail through a closing stamp press. A recipient at the far end signs for the box without looking up.

Your friend was already halfway through the gap when you turned on the floor.

That last second is the game. Make it easy to do something clever, clear enough for someone else to see what happened and quick enough to try again.

## The first room

**Playable now in Arcade, Special Delivery.** One screen, three parcels, one or two players. The lit dock changes ends after each delivery. On a miss the machine throws again. The lower passage stays open. Carrying a box leaves the chair's controls intact.

| Try this | What happens | What to watch |
| --- | --- | --- |
| Return a crowned banana toward the socket | The shutter lifts and the express belt carries the rider. | Can a new player predict the second throw? |
| Drop down and wheelie or hover across the spill | Take a longer line without waiting for a throw. A spill costs two seconds and returns the rider with the parcel. | Does an experienced player ever choose this line on purpose? |
| Split the job | One rider takes the package while the other opens the shortcut. Either can collect the next load. | Does the second player feel responsible for the save? |

Each delivery earns 1,000 points, each charge earns 250, and the speed bonus starts at 2,000 and falls by 100 per second to zero. No time limit. The two-player receipt credits each courier who powered the line or delivered a parcel. Retry keeps the session best. Leaving the mode clears it. There are no campaign upgrades or rewards here.

**Try next, in order.** Give the belt an always-on comparison. Then let one charge power only one of two machines. Starting the lift stops the launch belt, so a good rider leaves the belt a split second before their partner steals its power. Only then try passing packages between riders. Keep the lower path usable in every version.

## Two other ways to use the chair today

**The Last Tree Cup.** Read the shadow on the striped court. Rolling beneath the seed lobs it. A wheelie drives it deep. Meet it in the air for a short drop. In solo each stripe calls for a different shot. In local versus a point plants a single-use spring in your rival's garden. Can you get them to waste it?

**Canopy Rally.** The pod crash brings the couriers to Simia-9. After Act 2 they take the road the apes built to the city. The race gives both couriers a chance to earn bananas before Act 3. In Arcade choose a driver, try three routes with a friend, or race the last post alone in a separate time trial.

![The freight road from two drivers' seats](screenshots/15-rally.png)

The [Nintendo developer interview on landmarks](https://www.nintendo.com/en-gb/News/2025/May/Ask-the-Developer-Vol-18-Mario-Kart-World-Chapter-2-2832717.html) suggests a useful test. Can players spot the next district before the name changes? Look for striped fruit stalls, then the tooth-shaped tower and Fig's orange bench. The [driving guide](https://www.nintendo.com/jp/ichikara/aabpa/02_en.html) describes drafting and boost shortcuts. Here a player can stay behind a rival for a slipstream or duck onto the gold mail lane, where a crate guards the second launch.

## How the chair should feel

Start with the current [player controller](../game/scripts/entities/player.gd). The rear wheels carry momentum. The small front wheels tell you when you're committed. A sharp stop, a clean landing and a deliberately late wheelie should each be fun in an empty room.

| Action | Safe use | Skilled use | Feedback |
| --- | --- | --- | --- |
| Roll and brake | Settle on a small landing. | Brake on a moving belt, aim, then release into its speed. | Spokes track speed, tires chirp and the rider leans forward. |
| Jump and hold to hover | Clear a spill and recover from a short jump. | Tap the jets to preserve an arc, refuel in the air and skip a landing. | Jets sputter before empty. A short meter sits by each chair. |
| Wheelie | Cross a brief hazard. | Catch the lip of a ramp, ram an ape and land already rolling. | Front casters lift before the burst. Show cooldown on the rim. |
| Return a banana | Knock away a threat with the same fire input. | Pick an enemy, a power socket or a partner to receive it. | Prongs match the socket. The arc changes shape and a two-note reply confirms a return. |

Keep the current 120 ms jump buffer and grace after leaving a ledge as starting values. A stock wheelie travels about 155 pixels at 740 px/s for 0.21 seconds. Put easy crossings comfortably inside that distance. Test at different frame rates. Make a wheelie deflection an assist option if aiming and steering compete. Never require an exact input on the same frame from two people.

**The camp arsenal becomes a movement kit.** Keep Nick's names and the 101, 50, 300 and 999 numbers as markings on the equipment. The always-available 101 makes precise returns. The Ape-Shredder adds a short vertical boost. The Bananagun lets you skate backwards on a conveyor. The 999-Volt Rail links aligned machines. Show each in a room where the new move saves time. Ensure depleted ammo always leaves a way home.

**Ape behavior should invite a response.** A runner plants its knuckles, looks down a lane and commits. A bomber holds up the fruit for a beat, inviting a return. A cyber ape wears a broad mailbag shield, turns slowly and exposes a plug on its back. Let a player ride the opening created by a mistake. Keep danger visible before it can deal damage. Reserve the loudest feedback for reversals and near misses.

**The first campaign reversal is playable.** The Silverback plants his feet before he throws. Return the banana while he has enough health to survive it. A red ring and a countdown appear. Either player can steal it with a wheelie in 1.5 seconds. A missed chance returns the boss to his usual pattern.

## The cast and the joke

Frodo is good at his job, impatient with paperwork and delighted by speed. The chair belongs to him and he knows exactly how to make it sing. Show him tuning a wheel in the shop, picking a line and acknowledging a perfect landing. Ask wheelchair users to critique motion and staging. Keep the humor on the bureaucracy of an alien banana empire.

Turbo, the second courier, used to run dispatch. Give them equal movement and their own silhouette, a square yellow pack, cyan tires and a route map that keeps unfolding. In solo, a dispatch stamp can carry Turbo's dry commentary. In co-op, let the second player make decisions and finish the scene.

King Bananalator runs the only shipping company on Simia-9. His face is on every sack and safety film. He takes credit for every successful delivery. Three shift workers from the original pause screen have been holding up that sign since 2000. One of them quietly starts throwing batteries to the couriers.

> **Machine**  ONE ESCAPE POD. DESTINATION, ROYAL SALVAGE.
>
> **Frodo**  I'm still in it.
>
> **Machine**  TWO ITEMS.

Use two or three hand-drawn poses, then give control back. Let players skip every line. The crate, its red ring and the distant pyramid tell the story even with the sound off.

## Six acts, six different things to do

First-clear target for the complete adventure is roughly an hour, with a satisfying ten-minute session at each stop. Treat this as a pacing hypothesis. Cut dead time when players master the route.

### 1. Crash site | Catch the truck

Open with the original cyan sky, orange ground and crooked palms. A claw peels a red ignition ring off Frodo's pod, stamps it with a grinning banana and drops it on a truck. Give the player control as the truck pulls away. It stops at each depot so a beginner can always catch up.

Keep the recoverable vent and barrier. Let the player roll underneath the first loading platform or take the canopy by returning a slow toss. The Palm-Cannon Silverback shakes a tree before it launches a cluster. Slip beneath it or power the loading arm to scoop the Silverback into its own truck. The moving truck is the exit. No quota.

### 2. Deep forest | Save the falling cargo

Follow the crooked tree trunks into three heights of sorting line. Falling parcels open like parachutes. Save one to continue, save all three for a page from the camp sketchbook. The easy route deposits missed boxes in a net below. Skilled players bounce between gondolas without touching ground. The Vine-Stalker cuts one line at a time, showing which branch will bow before it lets go. Use its own swing to reach the freight station.

### 3. Future City | Steal the address

The angular archways and painted road stripes become a routing puzzle. Chase a mail tram across the skyline. Redirect a switch to send the tram under you, then drop onto the roof. The Hover-Tank patrols the front. Its shield follows the loudest rider, so a solo player can bait a turn using a returned banana and a pair can split up. The shipping label points straight to the Plant.

### 4. Banana Plant | Run the line backwards

![The cut factory panorama with a banana on a sack, a small labeled machine and a BOSS door](../game/assets/bg/inside_bp.png)

Give the crooked “DOG POOP MAKES ME CRY” sign one silent beat outside. Leave it unexplained. Inside, break the panorama into working stations. The sack swells, the press stamps, the cyan pipe coughs and the BOSS door inches open.

Bananalator 336 **is** the boss. Move one charge between the intake, press and dispatch. Reverse the intake to spit out the ring, pin the press in the up position and launch the box from dispatch. A failed cycle drops it into a return chute with a shorter path back. Ride the parcel through BOSS. Behind the door is a tiny freight elevator playing hold music.

### 5. Orbital elevator | Keep the lift together

Start in an absurdly small, quiet car. The wall falls away to reveal an orbital shaft. Track vertical progress by floor numbers and the city shrinking underneath. The Warden unbolts one marked platform at a time. Hover to a safe ledge, then return power to the lift or ride a counterweight. Catch falling players on a trailing service platform. Move the camera only when both players have somewhere to land. Restore the last floor after a wipe.

### 6. Space Citadel | Play the title screen

![The original striped orbital deck, lone tree and yellow pyramid](../game/assets/bg/boss_arena.png)

The red ring fits the little red oval on the pyramid. The King insists on a signature. He flexes like the camp title, then holds up **ATTACK** in those same impossible letters.

1. Dodge his poses on the striped deck. The tree bends before each low-gravity gust. A returned banana knocks the first letter loose.
2. Read the shadows and ride the falling letters. The crossbar of the A catches a rider. The C rocks like a half-pipe. A missed landing puts you back on the deck.
3. Power the hangar with the ring. The three shift workers lower the rest of the sign into a ramp. Race onto the ship yourself. A wipe restarts at the ramp.

At home a parcel arrives. Inside is a single bruised banana, stamped **RETURN TO SENDER**. Cut to the original crew credits. The next time you open the modern title, three tired apes are trying to put the letters back.

## Progression, company and replay

- **Campaign.** Use short room checkpoints, fast retries and a clear Continue choice. Keep the shop between acts. Offer two visible alternatives and a free repair. First try longer airtime versus a quicker wheelie recharge. Every purchase changes a route or a decision. Let players test and undo before leaving. Move limited lives into an optional arcade ruleset.
- **Two players.** Share the route, upgrades and rescues. Test independent tool selection against today's shared arsenal. A player drawing the boss away, opening the belt or saving a box deserves visible credit. Offer separate fuel indicators and a shared-camera catch-up ride. If one person disconnects, freeze the action and preserve the parcel.
- **Stage practice.** Start from any cleared room with fixed equipment. Keep the best clean delivery and fastest line separately. Let a player race their own ghost and see time gained at the split. Keep practice out of Continue.
- **Arcade.** Preserve Horde as the pure survival outlet. Try alternating short rushes and quiet reward beats, with an optional wager to crank the next wave. Compare the current [Last Tree Cup](DESIGN_RESEARCH.md) and Canopy Rally with an optional recorded ghost. Test one mode at a time.
- **Secrets.** Optional terminals show a camp drawing beside the finished scene. Give the lost health recording its moment in the shop. Keep the Andrew prank away from Original Mode and competitive records.

## Art, sound and readability

Keep the jagged typography, skinny limbs, saturated skies, bizarre scale and unapologetically uneven perspective. Use the new [comic key art and crowned banana](ART_DIRECTION.md) as references for gesture and expression. The player's silhouette, the next landing and the most urgent moving object should read at handheld size.

Use quieter backgrounds during play. Make the road or track clearly meet the wheels. Show a moving belt with chevrons and rollers. Draw a power socket as a crown over two slots. Draw spendable currency as a stamped token and mark deliverable boxes with a band. Test silhouettes in grayscale, with scanlines off and with both riders overlapping. Keep explanatory text inside the screen. Let menus breathe and retain the original poster.

Give the courier a rolling rhythm and the King a pompous three-note fanfare. Fold the factory stamp into the beat, cut the music in the elevator and bring the jungle melody back on the final ramp. Keep throw, return, power and delivery distinguishable over the music. Pair each with motion, captions where needed and optional rumble. Let players reduce flashes, camera motion and hitstop independently.

The [roadmap](ROADMAP.md) sets test priorities and the order of production. The [lore reference](LORE_AND_WORLD.md) records what came from camp and what the current remake already imagines.
