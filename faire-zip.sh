#!/bin/sh
# Prépare le zip de la console : sh faire-zip.sh 43
cd "$(dirname "$0")" && rm -f "swaalia-r36s-gamedata-${1:-43}.zip" && zip -qr "swaalia-r36s-gamedata-${1:-43}.zip" gamedata
