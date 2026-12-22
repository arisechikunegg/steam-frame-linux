#!/usr/bin/env bash
set -u
shopt -s nullglob
export LC_ALL=C

echo 'Steam Frame | Linux PC check'
printf 'Kernel: %s\n' "$(uname -r)"
printf 'Desktop session: %s\n' "${XDG_SESSION_TYPE:-unknown}"

if command -v pacman >/dev/null; then
    for package in steam steam-devices linux-firmware-realtek; do
        if version=$(pacman -Q "$package" 2>/dev/null); then
            echo "pacman: $version"
        else
            echo "pacman: $package not found"
        fi
    done
fi
if command -v flatpak >/dev/null && flatpak info com.valvesoftware.Steam >/dev/null 2>&1; then
    echo 'Flatpak Steam: installed'
fi

flatpak_running=false
host_running=false
pipewire_flag=false
for process in /proc/[0-9]*; do
    [[ -O $process && -r $process/comm ]] || continue
    read -r name 2>/dev/null < "$process/comm" || continue
    [[ $name == steam ]] || continue
    if [[ -f $process/root/.flatpak-info ]]; then
        flatpak_running=true
    else
        host_running=true
    fi
    if grep -zFxq -- '-pipewire' "$process/cmdline" 2>/dev/null; then
        pipewire_flag=true
    fi
done
if $flatpak_running && $host_running; then
    echo 'Steam: both Flatpak and host processes detected. Exit both and start /usr/bin/steam on Arch.'
elif $flatpak_running; then
    echo 'Steam: Flatpak running. The guide uses /usr/bin/steam on Arch.'
elif $host_running; then
    echo 'Steam: running outside Flatpak'
else
    echo 'Steam: no running client detected'
fi

echo
found=false
for device in /sys/bus/usb/devices/*; do
    [[ -r $device/idVendor && -r $device/idProduct ]] || continue
    [[ $(<"$device/idVendor") == 28de && $(<"$device/idProduct") == 2432 ]] || continue
    found=true
    echo 'Valve USB adapter: detected (28de:2432)'
    if [[ -r $device/speed ]]; then
        speed=$(<"$device/speed")
        echo "USB speed: $speed Mbps"
        if [[ $speed == 480 ]]; then echo 'Try a USB 3 port directly on the PC.'; fi
    fi
    interfaces=("$device":*/net/*)
    if (( ${#interfaces[@]} == 0 )); then
        echo 'No network interface yet. Check driver support and Realtek firmware.'
    fi
    for interface in "${interfaces[@]}"; do
        driver=$(readlink -f "$interface/device/driver" 2>/dev/null || true)
        network=${interface##*/}
        printf 'Adapter driver: %s\n' "${driver##*/}"
        log="$HOME/.local/share/Steam/logs/driver_vrlink.txt"
        if [[ ! -r $log ]]; then
            echo 'SteamVR link: no readable log in the standard host Steam folder.'
        elif grep -F 'SO_BINDTODEVICE' "$log" | grep -Fq " dev $network OK"; then
            echo 'SteamVR link: this interface appears in a successful bind in the host Steam log.'
        else
            echo 'SteamVR link: no successful bind for this interface in the current host Steam log.'
        fi
    done
done
if ! $found; then echo 'Valve USB adapter: 28de:2432 not detected. Check the port and cable.'; fi
if command -v modinfo >/dev/null; then
    if modinfo -F alias rtw89_8852cu 2>/dev/null | grep -iq 'v28dep2432'; then
        echo 'Kernel driver: rtw89_8852cu lists this USB ID.'
    else
        echo 'Kernel driver: no matching rtw89_8852cu alias found. Check the running kernel.'
    fi
fi
if compgen -G '/usr/lib/firmware/rtw89/rtw8852c_fw*.bin*' >/dev/null; then
    echo 'Realtek firmware: 8852C files present'
else
    echo 'Realtek firmware: no 8852C files found under /usr/lib/firmware/rtw89'
fi
if command -v systemctl >/dev/null; then
    for service in ufw firewalld; do
        if systemctl is-active --quiet "$service" 2>/dev/null; then
            echo "Firewall: $service service active (rules not checked)"
        fi
    done
    if [[ ${XDG_SESSION_TYPE:-} == wayland ]]; then
        echo
        echo 'Desktop sharing only (not required for dongle detection)'
        for service in pipewire xdg-desktop-portal; do
            status=$(systemctl --user is-active "$service" 2>/dev/null || true)
            echo "$service: ${status:-unknown}"
        done
        if $pipewire_flag; then
            echo 'Steam: -pipewire seen on a Steam process'
        else
            echo 'Steam: -pipewire not seen. Only try it if desktop capture fails.'
        fi
    fi
fi
