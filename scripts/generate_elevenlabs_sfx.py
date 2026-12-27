#!/usr/bin/env python3
"""
Generate bespoke 2026+ Deluxe arcade sound effects for WHEN APES ATTACK
using the ElevenLabs Sound Generation API (POST /v1/sound-generation).

Zero external pip dependencies (uses Python stdlib urllib).
Reads ELEVENLABS_API_KEY from the environment. Never hardcode secrets!

Usage:
    $env:ELEVENLABS_API_KEY = "sk_..."
    python scripts/generate_elevenlabs_sfx.py
    python scripts/generate_elevenlabs_sfx.py --only shotgun,boss_roar --overwrite
"""

import argparse
import json
import os
import sys
import tempfile
import urllib.error
import urllib.request
from http.client import HTTPException
from pathlib import Path

API_URL = "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128"
MODEL_ID = "eleven_text_to_sound_v3"

SFX_CUES = [
    {
        "name": "pistol",
        "duration": 0.5,
        "influence": 0.55,
        "text": "Punchy retro-modern arcade semi-automatic pistol gunshot crack with crisp metallic slide snap, clean studio game sound effect, no music",
    },
    {
        "name": "shotgun",
        "duration": 0.8,
        "influence": 0.6,
        "text": "Massive booming 12-gauge arcade action game shotgun blast with deep sub-bass punch and gritty shell scatter, clean game sound effect",
    },
    {
        "name": "minigun",
        "duration": 0.5,
        "influence": 0.55,
        "text": "Fast punchy mechanical rotary minigun single burst shot with metallic clack, retro-modern arcade shooter sound effect",
    },
    {
        "name": "lasergun",
        "duration": 0.6,
        "influence": 0.6,
        "text": "High-energy sci-fi railgun plasma laser beam zap with electric crackle and neon hum, arcade shooter sound effect",
    },
    {
        "name": "monkey_die",
        "duration": 0.8,
        "influence": 0.5,
        "text": "Comedic sci-fi alien monkey screech cut short by a squishy neon slime splat and ghostly plasma poof, arcade video game sound effect",
    },
    {
        "name": "hero_hit",
        "duration": 0.6,
        "influence": 0.5,
        "text": "Metallic wheelchair crunch impact with brief heroic grunt, crisp 2D action arcade damage sound effect",
    },
    {
        "name": "health_up",
        "duration": 0.9,
        "influence": 0.55,
        "text": "Bright joyful retro-arcade synth health pickup chime layered with a quick pneumatic mechanical repair hiss",
    },
    {
        "name": "wheelie_dash",
        "duration": 0.6,
        "influence": 0.55,
        "text": "Small jetpack thruster ignition whoosh combined with quick rubber tire screech turbo boost, crisp arcade dash sound effect",
    },
    {
        "name": "banana_parry",
        "duration": 0.6,
        "influence": 0.55,
        "text": "Crisp metallic arcade parry ding followed by a zippy upward ricochet laser whoosh, rewarding action game sound effect",
    },
    {
        "name": "banana_pickup",
        "duration": 0.5,
        "influence": 0.55,
        "text": "Cheerful sparkling retro arcade collectible coin chime, short bright video game pickup sound",
    },
    {
        "name": "explosion",
        "duration": 1.2,
        "influence": 0.6,
        "text": "Crunchy arcade explosive barrel and sci-fi reactor core detonation with bright electrical sparks and deep punch",
    },
    {
        "name": "boss_roar",
        "duration": 1.6,
        "influence": 0.55,
        "text": "Towering sci-fi kaiju alien gorilla battle roar with ferocious metallic echo, retro-modern arcade boss entrance sound effect",
    },
    {
        "name": "unlock",
        "duration": 1.0,
        "influence": 0.55,
        "text": "Triumphant energetic 80s arcade synthesizer weapon unlock fanfare arpeggio, short victory sting",
    },
]


MAX_AUDIO_BYTES = 4 * 1024 * 1024


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def generate_cue(api_key: str, cue: dict, out_path: Path) -> None:
    payload = {
        "text": cue["text"],
        "duration_seconds": cue["duration"],
        "prompt_influence": cue["influence"],
        "model_id": MODEL_ID,
    }
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        API_URL,
        data=data,
        method="POST",
        headers={
            "Content-Type": "application/json",
            "Accept": "audio/mpeg",
        },
    )
    req.add_unredirected_header("xi-api-key", api_key)
    with urllib.request.build_opener(NoRedirect()).open(req, timeout=45) as resp:
        if resp.headers.get_content_type() != "audio/mpeg":
            raise ValueError("Expected audio/mpeg")
        audio = resp.read(MAX_AUDIO_BYTES + 1)
        declared = resp.headers.get("Content-Length")
        if declared is not None and (
            not declared.strip().isdigit() or int(declared.strip()) != len(audio)
        ):
            raise ValueError("Invalid or mismatched Content-Length")
        if not 4 <= len(audio) <= MAX_AUDIO_BYTES or not (
            audio.startswith(b"ID3") or (audio[0] == 255 and audio[1] & 224 == 224)
        ):
            raise ValueError("Invalid MP3 header or size")
    if out_path.is_symlink():
        raise ValueError("Refusing to overwrite symlink destination")

    with tempfile.NamedTemporaryFile(dir=out_path.parent, delete=False) as pending:
        temp = Path(pending.name)
        try:
            pending.write(audio)
            pending.close()
            temp.replace(out_path)
        finally:
            pending.close()
            temp.unlink(missing_ok=True)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generate Deluxe SFX via ElevenLabs API"
    )
    parser.add_argument(
        "--only", type=str, default="", help="Comma-separated cue names to generate"
    )
    parser.add_argument(
        "--overwrite", action="store_true", help="Regenerate files that already exist"
    )
    args = parser.parse_args()

    api_key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not api_key:
        print(
            "ERROR: ELEVENLABS_API_KEY environment variable is not set.",
            file=sys.stderr,
        )
        print(
            'In PowerShell, run:  $env:ELEVENLABS_API_KEY = "sk_your_key_here"',
            file=sys.stderr,
        )
        return 1

    repo_root = Path(__file__).resolve().parent.parent
    out_dir = repo_root / "game" / "assets" / "sfx_deluxe"
    out_dir.mkdir(parents=True, exist_ok=True)

    filter_names = (
        {n.strip() for n in args.only.split(",") if n.strip()} if args.only else None
    )

    generated = 0
    skipped = 0
    for cue in SFX_CUES:
        if filter_names and cue["name"] not in filter_names:
            continue
        out_path = out_dir / f"{cue['name']}.mp3"
        if out_path.exists() and not args.overwrite:
            print(
                f"[SKIP] {out_path.name} already exists (use --overwrite to regenerate)"
            )
            skipped += 1
            continue
        print(f"[GEN ] {out_path.name} ({cue['duration']}s)...")
        try:
            generate_cue(api_key, cue, out_path)
            size_kb = out_path.stat().st_size / 1024.0
            print(f"       Saved {out_path} ({size_kb:.1f} KB)")
            generated += 1
        except urllib.error.HTTPError as e:
            e.close()
            print(f"[FAIL] HTTP {e.code} for {cue['name']}", file=sys.stderr)
            return 1
        except (OSError, HTTPException, ValueError) as e:
            print(f"[FAIL] {cue['name']}: {type(e).__name__}", file=sys.stderr)
            return 1

    print(f"\nDone! Generated: {generated}, Skipped: {skipped}")
    print(
        "Next step: run  godot --headless --path game --import  (or open in Godot Editor)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
