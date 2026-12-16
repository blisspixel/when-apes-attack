# Playthroughs and release checks

Run from the repository root with Python 3.11+ and Godot 4.7.2. No network or account is needed once the engine is installed.

```sh
python scripts/playthrough.py --godot godot
python -m unittest scripts.test_playthrough
```

On Windows use the full path to the Godot console executable or `--godot godot_console` if it is on PATH. Supply `--out builds/review-01` to select an empty destination. A nonempty destination is rejected. The default creates its own directory under `builds/`.

The runner imports a temporary project, redirects the user profile, gives each test a scratch save, runs at 60 fixed frames per second and removes the temporary project. Only chapter and reopen share a save. A missing marker, engine error, timeout or invalid receipt fails the run. Inspect `report.json`, the per-suite logs, `chapter/chapter_replay.json` and `reentry_receipt.json`. The command outputs a nonzero status on failure.

## What the 0.5.0 checks do

| Run | Checks | Evidence and limits |
| --- | ---: | --- |
| Smoke | Separate | Starts all six acts and exercises the boss, local co-op, secret and camp scene. No later-act completion claim. |
| Original | 27 | Titles, inputs, early level progression, death, restart and isolation. Source comparison still matters. |
| Silverback | 8 | A controlled encounter with a real return and second rider's wheelie. Also tests timeout and normal damage. |
| Chapter | 18 | A failed gate attempt, actual Act 1 progression, shop, save and Original visit. Captures the input sequence. |
| Reopen | 7 | A separate process checks the save, Continue focus, unlocked stages and Original isolation. |
| Co-op | 38 | Both controller seats, an unrelated pad, pause, replacement, one-pad choice and keyboard. |
| Special Delivery | 38 | Two routes, power, assisted delivery, credit, a spill, retry and reconnection. |
| Last Tree Cup | 34 | A full solo win with a lob, drive and hover. Two-pad rally and controlled landings for scoring, rebound and rematch. |
| Re-Entry | 26 | Two complete descents, brake, steering, hops, time, retry and unchanged save. |

There are **196 assertions** in the source run. Native packages run the smoke check and the last six suites, **161 assertions**, plus missing-data and archive checks. These are counts of checks. Code coverage is a separate measurement. A local trace on a temporary copy recorded 1,295 of 1,345 statement lines across the eight new Arcade scripts (96.3%). The trace marks parsed GDScript statements when executed. It excludes the rest of the project and does not measure branch coverage. The Python runner reached 98% line coverage in its unit tests.

### A tuning check that can fail

On the fixed 1,800 m course, record a coasting baseline and a driver that steers towards the next useful gate and hops over crates. Both should finish. In the reference run, coasting took 48.58 s with 8 rings and 12 bumps. Steering took 31.38 s with 19 rings and zero bumps. The automated driver can see upcoming gate coordinates. It checks that steering buys time and that the target can be beaten. Never tune a beginner's time limit against that driver alone.

If both strategies beat 42 s, look for a safe lane that trivializes the route. If neither does, check speed loss and gate spacing. If first-time riders continually brake at blue arrows, revise the art and compare the same route before touching speed. Try one change per session. Record the course revision and keep the same controller for both runs.

### Human review

Use [field notes](DESIGN_RESEARCH.md#playtest-field-notes) and [decision criteria](ROADMAP.md#the-first-playtest). Ask whether the rider could see the contact patch, predict the next turn and understand the score. Offer a rematch and leaving with equal prominence in the comparison. Count voluntary returns separately from instructed attempts. No remote telemetry is collected.

## Before attaching a build

1. Confirm the commit, read the [desktop results](RELEASE_REHEARSAL.md), verify checksums and inspect each archive. Never ship a developer profile, key, source archive or camp executable in the game packages.
2. Check that the workflow has read-only permissions and does not persist checkout credentials. Windows and Mac packaging verify downloaded archives with SHA-512 before caching them and verify cache hits. See [GitHub's workflow security guidance](https://docs.github.com/en/actions/reference/security/secure-use).
3. A direct chapter or reopen test without a separate save is refused. The automation intentionally writes to paths supplied on the command line. Use a fresh directory, and keep the real player profile out of all test arguments.
4. Confirm the public download digest for each file against the reviewed manifest. Keep signing and OS trust separate from integrity checks. Document warnings without advising people to disable protections.
5. Rehearse a physical controller handoff, focus loss, resume from sleep, audio output change and first launch on clean devices. Keep missing device evidence visible in [#11](https://github.com/blisspixel/when-apes-attack/issues/11).
