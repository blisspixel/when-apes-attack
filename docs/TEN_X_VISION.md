# When Apes Attack | 10x Design Vision & Elevation Research

**At its core, *When Apes Attack* is a two-timescale courier sport inside a retro chaos shell:** a loving 20 Hz preservation of the July 2000 DigiPen camp survival shooter on one button, and a 60 Hz jet-wheelchair postal heist across Planet Simia-9 where enemies' own weapons double as kinetic fuel, power switches, and movement tech.

Where ordinary platformers treat shooting as damage-per-second and movement as commuting between arenas, the 10x identity comes from uniting every piece around one physical verb: **redirecting energy**.

```
Incoming Banana / Hazard
   ├── Hit with Shot / 999-Volt Rail ──▶ Parries threat or charges a Crown Socket (moves world state)
   ├── Wheelie through stun / gap    ──▶ Steals ignition rings, rear plugs & speed lines
   └── Skim at range (Close Call)    ──▶ Refuels jetpack so vertical & aerial routes stay alive
```

See the [roadmap](ROADMAP.md) for committed build waves, [game direction](GAME_DESIGN_2026.md) for the six-act script, and [playtesting](PLAYTESTING.md) for verified vs. unverified claims.

---

## Six Pillars to Elevate the Game 10x

| Pillar | What already exists (`0.13.0`) | What 10x headroom looks like | Linked evidence / open issue |
| --- | --- | --- | --- |
| **1. Kinetic Courier Acts** | Overhead Crown Power Sockets (`0.13.0`) in Acts 1–5 charge from deflected bananas or the 999-Volt Rail to refuel both chairs, surge factory conveyors (`1.45x`), and accelerate act progression alongside Act 2 parachute cargo, Act 3 skyline tram drops, and Act 5 shaft floors. | Replace kill quotas in Campaign Acts 1–5 with mobile depot/tram/reverse-factory room objectives from [#12](https://github.com/blisspixel/when-apes-attack/issues/12) and [#13](https://github.com/blisspixel/when-apes-attack/issues/13), keeping horde survival in Endless Horde. | [#10](https://github.com/blisspixel/when-apes-attack/issues/10), [#12](https://github.com/blisspixel/when-apes-attack/issues/12), [#13](https://github.com/blisspixel/when-apes-attack/issues/13) |
| **2. Tactile Chair & Weapon Synergy** | Variable jump cut, apex hang-time band, `0.10 s` dash buffer, wheelie-rim recharge arc, low-fuel thruster sputters, brake tire chirps (`0.11.0`–`0.13.0`), **Wheelie Parry** (`+100` melee deflection + socket banking + fuel/+cooldown refund), smart priority Aim Assist (`banana > enemy > Rail socket`, skipping signs/terminals), smooth solo look-ahead, and Canopy Rally **Perfect Boost-Start** (`0.15.0`); Ape-Shredder down-blast jumps and Bananagun reverse kiting. | Give every act one signature interaction for `101`, `50`, `300`, `999` and one courier tool (`Postmark Punch`, [#18](https://github.com/blisspixel/when-apes-attack/issues/18)) where traversal beats standing still. | [#12](https://github.com/blisspixel/when-apes-attack/issues/12), [#18](https://github.com/blisspixel/when-apes-attack/issues/18) |
| **3. Couch Co-Op That Rewards Partners** | Strict per-seat input ownership, cross-seat pause labels, disconnect reclaim (`#5`), smart full-HP to partner Team Heal medkit sharing (`0.12.0`), proximity revives (`1.4 s`), and Power Steal shared credits (`0.11.0`). | Track visible shared assist roles (socket charges, ring steals, revives, Team Heals) and keep both riders equally framed on multi-height climbs without camera whipsaw. | [#11](https://github.com/blisspixel/when-apes-attack/issues/11), [#10](https://github.com/blisspixel/when-apes-attack/issues/10) |
| **4. Readable Muted Combat & Foley** | Bomber throw windups, Cyber Ape rear-plug cues, mid-boss `SALVO_WARNING` glows, King leap ground brackets & phase notches (`66%`/`33%`), cracked barrel sparks, `"AUDIO MUTED"` badge, plus offline `"reply"`, `"chirp"`, and `"sputter"` cues (`0.12.0`–`0.13.0`). | Compare optional generated SFX/voice cues against the procedural baseline in [#1](https://github.com/blisspixel/when-apes-attack/issues/1) and verify mute/low-vision legibility with players on small screens. | [#1](https://github.com/blisspixel/when-apes-attack/issues/1), [#16](https://github.com/blisspixel/when-apes-attack/issues/16) |
| **5. Replayable Skill & Honest Diagnostics** | Scrap Shop Act Receipt (`0.13.0`), Playtest Note exporter & Pad Diagnostics (`0.14.0`), **Endless Horde 2× Overclock** & **Time Trial** split receipts (`0.16.0`), **one-click `playtest.yml` feedback flow** + `tally_playtests.py` (`0.17.0`), plus **live Hover Mode preview** in Pad Diagnostics, **Benchmark 60 Hz verdict** in Playtest Notes, and compact `640×360` + PNG gallery audits (`0.18.0`). | Collect uncoached field receipts from desktop & browser playtesters and compare Horde Overclock & Cup rematch pull. | [#14](https://github.com/blisspixel/when-apes-attack/issues/14), [#22](https://github.com/blisspixel/when-apes-attack/issues/22), [#23](https://github.com/blisspixel/when-apes-attack/issues/23), [#24](https://github.com/blisspixel/when-apes-attack/issues/24), [#29](https://github.com/blisspixel/when-apes-attack/issues/29) |
| **6. Cross-Platform Polish & Preservation** | 35-file `archive-2000/` preserved untouched & cryptographically locked (`test_invariants.py`); Original Mode isolated cleanly (`#9`); symlink-safe saves & atomic `.tmp` cleanup across saves, Lookout, and ghosts (`0.19.0`); Linux x86_64/ARM64, Windows, macOS, and **single-threaded Web** builds verified on CI (`SHA256SUMS`); **byte-reproducible archives** (`unique_id=1`, `SOURCE_DATE_EPOCH`) with **`actions/attest@v4`** provenance. | Complete physical controller swaps, fullscreen shortcuts (`Alt+Enter` / `F11`), compact-viewport visual screenshot diffing, hardware webcam checks ([Lookout 3D #21](https://github.com/blisspixel/when-apes-attack/issues/21)), and decide on optional Pages hosting. | [#9](https://github.com/blisspixel/when-apes-attack/issues/9), [#11](https://github.com/blisspixel/when-apes-attack/issues/11), [#20](https://github.com/blisspixel/when-apes-attack/issues/20), [#21](https://github.com/blisspixel/when-apes-attack/issues/21), [#28](https://github.com/blisspixel/when-apes-attack/issues/28), [#30](https://github.com/blisspixel/when-apes-attack/issues/30) |

---

## Decision Filters Before Expanding Scope

1. **Preserve the core split:** Never leak modern saves, upgrades, or music into [July 2000 Original Mode](ARCHIVE_2000_ANALYSIS.md). Keep `archive-2000/` byte-identical.
2. **Test before scaling:** Every campaign-bound mechanic (belt power toggling, truck chases, Postmark Punch, shop undo, Crown Sockets) earns full art only after passing single-screen sandbox and uncoached pair comparisons.
3. **Never confuse synthetic CI with human fun:** Headless Playwright/Godot suites (`playthrough.py`, `verify_combat.gd`, `verify_tenx.gd`, `test_invariants.py`) prove determinism, input isolation, reachability, and crash safety; players still decide clarity, pacing, and delight.
