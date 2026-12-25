# July 2000 DigiPen camp archive

The [source, project, recordings, bitmap art and both executables](../archive-2000/) are the historical record. Original Mode is a [Godot recreation](../game/scripts/modes/classic_museum.gd). Preserve the experience of playing the camp game. Keep the modern campaign, cut content and its new story outside that mode.

At v0.4.0 the 35 tracked archive files have Git tree ID `c00d885110d4ccd31bf84f8d796ab8f6d6be4156`. Both copies of Frodo.exe have SHA-256 `77b9dc89e66ae07d408ed2a421e32c0530b350eb5c421f91cfef0b2a8e7d697b`. The four WAV files in the game match their archived files byte for byte. A match confirms preservation of these copies. It cannot prove identical runtime behavior.

---

## 1. Binary & Build Forensics (`archive-2000/frodo/Frodo.exe`)
- **Exact Compile Timestamp (PE Header):** Friday, **July 28, 2000 at 10:40:30 AM PDT** (likely final-day camp demo morning).
- **Compiler & Environment:** Microsoft Visual C++ 6.0 (VC98), Windows 98 (`C:\WINDOWS\Desktop\frodo\Debug\Frodo.pdb`).
- **Build Type:** Debug build (`frodo/Frodo.exe` and `frodo/Debug/Frodo.exe` are byte-for-byte identical, MD5 `D485518AAC35B46B9B948E31C88084D5`).
- **Engine:** DigiPen's `"DP Game Workshop"` static library (`GameWorkshop.h` / `GameWorkshop.lib`), wrapping pure Win32 `GDI32.dll`, `user32.dll`, `KERNEL32.dll`, and `WINMM.dll` (`BitBlt`, `LoadImageA`, `PlaySoundA`).
- The game logic is available in the archived C++ files. The DigiPen workshop library is an external dependency. A clean historical rebuild and frame-by-frame equivalence remain unverified.

---

## 2. Notable Quirks Preserved in Our 2000 Camp Museum Mode
1. **20 FPS Busy-Wait Loop (`init.cpp:199-208`):** `Wait(50)` spun `GetTickCount()` in a tight loop. `DrawCredits` and `DrawControls` used `Wait(5000)` freezing input for 5 seconds. *(In Museum Mode we preserve the 20 FPS tick cadence while letting the user skip Credits/Controls cleanly and never pinning CPU at 100%.)*
2. **Hero Animation Snap-Right Bug (`hero.cpp:40-45`):** `Frodo_SP.curFrame++` ran every frame (constant muzzle flashes!), and facing-left frames (`3→4→5`) reset to `0` (right!) upon reaching `6`.
3. **First Jump Higher Than Subsequent Jumps (`hero.cpp:143-156`):** `Jump++` executed *after* resetting `Jump = 0`, so jump #1 ran `0..5` (6 rise frames) while every jump after started at `1` (5 rise frames).
4. **Bullet Tunneling & Multi-Key Overflow (`hero.cpp:84-135`, `collision.cpp:78-84`):** Bullets flew 50px/tick with a strict-interior hitbox check (`Bullets.left > Monkey.left && Bullets.right < Monkey.right`). Pressing 2+ arrow keys on the exact same frame when `FireRate == 0` could walk `BulletCount` past `Bullets[3]` (memory corruption!). *(Fixed safely in Museum Mode by clamping `BulletCount % 3`.)*
5. **One-Sided Player Hurtbox (`collision.cpp:110-111`):** Monkeys only damaged Frodo when overlapping `Frodo_SP.box.left`.
6. **Right-Facing DeadMonkey Off-By-One (`collision.cpp:90`):** Started right-facing deaths at frame `7` instead of `6` (skipping the first right-facing frame).
7. **Supersonic Late-Game Monkeys (`init.cpp:225-236`):** Each level added `+10` px/tick to every monkey's speed, reaching 800 px/sec by Level 4.
8. **Unused `healthup.wav` (`init.cpp:95`):** Loaded into `soundID[3]` at startup, never played anywhere in the 2000 codebase.

---

## 3. Camp material adapted for the modern game
- **`archive-2000/weapons.cpp` (Nick Seal, July 21–24, 2000):** Four weapons (`Pistol`, `Shotgun`, `Minigun`, `Lasergun`) bound to keys `1`–`4`, with an ASCII smiley face & `NS` in the banner. Never added to `Frodo.dsp`.
- **`archive-2000/GAME BACKROUND/Sent/`:** Five cut background drawings (`Forest bkrnd.bmp`, `FutureBackround.bmp`, `InsideBP.bmp` with **Bananalator 336** & **BOSS** door, `Bannaplant OutsideBOSS.bmp` with **"DOG POOP MAKES ME CRY"**, and `BossBkrnd.bmp`).
- **`archive-2000/background.bmp`:** Hidden starfield prank image reading **"ANDREW DID NOTHING"**.

## 4. Preservation checklist

[Issue #9](https://github.com/blisspixel/when-apes-attack/issues/9) tracks the remaining review. A wave shooter has no final chapter. A full working loop means entering the menu, starting, moving, shooting, gaining a level, losing all lives, seeing Game Over, starting again and returning to the modern title.

- **Keep** the 640 × 480 playfield, 50 ms simulation step, original title, controls, credits and pause art, wave rules, narrow hit checks, uneven jump and the three sounds the camp code actually triggers.
- **Allow** controller input alongside the original controls, safe multi-key handling, skippable waits, pause without busy waiting, a clean exit and replay after Game Over. The wrapper may explain controls outside the playfield.
- **Keep out** modern music, score multipliers, extra equipment, jetpack physics, the Andrew overlay and any writes to campaign state. Preserve all four recordings. Only the modern game plays the unused health cue.
- **Verify** with [the original input test](../scripts/verify_original.gd), the chapter and fresh-process save checks, then a side-by-side visual and audio review. Test default and existing saves, both controller and keyboard, pause, held keys, simultaneous arrows, death during a burst and two complete sessions in a row.

### Known comparison points

| Source observation | Current recreation and decision |
| --- | --- |
| [hero.cpp](../archive-2000/frodo/hero.cpp) draws the hero before incrementing the animation and bullets before moving them. [enemies.cpp](../archive-2000/frodo/enemies.cpp) also draws before advancing counters. | Godot draws after the simulation step. Compare the first visible frame, death and bullet origin against reference footage. Check the 91/90-pixel source heights versus 92/91-pixel sheet strides before recutting anything. |
| [collision.cpp](../archive-2000/frodo/collision.cpp) can process multiple overlapping apes on a damage tick. | A controlled two-ape overlap in the recreation costs ten health once. The hit delay goes from one to two on the next step. This deliberate difference prevents stacked damage and stays covered by the Original test. |
| The original Game Over waits 1.5 seconds and terminates. | Godot shows it for 1.8 seconds and returns to the camp menu. In 0.18.0 the fatal `_lives <= 0` tick returns immediately before dead-monkey animation and level-up checks (matching `collision.cpp:124-131`). Keep replay convenient. |
| [init.cpp](../archive-2000/frodo/init.cpp) tests equality with the kill threshold. | Confirmed with two bullets hitting distinct targets in one 50 ms step. At nine kills the next count was eleven and the level stayed at one. In 0.8.0 the recreation advances on reaching or passing the threshold. The original speed increase and next quota remain intact. The archive is unchanged. |

`scripts/test_invariants.py` cryptographically enforces the `archive-2000/` Git tree hash (`c00d885110d4ccd31bf84f8d796ab8f6d6be4156`), both `Frodo.exe` SHA-256 digests, and byte-for-byte identity of the four preserved WAVs in `game/assets/sfx/`.

Capture observations separately from proposed fixes. The binary remains outside exported builds.
