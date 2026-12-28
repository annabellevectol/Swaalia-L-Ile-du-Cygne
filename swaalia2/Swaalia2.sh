#!/bin/bash

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "/roms/tools/PortMaster/" ]; then
  controlfolder="/roms/tools/PortMaster"
elif [ -d "/roms2/tools/PortMaster/" ]; then
  controlfolder="/roms2/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt

[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"

get_controls

GAMEDIR=/$directory/ports/swaalia2
MOTEUR=/$directory/ports/swaalia   # Swaalia 1 : on lui emprunte seulement son moteur, sans rien y ecrire
CONFDIR="$GAMEDIR/conf/"

mkdir -p "$GAMEDIR/conf"
cd $GAMEDIR

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

export XDG_DATA_HOME="$CONFDIR"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

if [ -f "$controlfolder/runtimes/love_11.5/love.txt" ]; then
  source $controlfolder/runtimes/"love_11.5"/love.txt
else
  # Moteur LÖVE embarqué, pour les anciens PortMaster sans runtime love_11.5
  export DEVICE_ARCH="${DEVICE_ARCH:-aarch64}"
  export LOVE_VERSION="11.5"
  export RUNTIME_DIR="$MOTEUR/runtime/love_11.5"
  export LOVE_GPTK="love.$DEVICE_ARCH"
  export LOVE_BINARY="$RUNTIME_DIR/love.$DEVICE_ARCH"
  export LOVE_RUN="env LD_LIBRARY_PATH=$RUNTIME_DIR/libs.$DEVICE_ARCH:$LD_LIBRARY_PATH $RUNTIME_DIR/love.$DEVICE_ARCH"
fi

[ -n "$GPTOKEYB" ] && $GPTOKEYB "$LOVE_GPTK" &
type pm_platform_helper >/dev/null 2>&1 && pm_platform_helper "$LOVE_BINARY"
$LOVE_RUN "$GAMEDIR/swaalia2.love"
type pm_finish >/dev/null 2>&1 && pm_finish
