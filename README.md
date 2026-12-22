# Steam Frame on Linux

**Trying to play Half-Life: Alyx over the USB wireless adapter?** Start with the dongle and the copy of Steam you're running. You don't need to get desktop streaming working first.

**Tested with Half-Life: Alyx on CachyOS, KDE Plasma on Wayland and Steam from pacman, not Flatpak.** The Valve adapter worked with the driver included in the kernel. No SteamVR patch or separate Wi-Fi driver was needed.

## Check your PC

Plug in the adapter, start Steam and try connecting the Frame once. Then open a terminal in this folder and run:

```bash
bash check-frame.sh
```

The [checker](check-frame.sh) runs locally without sudo. It doesn't install anything, change settings or upload results. You can also follow the steps below without downloading anything.

## Which Steam did you open?

On Arch or CachyOS, check both installations:

```bash
pacman -Q steam
flatpak info com.valvesoftware.Steam
```

If both are installed, a menu shortcut named “Steam” could open either one. **Steam → Exit** first. Wait for it to close, then start the pacman version from a terminal:

```bash
/usr/bin/steam
```

Open SteamVR from **that client's** Library. If it asks you to install SteamVR even though you already have it, check **Settings → Storage** before downloading it again. Flatpak can use a different library and has different permissions. You don't have to uninstall it to try this.

If pacman says Steam isn't installed, follow the [Arch Steam installation guide](https://wiki.archlinux.org/title/Steam#Installation). This guide covers the regular `steam` package, not `steam-native-runtime`. I haven't tested the Flatpak version.

## The wireless adapter isn't showing up

```bash
lsusb -d 28de:2432
lsusb -t
```

- **Nothing from the first command?** Try a USB 3 port directly on the PC without a hub. Check again. If Linux can't see the USB device, Steam launch options won't help.
- **Valve adapter listed?** Match its bus and device numbers in the second command. Mine shows `Driver=rtw89_8852cu, 5000M`. At `480M` you're using USB 2 speed. Try another port or cable.
- **No driver?** Check the kernel you're actually running:

```bash
uname -r
modinfo -F alias rtw89_8852cu | grep -i 'v28dep2432'
pacman -Q linux-firmware-realtek
```

A matching line means the driver recognizes this USB ID. It doesn't prove the driver loaded. If there's no match, check your distribution's kernel and Realtek firmware packages before trying a third-party driver. If you just updated your kernel, make sure you've booted into it.

On this PC, `7.3.8-1-cachyos` includes the match. The installed `6.18.67-1-cachyos-lts` build doesn't. **Those are two specific builds, not a minimum Linux version.**

## The Frame sees the PC but SteamVR won't connect

1. Open SteamVR on the PC, then try connecting from the headset. If SteamVR opens, try a VR game from your library.
2. Run the checker again. Look for **SteamVR link**. A matching entry means SteamVR successfully selected the dongle's network interface at least once in the current log. It doesn't prove the connection is still live. Your interface might not be called `wlan0`.
3. If the connection times out, check your firewall while retrying. On a PC using UFW, `sudo ufw status verbose` shows the rules. To look for recent blocks locally:

```bash
journalctl -k --since '5 minutes ago' | grep 'UFW BLOCK'
```

Check the incoming interface (`IN=`) and destination port (`DPT=`). The log may be empty if logging is off or you don't have permission to read it. Don't post raw network logs.

| What I checked | Ports allowed on my PC |
| --- | --- |
| SteamVR wireless link | UDP 10400–10401 |
| Steam Remote Play | UDP 27031–27036, TCP 27036–27037 |

I saw discovery traffic blocked on UDP 27036. I changed firewall rules and restarted Steam together, so I can't say every port was necessary. If you find a block, limit any exception to the relevant interface or trusted network. Leave the firewall on. You don't need to forward these ports on your router for a local connection.

## VR works, but the desktop or a 2D game is black

If Steam asks for PipeWire on Wayland, fully exit Steam first. Then run:

```bash
/usr/bin/steam -pipewire
```

Select your gaming monitor and click **Share** if prompted. This shares the whole monitor, including notifications. The flag belongs on **Steam**, not in Alyx's launch options. It doesn't make the USB adapter appear.

If video freezes only when a flat game has focus, try switching away from it. If the picture moves again, Steam may be switching capture methods. A Gamescope window worked around this for one non-Steam Vulkan game here. **I didn't use Gamescope to play Alyx.**

## Still stuck?

Include your distro, kernel, Steam package, GPU, and what happens in the headset. Say whether the adapter is missing, pairing fails, SteamVR times out, or only the desktop is black. Review the checker output before posting. Leave out account names, network addresses and pairing codes.

## AI disclosure

OpenAI Codex wrote this guide and the diagnostic script with input from a Steam Frame owner who tested Half-Life: Alyx on Linux. The checker was run on that PC. Other distributions and the Flatpak version of Steam haven't been tested here.
