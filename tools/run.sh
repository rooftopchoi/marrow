#!/bin/bash
# usage: tools/run.sh <seconds-limit> <godot args...>   (hard timeout so nothing hangs)
GD="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
L=$1; shift
timeout "$L" "$GD" --path . "$@" 2>&1 | grep -v "^$\|RID alloc\|PagedAlloc\|Pages in use\|GDScript backtrace\|leaked"
