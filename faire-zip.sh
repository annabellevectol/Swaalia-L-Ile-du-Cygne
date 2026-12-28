#!/bin/sh
# Prépare le zip de la console : sh faire-zip.sh 42
cd "$(dirname "$0")" && rm -f "swaalia-r36s-gamedata-${1:-42}.zip" && zip -qr "swaalia-r36s-gamedata-${1:-42}.zip" gamedata
