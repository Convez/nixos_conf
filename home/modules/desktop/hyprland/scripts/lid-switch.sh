#!/bin/bash
# Hyprland lid switch handler
# - Close lid with external monitor: disable eDP-1 (keep session on external)
# - Close lid without external monitor: lock screen, turn off display, suspend
# - Open lid: re-enable eDP-1
#
# NOTE: Requires udev rule to disable touchpad wakeup for reliable s2idle:
#   /etc/udev/rules.d/99-framework-touchpad-nosuspend.rules

export HYPRLAND_INSTANCE_SIGNATURE=$(ls /run/user/$(id -u)/hypr/)

case "$1" in
    close)
        # Count monitors that are NOT eDP-1 and NOT disabled
        EXTERNAL_COUNT=$(hyprctl monitors -j | jq '[.[] | select(.name != "eDP-1" and .disabled == false)] | length')
        if [ "$EXTERNAL_COUNT" -gt 0 ]; then
            # External monitor connected — just disable laptop screen
            hyprctl keyword monitor "eDP-1, disable"
        else
            # No external monitor — lock, screen off, suspend
            pidof hyprlock || hyprlock &
            sleep 1
            hyprctl dispatch dpms off
            systemctl suspend
        fi
        ;;
    open)
        # Re-enable display
        hyprctl dispatch dpms on
        hyprctl keyword monitor "eDP-1, preferred, auto, 2"
        ;;
esac
