#!/bin/bash

chosen=$(printf "Lock\nLogout\nReboot\nShutdown" | \
wofi --dmenu --width 250 --height 200 --prompt "Power")

case "$chosen" in
    Lock) hyprlock ;;
    Logout) hyprctl dispatch exit ;;
    Reboot) systemctl reboot ;;
    Shutdown) systemctl poweroff ;;
esac

