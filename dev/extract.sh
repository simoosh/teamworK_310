#!/bin/sh
# Writes the files described in a teamwork_310 template bundle (plugins/teamwork-310/templates/*.md)
# into a folder: each "## `path`" heading followed by a ````-fenced block becomes that file.
# Usage: sh dev/extract.sh <bundle.md> <output folder>
set -eu
bundle=$1
out=$2
mkdir -p "$out"
awk -v out="$out" '
  !infence && /^## `[^`]+`$/ { path = substr($0, 5, length($0) - 5); next }
  !infence && /^````/ && path != "" { infence = 1; file = out "/" path; dir = file; sub(/\/[^\/]*$/, "", dir); system("mkdir -p \"" dir "\""); printf "" > file; next }
  infence && /^````$/ { infence = 0; close(file); path = ""; next }
  infence { print >> file }
' "$bundle"
for f in "$out"/.teamwork/hooks/* "$out"/.teamwork/*.sh; do
  [ -f "$f" ] && chmod +x "$f"
done
exit 0
