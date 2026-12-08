# July 2000 DigiPen Camp Archive — Forensic Analysis

This document records everything preserved in `archive-2000/` from the July 2000 DigiPen Summer Computer Camp build of **Project Frodo / When Apes Attack**.

---

## 1. Binary & Build Forensics (`archive-2000/frodo/Frodo.exe`)
- **Exact Compile Timestamp (PE Header):** Friday, **July 28, 2000 at 10:40:30 AM PDT** (likely final-day camp demo morning).
- **Compiler & Environment:** Microsoft Visual C++ 6.0 (VC98), Windows 98 (`C:\WINDOWS\Desktop\frodo\Debug\Frodo.pdb`).
- **Build Type:** Debug build (`frodo/Frodo.exe` and `frodo/Debug/Frodo.exe` are byte-for-byte identical, MD5 `D485518AAC35B46B9B948E31C88084D5`).
- **Engine:** DigiPen's `"DP Game Workshop"` static library (`GameWorkshop.h` / `GameWorkshop.lib`), wrapping pure Win32 `GDI32.dll`, `user32.dll`, `KERNEL32.dll`, and `WINMM.dll` (`BitBlt`, `LoadImageA`, `PlaySoundA`).
- **Source Completeness:** Cross-checking strings in `Frodo.exe` confirms 100% of game logic is present in the 6 compiled source files (`main.h`, `main.cpp`, `init.cpp`, `hero.cpp`, `enemies.cpp`, `collision.cpp`).

---

## 2. Notable Quirks Preserved in Our 2000 Camp Museum Mode
1. **20 FPS Busy-Wait Loop (`init.cpp:199-208`):** `Wait(50)` spun `GetTickCount()` in a tight loop; `DrawCredits` and `DrawControls` used `Wait(5000)` freezing input for 5 seconds. *(In Museum Mode we preserve the 20 FPS tick cadence while letting the user skip Credits/Controls cleanly and never pinning CPU at 100%.)*
2. **Hero Animation Snap-Right Bug (`hero.cpp:40-45`):** `Frodo_SP.curFrame++` ran every frame (constant muzzle flashes!), and facing-left frames (`3→4→5`) reset to `0` (right!) upon reaching `6`.
3. **First Jump Higher Than Subsequent Jumps (`hero.cpp:143-156`):** `Jump++` executed *after* resetting `Jump = 0`, so jump #1 ran `0..5` (6 rise frames) while every jump after started at `1` (5 rise frames).
4. **Bullet Tunneling & Multi-Key Overflow (`hero.cpp:84-135`, `collision.cpp:78-84`):** Bullets flew 50px/tick with a strict-interior hitbox check (`Bullets.left > Monkey.left && Bullets.right < Monkey.right`). Pressing 2+ arrow keys on the exact same frame when `FireRate == 0` could walk `BulletCount` past `Bullets[3]` (memory corruption!). *(Fixed safely in Museum Mode by clamping `BulletCount % 3`.)*
5. **One-Sided Player Hurtbox (`collision.cpp:110-111`):** Monkeys only damaged Frodo when overlapping `Frodo_SP.box.left`.
6. **Right-Facing DeadMonkey Off-By-One (`collision.cpp:90`):** Started right-facing deaths at frame `7` instead of `6` (skipping the first right-facing frame).
7. **Supersonic Late-Game Monkeys (`init.cpp:225-236`):** Each level added `+10` px/tick to every monkey's speed, reaching 800 px/sec by Level 4.
8. **Unused `healthup.wav` (`init.cpp:95`):** Loaded into `soundID[3]` at startup, never played anywhere in the 2000 codebase.

---

## 3. Unshipped Content Restored in 2026+
- **`archive-2000/weapons.cpp` (Nick Seal, July 21–24, 2000):** Four weapons (`Pistol`, `Shotgun`, `Minigun`, `Lasergun`) bound to keys `1`–`4`, with an ASCII smiley face & `NS` in the banner. Never added to `Frodo.dsp`.
- **`archive-2000/GAME BACKROUND/Sent/`:** Five cut scrolling backgrounds (`Forest bkrnd.bmp`, `FutureBackround.bmp`, `InsideBP.bmp` with **Bananalator 336** & **BOSS** door, `Bannaplant OutsideBOSS.bmp` with **"DOG POOP MAKES ME CRY"**, and `BossBkrnd.bmp`).
- **`archive-2000/background.bmp`:** Hidden starfield prank image reading **"ANDREW DID NOTHING"**.
