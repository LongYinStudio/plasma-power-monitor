#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="${SCRIPT_DIR}/package"
APPLET_ID="org.local.powermonitor"

chmod +x "${PKG_DIR}/contents/scripts/read_stats.sh"

if kpackagetool6 -t Plasma/Applet -s "${APPLET_ID}" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -u "${PKG_DIR}"
    echo "Upgraded ${APPLET_ID}."
else
    kpackagetool6 -t Plasma/Applet -i "${PKG_DIR}"
    echo "Installed ${APPLET_ID}."
fi

echo "Right-click a KDE panel -> Add or Manage Widgets -> search 'Power & Memory Monitor' / '功耗与内存监视器'."
