#!/bin/sh
# Rebuild the player model and render its outfits.
cd "$(dirname "$0")"; python build_humans.py "$1" ../../assets/characters ${2:-digger} 2>&1 | grep -E "Error|line|MB" ; cd ../..; rm -f assets/characters/${2:-digger}_*.jpg* assets/characters/${2:-digger}_*.png*
timeout 100 godot --headless --path . --import 2>&1 | grep -E "ERROR|rror:" | head -3
timeout 50 godot --path . --script res://tests/teen_look.gd 2>&1 | grep -E "ERROR" | head -3; timeout 50 godot --path . --script res://tests/teen_look.gd -- head 2>&1 | grep -E "SCRIPT ERROR" | head -3
