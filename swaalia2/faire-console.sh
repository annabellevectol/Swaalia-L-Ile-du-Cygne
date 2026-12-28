#!/bin/sh
# Prepare le dossier a copier dans « ports » sur la carte de la console : sh swaalia2/faire-console.sh [dossier]
D="$(cd "$(dirname "$0")" && pwd)"; S="${1:-$D/../console-swaalia2}"
mkdir -p "$S/swaalia2" && cp "$D/Swaalia2.sh" "$S/Swaalia2.sh" && rm -f "$S/swaalia2/swaalia2.love"
S="$(cd "$S" && pwd)"; cd "$D/gamedata" && zip -q -r -0 -X "$S/swaalia2/swaalia2.love" . -x '*.DS_Store' '._*' '*/._*'
