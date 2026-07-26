# dual-audio-linux

Play audio through **two output devices at the same time** on Linux — for
example a **Bluetooth headset** and a **wired (USB or 3.5 mm) headset**.

Built for a simple real-world need: **two people sharing one laptop**, both
listening to the same movie or song from the browser, each on their own
headset.

Works on **PipeWire** (via pipewire-pulse) and **PulseAudio** — i.e. Ubuntu,
Fedora, Debian, Arch and most modern distros.

## Quick start

```bash
chmod +x dual-audio.sh

# see your output devices
./dual-audio.sh list

# turn dual output on (auto-detects: first Bluetooth + first wired device)
./dual-audio.sh on

# ...play your song/video in the browser — it comes out of BOTH headsets...

# turn it off when done
./dual-audio.sh off
```

If auto-detection picks the wrong device, pass the two sink names yourself
(from `./dual-audio.sh list`):

```bash
./dual-audio.sh on bluez_output.80_C3_BA_XX_XX_XX.1 alsa_output.usb-Generic_AB13X_USB_Audio-00.analog-stereo
```

## Requirements

- `pactl` — `sudo apt install pulseaudio-utils`
- `pw-link` — `sudo apt install pipewire-bin` (usually already installed with PipeWire)

## How it works

1. Creates a **virtual sink** (`module-null-sink`) and makes it the system
   default, so all apps send audio there.
2. Connects the virtual sink's monitor output to the playback inputs of
   **both real devices** using `pw-link` (PipeWire graph links).

No daemons, no config files changed, nothing to uninstall — `off` removes
everything.

## Fixing the Bluetooth delay (echo between headsets)

Bluetooth adds ~100–200 ms latency, so the BT headset can sound slightly
behind the wired one. To sync them:

```bash
sudo apt install pavucontrol
pavucontrol
```

Go to **Output Devices → your Bluetooth device → Advanced → Latency offset**
and add roughly **100–150 ms** until both headsets sound in sync.

## Notes & troubleshooting

- **Links drop when a device disconnects.** If you unplug/replug a headset or
  the BT reconnects, just run `./dual-audio.sh off && ./dual-audio.sh on` again.
- **Already-playing apps don't switch automatically** — pause/resume or reload
  the browser tab after turning it on.
- **This does not survive a reboot** by design. To auto-enable on login, add
  `~/path/to/dual-audio.sh on` to your desktop's autostart/startup applications.
- Alternative built-in method: `pactl load-module module-combine-sink` exists,
  but in practice it frequently fails to link one of the slave devices on
  PipeWire — which is why this tool wires the links explicitly.

## Tested on

- Ubuntu 24.04 (PipeWire + WirePlumber), Sennheiser HD 350BT over Bluetooth +
  AB13X USB wired headset.

## License

MIT — see [LICENSE](LICENSE).
