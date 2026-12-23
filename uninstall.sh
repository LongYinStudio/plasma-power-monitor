#!/usr/bin/env bash
set -euo pipefail

APPLET_ID="org.local.powermonitor"

if kpackagetool6 -t Plasma/Applet -s "${APPLET_ID}" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -r "${APPLET_ID}"
    echo "Removed ${APPLET_ID}."
else
    echo "${APPLET_ID} is not installed."
fi
