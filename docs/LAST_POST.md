# Last Post | One stamp, two riders

Choose **Arcade / Field trials / Last Post**. The clerk sees a parcel with an address and sends it there. The riders can change that address once the delivery has already started. That is the whole trick.

This is a short, self-contained rehearsal for [the tool in #18](https://github.com/blisspixel/when-apes-attack/issues/18) and [the later acts in #13](https://github.com/blisspixel/when-apes-attack/issues/13). It borrows the campaign's drawings and the [story of Fig's bench](LORE_AND_WORLD.md). Choose Postmark Punch or No stamp for either seat count. No purchase, inventory, checkpoint or personal best carries across. The pause screen offers a retry. The full campaign and the July 2000 game keep their own routes.

## What changes under your hands?

Gillian Smith and colleagues start with a sequence of player actions and then lay out the geometry in [Rhythm-Based Level Generation for 2D Platformers](https://eis.ucsc.edu/papers/smith-fdg-09.pdf). These rooms are hand built. Sketching the inputs first exposed a problem with putting a second staircase right after the first. It asked the same question twice. The forest gives the jump hand a rest and the tram asks for one well-timed jump before the stairs return.

| Stop | What the rider does | What can go wrong and how to recover |
| --- | --- | --- |
| Stamp School | Stand on a numbered crate, fire, then jump. A second rider can use the same spring. | Moving the stamp switches off the old one. Every step remains within ordinary jump height. |
| Deep Forest | Move beneath three falling cards. Divide the floor or chase all three. | A miss changes the next lane. Cards already caught stay counted. |
| Last Tram | Jump as the conductor passes overhead. Each rider hands over a card. | The tram returns. The first rider's handoff stays valid. |
| Sorting Office | Read a number and a shortening bar. Stamp the destination to reverse the drop or take the stairs. | A hit holds that rider for 1.6 seconds. A partner can stamp the same crate to release them early. |
| Bananalator 336 | Stand at the indicated clutch and fire while the parcel crosses the brackets. Its signature comes off and the board runs back to the lift. | A missed board recirculates. Simultaneous presses still release a single board. Both players can contribute with or without the stamp. |
| Orbital Lift | Read the opposing motion of adjacent decks, then jump. | A rising net catches stragglers. The exit waits for both riders. |
| King's Deck | Fire near the three bolts. Each releases two crooked letters. | The deck remains walkable. When the last bolt comes free, look under the tree before riding up the sign. |
| Home Flight | Pilot a pod through three gates carrying your seat number. | Thrust raises the pod. Brake cuts thrust. Only a successful crossing advances that pilot's target. |

The [tutorial design discussion in Game Developer](https://www.gamedeveloper.com/design/tutorialization) informed the order of the safe introduction and the later reversal. The risky assumption is that players remember the stamp after two intervening rooms. If they reach for the jump button but never fire in the office, try shortening that gap before adding another hint.

## Tuning the jump

In [the simulation](../game/scripts/modes/last_post.gd), positive height points up. At a fixed step of 1/60 second, velocity loses 1,250/60 pixels per second **before** each movement. After `n` ticks the height gained in pixels is

```text
h(n) = n v / 60 - 1250 n (n + 1) / 7200
```

At a launch speed of 525 the peak is about 106 pixels. At 755 it is about 222. The steps are 82 pixels apart. A normal jump clears one rise, a spring clears two, and neither can skip all three from the floor. At 315 pixels per second a normal jump from the first crate can reach the second. The actual landing check requires a descending crossing inside the deck width. The 130 ms jump buffer and 100 ms edge allowance help with timing. A spring still requires the marked crate under the wheels at launch.

The sorting cycle lasts 3.2 seconds. The warning starts immediately, cargo falls at 1.55 seconds and the stamp is sampled at 2.2 seconds. Sending it back avoids the hold but costs the spring on the other crate. The [drawing code](../game/scripts/modes/post_view.gd) uses the same target, timer and deck positions as the simulation. Numbers, arrows and a draining bar carry the decision with audio muted. The numbers on the flight gates also distinguish pilots without relying on hue.

## The wrong way through 336

The clutch is 148 pixels wide and the forward belt travels at 225 pixels per second. That gives about **658 ms** to fire after arriving at the correct station. The belt waits 900 ms before feeding each box. The next clutch lights after the previous board reaches the lift, giving a pair a reason to split up. The same rider can do all three.

The King signs the same misdirected box again after a miss. No board disappears. The test deliberately fails the first window and uses both fire buttons together on the last one. It requires exactly three boards, three credits and one recirculation. An early shot and an off-station shot both give a visible explanation.

## Controls and evidence

[Microsoft's Xbox Accessibility Guideline 107](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/107) recommends reflecting remapped input in the instructions and offering alternatives to sustained presses. The settings keep separate hover preferences for the two seats. The controller button layout is shared. Menu, reassignment and camp controls stay predictable. Keyboard capture uses the logical key shown by Godot. [Godot's InputEventKey reference](https://docs.godotengine.org/en/stable/classes/class_inputeventkey.html) explains how key labels and physical positions differ. Try a second layout and a shared keyboard with limited rollover during the device pass.

[The input test](../scripts/verify_post.gd) reads the room and sends movement, jump and fire through the game. It takes the stairs solo. In co-op it deliberately leaves one rider below the lift, misses the first drop, frees the partner and redirects the next parcel. It checks pause, simulated disconnect, keyboard recovery, retry, return to Arcade and unchanged progress. The test knows exactly where to stand. Its time says little about a new player's first attempt.

**Decision before expanding the campaign.** Watch a pair without explaining the second use of the stamp. Can they make a deliberate reversal, explain what they gave up and decide to leave a spring for a teammate? Compare a second run using only the stairs. If one person always makes every decision, change the handoff before adding more tools. If someone cannot tell where Fig is waiting, adjust the final sightline before adding dialogue. Record observations with consent using the [playtest plan](PLAYTESTING.md#field-trials).
