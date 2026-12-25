# Audio Direction & ElevenLabs Sound Effects Pipeline

## Sound check

Open **Arcade / Field trials / Sound check**. Try the throw, return, belt start, near miss and delivery stamp. Shuffle and hide the labels, identify each one, then reveal the names. Repeat with music, on small speakers and with sound muted in Special Delivery. Log any event the player cannot distinguish. The near miss falls in pitch and the delivery stamp has two short impacts.

**Original Mode** plays `monkeydie.wav`, `pistolshot.wav` and `herohit.wav` at their recorded pitch without music. The modern game uses the fourth recording, `healthup.wav`, for healing.

In **Settings / Sound style**, choose **Camp recordings** to bypass the optional pack. **Classic + synth** uses the built-in fallback when no pack is installed. **Deluxe** loads available cues from `game/assets/sfx_deluxe/` and falls back for individual missing cues.

## Optional generation

The Python helper requests up to 13 sounds from ElevenLabs using the current `eleven_text_to_sound_v3` model (replacing deprecated `eleven_text_to_sound_v2`, removed March 1, 2027). Generation is strictly optional and consumes paid quota. Audition the mix first. See [the roadmap](ROADMAP.md) and [issue #1](https://github.com/blisspixel/when-apes-attack/issues/1). Record the model ID and generation date with any cue approved later so provenance stays accurate. The helper refuses redirects, checks the response type, size and MP3 header, and replaces a cue only after the response has been written. Keep credentials in the environment.

### How to Run
```powershell
# 1. Set your API key in the current PowerShell session (never committed to Git!)
$env:ELEVENLABS_API_KEY = "sk_your_key_here"

# 2. Generate all 13 Deluxe SFX into game/assets/sfx_deluxe/
python scripts/generate_elevenlabs_sfx.py

# 3. Re-import into Godot (or just launch open-editor.bat)
godot --headless --path game --import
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
| `banana_parry.mp3` | 0.6s | Crisp arcade parry ding + zippy ricochet whoosh |
| `banana_pickup.mp3` | 0.5s | Cheerful crystalline arcade coin/banana collect chime |
| `explosion.mp3` | 1.2s | Crunchy arcade barrel/reactor core explosion with electrical sparks |
| `boss_roar.mp3` | 1.6s | Towering kaiju alien gorilla battle roar with sci-fi reverb |
| `unlock.mp3` | 1.0s | Triumphant 80s/Y2K arcade weapon unlock synth fanfare |

*(You can also pass `--only shotgun,boss_roar --overwrite` to iterate on specific cues until every single sound hits like butter!)*
