# Planet Simia-9 | Current campaign lore

The camp archive documents a jungle game and cut drawings. The pilot's backstory, planet name, potassium economy, missions, boss names and orbital elevator are modern interpretations. The [courier adventure](GAME_DESIGN_2026.md) proposes the next version. The three-parcel relay is playable now.

> **High Concept:** You crash-land on an alien monkey planet in a jetpack-powered wheelchair, armed with four escalating firearms, and must fight your way through the jungle, deep forest, neon ape metropolis, the dreaded Banana Plant, and the Orbital Banana Elevator to overthrow **King Bananalator** and steal a starship home.

---

## 1. The Protagonist: FRODO
- **Who He Is:** Test pilot & deep-space salvage courier **Frodo** (codename *Project Frodo* — zero relation to any hobbit, though he's tired of people asking).
- **The Wheelchair (MK-IV "Jumper" Hover-Chair):** After a low-orbit freighter mishap left him needing wheels, Frodo bolted twin micro-thrusters onto the backrest (`pistolfront.bmp`), reinforced the spoked tires with titanium hubs, and mounted a joystick throttle on the armrest.
- **Why He Can Jump:** The chair's pneumatic shock-pistons launch him off the ground; holding throttle fires the backpack jet-thrusters. Firing heavy recoil weapons downward (like the Shotgun) doubles as an emergency rocket boost.
- **Signature Expression:** Unhinged wide grin while firing a handgun one-handed at extraterrestrial primates.

---

## 2. The Setting: PLANET SIMIA-9 (The Alien Monkey Planet)
From orbit, Simia-9 looks like a lush green-and-yellow marble. On the surface, it is an absurd civilization run entirely by hyper-intelligent, extraordinarily hostile extraterrestrial apes whose entire economy revolves around **bio-engineered high-energy bananas**.

### Alien Biology (Explaining the 2000 Sprite Art!)
- **Why Neon-Green Brains? (`mdeath.bmp`):** Simia-9 apes don't run on blood — their skulls are pressurized with **Radioactive Potassium Plasma** (bright MS-Paint neon green). When shot, the cranial pressure pops out the back of their heads with a dramatic tongue-out grimace.
- **Why Ghostly Blue Flames? (`mdeath.bmp`):** Upon defeat, an ape's molecular beacon triggers an instant **blue plasma cremation**, leaving behind only Golden Bananas and scorched air.

---

## 3. The 6-Act Journey Across Planet Simia-9
The campaign uses the original and cut art. The table describes story intent. Act 5 currently scrolls sideways and the escape currently plays as a cutscene.

| Act | Biome | Source 2000 Art | Lore & Setpieces |
| :--- | :--- | :--- | :--- |
| **Act 1** | **Crash Site: Monkey Jungle** | `frodo/data/BackRounds/background.bmp` | Frodo's escape pod slams into the turquoise-sky jungle beside a banana waterfall. After clearing the opening Crash-Site Plasma Vent and Banana-Shock Barrier, Runner Apes, Banana Bombers, and the **Palm-Cannon Silverback** mid-boss swarm immediately. |
| **Act 2** | **The Deep Alien Forest** | `GAME BACKROUND/Sent/Forest bkrnd.bmp` (`3200×480`) | Towering alien timber canopy where Frodo tracks down a supply drop containing **Nick's Ape-Shredder Shotgun**. Cyber Ape scouts and the **Vine-Stalker Mecha-Chimp** guard the canopy. |
| **Act 3** | **Neo-Simian Future City** | `GAME BACKROUND/Sent/FutureBackround.bmp` (`3200×480`) | Turns out the apes built a lurid primary-color sci-fi metropolis! Armored Cyber Apes and the **Cyber-Ape Hover-Tank** patrol geometric domes and zigzag spires while Frodo hijacks the **300-Round Bananagun Minigun**. |
| **Act 4** | **Outside & Inside the Banana Plant** | `Bannaplant OutsideBOSS.bmp` + `InsideBP.bmp` (`3200×480`) | At the perimeter sits a mysterious, crooked hand-painted warning sign: **"DOG POOP MAKES ME CRY"** (nobody knows which ape painted it; shooting it triggers a hidden bounty). Inside the factory, conveyor belts haul radioactive potassium into the **Bananalator 336** bio-reactor. Frodo claims the **999-Volt Rail Lasergun**, blows the Bananalator's 3 Power Cores, survives **Bananalator 336 Overdrive**, and breaches the **BOSS** door. |
| **Act 5** | **Orbital Banana Elevator** | `GAME BACKROUND/Sent/FutureBackround.bmp` (Bonus Low-Gravity Ascent) | Stepping past the Banana Plant's **BOSS** door launches Frodo into a reduced-gravity (`0.72×`) vertical neon orbital shaft linking the factory floor to orbit. Opposing conveyors, high catwalks, and the **Orbital Elevator Warden** mid-boss test jetpack-hover mastery before the orbital airlock opens. |
| **Act 6 (Final Act)** | **Space Banana Citadel** | `GAME BACKROUND/Sent/BossBkrnd.bmp` (`1280×480`) | Beyond the orbital airlock lies an asteroid deck with **low gravity (`0.62×`)**, a lone ceremonial space-tree, a yellow pyramid hangar, and red-and-blue caution decking. Here waits 3-phase **KING BANANALATOR** (`title.bmp` / `pause.bmp` flexing & roaring ape). Defeating him clears the hangar so Frodo can steal a starship home. |

---

## 4. The Arsenal (Canonized from Nick Seal's July 2000 `weapons.cpp`)
1. **`[1]` PISTOL "THE 101"** — *Original stats: Attack 5, Ammo 101.* Frodo's trusty sidearm. Infinite reserve, surgical accuracy, capable of parrying thrown explosive bananas straight back into ape faces.
2. **`[2]` APE-SHREDDER SHOTGUN** — *Original stats: Attack 10, Ammo 50.* Six-pellet blast that turns leaping monkeys into airborne ragdolls and doubles as a mid-air downward rocket-jump thruster.
3. **`[3]` BANANAGUN MINIGUN** — *Original stats: Attack 4, Ammo 300.* Blistering rotary cannon. Because Frodo is on wheels, firing without braking pushes him backward — turning recoil into a high-speed kiting tool.
4. **`[4]` 999-VOLT RAIL LASERGUN** — *Original stats: Attack 6, Ammo 999.* Experimental Simian-9 reactor beam that slices clean through entire columns of Cyber Apes.

---

## 5. Meta-Lore & Secrets (The July 2000 DigiPen Crew)
- **The Founding Architects (July 21–28, 2000):** Andrew Piper (Lead Programmer), Brennen Jones (Programmer), Nick Seal (Menu Art & Weapons Designer), Raj Foro (Frodo & Backgrounds), Russ Malloy (Monkey Art), and Alistar L. B. Patrick (Game Tester).
- **The Legend of `"ANDREW DID NOTHING"`:** Found hidden as an alternate `background.bmp` in the root folder of the 2000 backup — a glorious starfield graffiti roast of the guy whose name is literally on every compiled `.cpp` file. Typing `andrew` on the modern title or in the campaign invokes the prank screen and grants **Andrew Mode** (full arsenal + max ammo + bonus bananas).
- **The Lost `healthup.wav`:** Recorded in July 2000 and loaded into memory in `init.cpp`, yet never triggered once in the shipped camp executable. Restored in 2026+ whenever Frodo grabs a Medkit or repairs his wheelchair in the Scrap Shop!
