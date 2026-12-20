#!/bin/sh
# FamiStudio's main.command is a GUI launcher that splits arguments containing spaces.
set -eu
dll=/Applications/FamiStudio.app/Contents/MacOS/FamiStudio.dll
if [ -x /usr/local/share/dotnet/dotnet ]; then
    exec /usr/local/share/dotnet/dotnet "$dll" "$@"
fi
exec dotnet "$dll" "$@"
