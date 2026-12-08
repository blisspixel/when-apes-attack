# Audio Direction & ElevenLabs Sound Effects Pipeline

## 1. Dual Audio Philosophy
*When Apes Attack* supports **two distinct soundscapes** so both nostalgia and 2026+ arcade punch shine:

1. **2000 Camp Museum Mode (Strictly Authentic):**
   - **ONLY** uses the 4 original July 2000 mic-recorded 22kHz 8-bit WAVs (`monkeydie.wav`, `pistolshot.wav`, `herohit.wav`, `healthup.wav`), zero music, dry playback — 100% faithful to `Frodo.exe`.
2. **2026+ Deluxe Mode (Switchable in Settings → Audio Pack):**
   - **`2026+ DELUXE` (Default):** Automatically uses high-impact custom SFX from `game/assets/sfx_deluxe/*.mp3` (generated via ElevenLabs Sound Generation API!) whenever present, falling back seamlessly to our layered procedural synth + original WAVs.
   - **`2000 CLASSIC MIC`:** Plays the iconic July 2000 teenage mic screams (*"AAAH!"*, *"OWW!"*) and desk-mic gunshots right inside the 2026+ Deluxe campaign!

---

## 2. Generating High-Impact SFX with Your ElevenLabs Quota
We included a zero-dependency Python generator script at `scripts/generate_elevenlabs_sfx.py` that calls `POST https://api.elevenlabs.io/v1/sound-generation` (`model_id: eleven_text_to_sound_v2`) to generate **14 bespoke arcade SFX** into `game/assets/sfx_deluxe/`.

### Estimated Cost
- ~14 short sound effects (0.5s–2.0s each) uses only a tiny fraction (~$0.50–$1.50) of a $100 quota!

### How to Run
```powershell
# 1. Set your API key in the current PowerShell session (never committed to Git!)
$env:ELEVENLABS_API_KEY = "sk_your_key_here"

# 2. Generate all 14 Deluxe SFX into game/assets/sfx_deluxe/
python C:\github\when-apes-attack\scripts\generate_elevenlabs_sfx.py

# 3. Re-import into Godot (or just launch open-editor.bat)
godot --headless --path C:\github\when-apes-attack\game --import
```

### Cue List (`game/assets/sfx_deluxe/`)
| File | Duration | Description |
| :--- | :---: | :--- |
| `pistol.mp3` | 0.5s | Punchy retro-modern arcade semi-auto pistol crack with metallic slide |
| `shotgun.mp3` | 0.8s | Massive booming 12-gauge arcade shotgun blast with bass thump |
| `minigun.mp3` | 0.5s | Fast mechanical rotary cannon bullet burst with shell clatter |
| `lasergun.mp3` | 0.6s | High-energy sci-fi railgun plasma laser beam zap with electric crackle |
| `monkey_die.mp3` | 0.8s | Comedic sci-fi alien ape screech into wet green slime pop and plasma poof |
| `hero_hit.mp3` | 0.6s | Metallic wheelchair crunch impact with heroic grunt |
| `health_up.mp3` | 0.9s | Bright retro-arcade synth power-up chime with pneumatic wheelchair repair hiss |
| `wheelie_dash.mp3` | 0.6s | Rocket thruster ignition whoosh with rubber tire screech boost |
| `jetpack_burst.mp3` | 0.6s | Compressed retro jetpack ignition flare |
| `banana_parry.mp3` | 0.6s | Crisp arcade parry ding + zippy ricochet whoosh |
| `banana_pickup.mp3` | 0.5s | Cheerful crystalline arcade coin/banana collect chime |
| `explosion.mp3` | 1.2s | Crunchy arcade barrel/reactor core explosion with electrical sparks |
| `boss_roar.mp3` | 1.6s | Towering kaiju alien gorilla battle roar with sci-fi reverb |
| `unlock.mp3` | 1.0s | Triumphant 80s/Y2K arcade weapon unlock synth fanfare |

*(You can also pass `--only shotgun,boss_roar --overwrite` to iterate on specific cues until every single sound hits like butter!)*
