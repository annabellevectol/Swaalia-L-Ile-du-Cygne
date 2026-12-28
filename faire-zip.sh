#!/bin/sh
# Prépare le zip de la console : sh faire-zip.sh 41
cd "$(dirname "$0")" && rm -f "swaalia-r36s-gamedata-${1:-41}.zip" && zip -qr "swaalia-r36s-gamedata-${1:-41}.zip" gamedata
