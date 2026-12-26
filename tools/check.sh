#!/bin/bash
# fast compile check: loads the game for a few frames and prints the first problems
GD="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
timeout 20 "$GD" --headless --path . --quit-after 3 2>&1 | grep -E "^E |ERROR|at: .*res://" | grep -v "RID alloc\|Pages in use" | awk '!s[$0]++' | head -${1:-14}
