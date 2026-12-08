# WHEN APES ATTACK (2026+ Edition) — Game Design & Feel Bible

This document captures the design principles turning a rough 1-week July 2000 camp wave shooter into a tight, replayable, genuinely exhilarating 2026+ 2D action platformer & run-and-gun.

---

## 1. Core Design Pillars

### Pillar 1: "Wheelchair-Fu" — Make the Absurd Premise the Best Mechanic
Rather than treating Frodo's wheelchair as a static sprite box, every movement verb celebrates being **a rocket-powered maniac on wheels**:
- **Momentum + Brake (`S` / `B`):** Rolling carries smooth inertia; holding Brake on the floor anchors your tires against weapon recoil.
- **Coyote Time (120ms) & Jump Buffering (120ms):** Platforming feels snappy and forgiving (inspired by *Celeste*).
- **Jetpack Hover + Aerial Kill-Refuel (`Hold Space` / `A`):** Jetpack fuel drains steadily in the air, recharges rapidly on the ground, and **every mid-air kill immediately refunds 30% fuel** — creating an addictive *Ultrakill / Downwell* sky-juggling flow state.
- **Wheelie Dash (`Shift` / `LB` / `LT`):** Grants brief invulnerability frames (i-frames), pops Frodo into a tilted wheelie with cyan afterimages, and **rams monkeys for 36 damage + heavy launch** (healing +10 HP with *Vampiric Spokes*).
- **Recoil as Mobility:** Downward Shotgun blasts rocket-jump Frodo higher; Minigun recoil skates him backward while mowing down pursuing swarms.

### Pillar 2: High-Feedback Arcade Juice (Without Visual Mud)
Inspired by *Metal Slug*, *Broforce*, *Pizza Tower*, and *Nuclear Throne*:
- **Hitstop (30–90ms micro-freeze):** Triggered on Wheelie Rams, Banana Parries, Bananalator Core blasts, and Boss phase breaks — never on weak chips so combat never feels sluggish.
- **Damped Trauma Camera Shake:** Squared trauma falloff (`trauma² * 18px`) scaled by the user's **Screen Shake Intensity** QoL slider (0%–100%).
- **Readable MS-Paint-Punk Silhouettes:** Original hand-drawn thick black outlines are preserved in `hit_flash.gdshader`, so even palette-tinted Cyber Apes and Bomber Apes pop cleanly against busy 2000 backgrounds.
- **Banana Parrying:** Shooting an enemy's thrown spinning banana mid-air reverses it into a cyan high-speed projectile that blasts apes for 45 damage and awards `+75 BANANA PARRY!`.

### Pillar 3: Risk-Reward Escalation & Replayability
- **Style & Combo Meter (`D → C → B → A → S → APE-SHIT!`):** Decays after 3.6s without a kill; ramps score multiplier up to `4.0×` and subtly boosts music tempo at `10+` combo.
- **Bananalator Scrap Shop (Light Roguelite Progression):** Enemies drop Golden Bananas; between acts Frodo spends them on 8 distinct wheelchair/weapon mutations (*Twin Jet-Boosters, Explosive Green Brains, Ricochet Rounds, Turbo Wheelchair Tires, Vampiric Spokes, Overclocked Arsenal, Titanium Chassis, Orbital Wheel-Slam*).
- **Two Distinct Ways to Play:**
  - **2026+ Deluxe Mode:** Full 5-act campaign, Stage Select, Endless Horde, Upgrades, Twin-Stick/Mouse 360° aiming, Haptics, and Deluxe Audio.
  - **2000 Camp Museum Mode:** 100% faithful 640×480 / 20 FPS Windows 98 recreation of `Frodo.exe` — crash-proofed, controller-playable, and strictly locked to the original July 2000 WAVs.

---

## 2. Modern 2026+ Controller & Ergonomics Spec

| Action | Keyboard + Mouse | Modern Gamepad (Xbox / PS / Steam Deck) |
| :--- | :--- | :--- |
| **Move** | `A` / `D` | Left Stick or D-Pad |
| **Jump / Hold Jetpack** | `Space` or `W` | `A` (Cross) |
| **Wheelie Dash / Ram** | `Shift` | `LB` (L1) or `LT` (L2) |
| **Brake / Air-Slam** | `S` | `B` (Circle) |
| **Aim** | Mouse Cursor (360°) or Arrow Keys (8-way) | Right Stick (360°) |
| **Fire** | Left Mouse or Arrow Keys | `RT` (R2) or Right Stick Tilt |
| **Switch Weapons** | `1`–`4` or Mouse Wheel | `RB` (R1) / `Y` (Next), `X` (Prev) |
| **Pause** | `P` or `Esc` | `Start` (Menu/Options) |
| **Fullscreen** | `F11` or `Alt+Enter` | Settings Menu |

### Controller Polish Checklist
- **Haptic Rumble (`Input.start_joy_vibration`):** Tuned weak/strong motor pulses per weapon, dash ram, damage taken, and Boss ground slams (toggleable in Settings).
- **Gentle Aim Assist (Optional QoL):** When aiming with Right Stick or 8-way Arrows, softly bends shots within ±11° toward nearby enemies or airborne bananas so gamepad play feels just as lethal as mouse aim.
- **Full Focus Navigation:** Every menu, Stage Select, Scrap Shop card, Settings row, and Pause overlay auto-focuses for seamless zero-mouse navigation.

---

## 3. Quality-of-Life (QoL) Features for 2026+
- **Persistent Settings & Stats (`user://when_apes_attack_save.cfg`):** High score, best combo, master/SFX/music volumes, screen shake slider (0–100%), hitstop toggle, rumble toggle, aim assist toggle, CRT scanline toggle, audio pack selector (`2026+ Deluxe` vs `2000 Original Mic`), fullscreen toggle.
- **Dynamic Control Hints:** Automatically switches on-screen hints between Keyboard/Mouse and Gamepad based on the last input device used.
- **Crash-Free 2000 OG Preservation:** Keeps every beloved July 2000 quirk (20 FPS tick, constant muzzle flash, first-jump height bug, supersonic level-up monkeys, strict bullet boxes, one-sided hurtbox) while eliminating the `Bullets[3]` out-of-bounds crash and making Controls/Credits screens skippable on click or button press.

---

## 4. Future Expansion Roadmap (Post-v1.0)
- **Local 2-Player Co-Op:** Player 2 joins as *Jet-Skate Brennen* or *Cyber-Chair Raj* with split weapon pickups.
- **Mid-Bosses per Act:** Giant Palm-Cannon Gorilla (Act 1), Mecha-Chimp Hover-Tank (Act 3), Full Animated Bananalator 336 Boss (Act 4).
- **Destructible Cover & Environmental Traps:** Collapsing palm bridges, Future City laser gates, Banana Vat acid spills.
- **Steam / itch.io Release:** Godot 4 export presets for Windows `.exe` + Steam Deck Linux + HTML5 demo.
