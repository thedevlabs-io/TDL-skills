#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 6 ]; then
  echo "usage: log.sh <logfile> <phase> <decision> <why> <evidence> <result>" >&2
  exit 2
fi

logfile=$1
shift

clean() {
  local cell
  cell=$(printf '%s' "$1" | tr '\t\r\n' '   ')
  # Spreadsheets run cells that start with these characters as formulas.
  case $cell in
    [=+@-]*) cell="'$cell" ;;
  esac
  printf '%s' "$cell"
}

if [ ! -s "$logfile" ]; then
  mkdir -p "$(dirname "$logfile")"
  printf 'ts\tphase\tdecision\twhy\tevidence\tresult\n' > "$logfile"
fi

row=$(date -u +%Y-%m-%dT%H:%M:%SZ)
for cell in "$@"; do
  row+=$'\t'$(clean "$cell")
done
printf '%s\n' "$row" >> "$logfile"
