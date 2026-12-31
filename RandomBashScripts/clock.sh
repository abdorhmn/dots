#!/usr/bin/env bash

DATE=$(date +'%A, %B %d')
TIME=$(date +'%I:%M')
AMPM=$(date +'%p')

# Math Easter eggs
case "$TIME" in
    "03:14") TIME="π" ;;
    "06:28") TIME="τ" ;;
    "06:02") TIME="mol" ;;
esac

# Check if the first argument passed to the script is "hyprlock"
if [ "$1" = "hyprlock" ]; then
    printf '%s' "$TIME $AMPM"
else
    printf '%s' " $DATE  $TIME $AMPM"
fi
