#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ -z "${FAMISTUDIO:-}" ] && ! command -v FamiStudio >/dev/null 2>&1; then
    for exe in "$HOME"/Software/FamiStudio*/FamiStudio /Applications/FamiStudio.app/Contents/MacOS/FamiStudio; do
        if [ -x "$exe" ]; then
            export FAMISTUDIO="$exe"
            break
        fi
    done
    if [ -z "${FAMISTUDIO:-}" ] && [ -f /Applications/FamiStudio.app/Contents/MacOS/FamiStudio.dll ]; then
        export FAMISTUDIO="$PWD/baursak/famistudio-macos.sh"
    fi
fi
exec bk demo "$@"
