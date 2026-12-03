#!/usr/bin/env bash
# Builds MusclePet for the connected (or Wi-Fi paired) iPhone, installs it and launches it.
#
# Signing uses the Apple ID added in Xcode → Settings → Accounts (a free Personal Team works).
# Nothing personal is committed: the team ID is read from the local signing certificate
# and passed to xcodebuild on the command line.
#
# Override: DEVELOPMENT_TEAM=XXXXXXXXXX. Each target needs App Groups enabled once in Xcode
# (Signing & Capabilities → App Groups → group.app.musclepet): command-line builds cannot register it.
set -euo pipefail
cd "$(dirname "$0")/.."

team="${DEVELOPMENT_TEAM:-}"
if [ -z "$team" ]; then
  team=$(security find-certificate -c "Apple Development" -p 2>/dev/null \
    | openssl x509 -noout -subject 2>/dev/null | sed -n 's/.*OU *= *\([A-Z0-9]\{10\}\).*/\1/p' | head -1 || true)
fi
if [ -z "$team" ]; then
  echo "Нет сертификата Apple Development: добавьте Apple ID в Xcode → Settings → Accounts." >&2
  exit 1
fi

json=$(mktemp)
xcrun devicectl list devices --json-output "$json" > /dev/null
udid=$(python3 -I -c '
import json, sys
devices = json.load(open(sys.argv[1]))["result"]["devices"]
for d in devices:
    hw = d.get("hardwareProperties", {})
    if hw.get("deviceType") == "iPhone" and hw.get("udid"):
        print(hw["udid"]); sys.exit(0)
sys.exit(1)
' "$json") || { echo "iPhone не найден: подключите его кабелем или проверьте сопряжение." >&2; exit 1; }
rm -f "$json"

bundle=app.musclepet.MusclePet
echo "Сборка для iPhone (команда $team, bundle $bundle)…"
xcodegen generate -q
xcodebuild build -project MusclePet.xcodeproj -scheme MusclePet -configuration Debug \
  -destination "id=$udid" -derivedDataPath DerivedData -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$team" CODE_SIGN_STYLE=Automatic \
  > /tmp/musclepet-device-build.log 2>&1 \
  || { grep -E "error:" /tmp/musclepet-device-build.log | sort -u | head -5; exit 1; }

app=DerivedData/Build/Products/Debug-iphoneos/MusclePet.app
echo "Установка на iPhone…"
xcrun devicectl device install app --device "$udid" "$app" > /dev/null
echo "Запуск…"
xcrun devicectl device process launch --device "$udid" "$bundle" > /dev/null 2>&1 \
  || echo "Установлено. Если не запустилось: на iPhone откройте Настройки → Основные → VPN и управление устройством и доверьте разработчику."
echo "Готово."
