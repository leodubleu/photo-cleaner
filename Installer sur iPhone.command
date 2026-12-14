#!/bin/zsh
# Génère le projet, compile Photo Cleaner et l'installe sur l'iPhone branché.
cd "$(dirname "$0")"
LOG="$PWD/install.log"
exec > >(tee "$LOG") 2>&1
export PATH="/opt/homebrew/bin:$HOME/.homebrew/bin:/usr/local/bin:$PATH"
echo "=== $(date) ==="
echo "--- xcode-select: $(xcode-select -p)"
xcodebuild -version

if ! command -v xcodegen >/dev/null; then
  echo "--- xcodegen absent, installation via brew"
  brew install xcodegen
fi
echo "--- xcodegen"
xcodegen generate || { echo "ECHEC_XCODEGEN"; exit 1; }

echo "--- appareils"
xcrun devicectl list devices 2>&1
UDID=$(xcrun devicectl list devices 2>/dev/null | awk '/iPhone/ && /(available|connected)/ {for(i=1;i<=NF;i++) if ($i ~ /^[0-9A-F]{8}-[0-9A-F]{4}-/) print $i}' | head -1)
echo "UDID=$UDID"

# Identifiant d'équipe Apple (facultatif) : variable DEVELOPMENT_TEAM ou fichier .team (non versionné)
TEAM="${DEVELOPMENT_TEAM:-$( [ -f .team ] && tr -d '[:space:]' < .team )}"
echo "--- build signé (équipe : ${TEAM:-aucune})"
xcodebuild -project PhotoCleaner.xcodeproj -scheme PhotoCleaner -configuration Debug \
  -destination 'generic/platform=iOS' -derivedDataPath build \
  ${TEAM:+DEVELOPMENT_TEAM=$TEAM} \
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration build \
  | grep -E "error|warning: .*PhotoCleaner/|BUILD|Signing|Provisioning" 
APP="build/Build/Products/Debug-iphoneos/PhotoCleaner.app"

if [ -d "$APP" ] && [ -f "$APP/embedded.mobileprovision" ] && [ -n "$UDID" ]; then
  echo "--- installation sur $UDID"
  xcrun devicectl device install app --device "$UDID" "$APP" && echo "INSTALL_OK" || echo "ECHEC_INSTALL"
else
  echo "SIGNE_INDISPONIBLE"
fi

echo "--- build non signé + .ipa (pour AltServer)"
xcodebuild -project PhotoCleaner.xcodeproj -scheme PhotoCleaner -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath build-unsigned \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build \
  | grep -E "error:|BUILD"
UAPP="build-unsigned/Build/Products/Release-iphoneos/PhotoCleaner.app"
if [ -d "$UAPP" ] && [ "$UAPP/PhotoCleaner" -nt PhotoCleaner/Views.swift ]; then
  rm -rf ipa-tmp && mkdir -p ipa-tmp/Payload && cp -R "$UAPP" ipa-tmp/Payload/
  # Retire les symboles de débogage (qui contiennent les chemins du Mac)
  xcrun strip -S -x ipa-tmp/Payload/PhotoCleaner.app/PhotoCleaner
  if grep -aq "$HOME" -r ipa-tmp/Payload; then echo "ATTENTION : le .ipa contient encore le chemin $HOME"; fi
  (cd ipa-tmp && zip -qry ../PhotoCleaner.ipa Payload) && rm -rf ipa-tmp
  echo "IPA_OK $(pwd)/PhotoCleaner.ipa"
  open -R PhotoCleaner.ipa
fi
echo "=== FIN ==="
