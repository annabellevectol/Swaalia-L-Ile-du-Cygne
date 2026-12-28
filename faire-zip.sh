#!/bin/sh
# Prépare le zip de la console : sh faire-zip.sh 44
cd "$(dirname "$0")" && rm -f "swaalia-r36s-gamedata-${1:-44}.zip" && zip -qr "swaalia-r36s-gamedata-${1:-44}.zip" gamedata
