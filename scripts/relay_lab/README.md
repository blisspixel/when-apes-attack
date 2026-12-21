# Delivery Bay | local network experiment

This is a developer experiment for [#14](https://github.com/blisspixel/when-apes-attack/issues/14). Two independent Godot processes exchange datagrams over IPv4 loopback on one computer. The desktop game exports omit this project. It has no campaign autoloads or save writer.

## Run two windows

In a terminal at the repository root, start a host with Godot 4.8. Use the console executable on Windows so the terminal can show the invitation.

```sh
godot --path scripts/relay_lab --script res://play.gd -- host
```

Open a second terminal at the same location. Replace the placeholder with the 32-character code printed by the host. In PowerShell use

```powershell
$env:WAA_ROOM = "paste-the-code-here"
godot --path scripts/relay_lab --script res://play.gd -- join
```

In a POSIX shell use

```sh
WAA_ROOM=paste-the-code-here godot --path scripts/relay_lab --script res://play.gd -- join
```

Each window steers one rider with A and D. Tap Space to toggle grip. Start with the guest on the power plate. In the host window, grip the left-hand board and roll to the lift. Switch windows to swap jobs. The plate must be occupied by the free rider. Three deliveries end the round. Esc leaves. A guest can return using the same code while the host is still running. Restarting the host resets everything.

Keep the invitation local. It is a temporary session identifier sent in plaintext. The socket binds only to 127.0.0.1. No remote joining, account, external service, port forwarding or hosting bill is involved. Internet play would need a separate transport and privacy review, an invitation service, connectivity tests, a plan for relay traffic and a usage estimate before pricing. Do not expose this port.

## What the experiment tests

The host owns movement, the parcel, the switch, delivery credits and the in-memory checkpoint. A guest sends steering and grip state. Continuous grip avoids turning duplicate packets into extra pickups. A serial number rejects late or repeated packets. For simultaneous claims, priority alternates by completed delivery count. A missed input cannot keep steering forever. After 12 simulation ticks without input, the host freezes movement. After 90 ticks it waits for a partner. A returning guest receives the host's current scores and positions. Superseded guest IDs cannot take over the room again.

The implementation uses [Godot's UDP packet API](https://docs.godotengine.org/en/4.8/classes/class_packetpeerudp.html) and bounded ASCII fields. The receiver rejects invalid field counts, version, invitation, sender, ranges and stale serials. The display eases toward the latest positions. [Snapshot interpolation](https://gafferongames.com/post/snapshot_interpolation/) describes a buffered approach to compare if testing expands beyond this machine.

```sh
godot --headless --path scripts/relay_lab --fixed-fps 60 --script res://verify.gd
```

The 24 checks exercise real loopback sockets in one process, dropped updates, stale packets, a concurrent claim, a blocked gate, a reconnect on a new socket, convergence on a 2-to-1 split, flood-drain recovery past 24 bad packets and clean host/guest socket teardown. A separate two-process input run on Windows reached the same score. Cross-machine play, network latency outside loopback, remote authentication and cross-platform pairs remain untested.
