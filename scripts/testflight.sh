#!/bin/bash
# Archives a Release build and uploads it to TestFlight with the Apple ID
# signed in to Xcode.
#
#   scripts/testflight.sh               # the app Local.xcconfig describes
#   scripts/testflight.sh --public      # the public Hassonic app
#                                       # (Config/Public.xcconfig)
#   scripts/testflight.sh --no-upload   # archive and export an .ipa only
#
# The public app is signed manually, with the "AppStore <bundle ID>" profiles
# scripts/asc_public_app.py makes and installs (an API key can't use Xcode's
# cloud signing), and its App Store Connect app must exist before an upload
# can land.
#
# The build number is stamped as YYYYMMDD.HHmm (UTC): App Store Connect
# requires it to strictly increase and never lets it go back down, and a
# timestamp does that without anyone having to bump and merge project.yml
# first.
#
# The team comes from DEVELOPMENT_TEAM in Config/Local.xcconfig.
#
# Signing in with an App Store Connect API key is more reliable than the
# Xcode account: set ASC_KEY_PATH (the .p8), ASC_KEY_ID and ASC_ISSUER_ID.
#
# Uploading reads the Xcode account from the keychain, so this has to run
# outside any shell sandbox.
set -euo pipefail

cd "$(dirname "$0")/.."

scheme=Hassonic
configuration=Release
destination=upload
for arg in "$@"; do
  case "$arg" in
    --public) scheme="Hassonic Public"; configuration="Public Release" ;;
    --no-upload) destination=export ;;
    *) echo "Unknown option: $arg (use --public, --no-upload)" >&2; exit 2 ;;
  esac
done

# The public app takes its team from Local.xcconfig too.
team_id="$(python3 scripts/build_settings.py DEVELOPMENT_TEAM)"
if [[ -z "$team_id" ]]; then
  echo "Set DEVELOPMENT_TEAM in Config/Local.xcconfig first (see Local.xcconfig.example)." >&2
  exit 1
fi

build_number="$(date -u +%Y%m%d.%H%M)"
work_dir="$(mktemp -d)"
archive_path="$work_dir/Hassonic-$build_number.xcarchive"
export_options="$work_dir/ExportOptions.plist"

signing="<key>signingStyle</key>
    <string>automatic</string>"
if [[ "$scheme" == "Hassonic Public" ]]; then
  app_id="$(python3 -c 'import sys; sys.path.insert(0, "scripts"); from build_settings import xcconfig_value; print(xcconfig_value("APP_BUNDLE_ID", "Public.xcconfig"))')"
  signing="<key>signingStyle</key>
    <string>manual</string>
    <key>signingCertificate</key>
    <string>Apple Distribution</string>
    <key>provisioningProfiles</key>
    <dict>
        <key>$app_id</key>
        <string>AppStore $app_id</string>
        <key>$app_id.Widgets</key>
        <string>AppStore $app_id.Widgets</string>
    </dict>"
fi

cat > "$export_options" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>app-store-connect</string>
    <key>destination</key>
    <string>$destination</string>
    <key>teamID</key>
    <string>$team_id</string>
    $signing
</dict>
</plist>
PLIST

auth=()
if [[ -n "${ASC_KEY_PATH:-}" && -n "${ASC_KEY_ID:-}" && -n "${ASC_ISSUER_ID:-}" ]]; then
  auth=(-authenticationKeyPath "$ASC_KEY_PATH" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
fi

echo "Building $scheme ($configuration) $build_number"

xcodegen generate

# Set on the command line rather than with agvtool, so the app and the widget
# extension get the same number without touching project.yml.
xcodebuild archive \
  -project Hassonic.xcodeproj \
  -scheme "$scheme" \
  -configuration "$configuration" \
  -destination 'generic/platform=iOS' \
  -archivePath "$archive_path" \
  -allowProvisioningUpdates \
  ${auth[@]+"${auth[@]}"} \
  CURRENT_PROJECT_VERSION="$build_number"

xcodebuild -exportArchive \
  -archivePath "$archive_path" \
  -exportOptionsPlist "$export_options" \
  -exportPath "$work_dir/export" \
  -allowProvisioningUpdates \
  ${auth[@]+"${auth[@]}"}

if [[ "$destination" == export ]]; then
  echo "Exported build $build_number to $work_dir/export, not uploaded."
else
  echo "Uploaded build $build_number. It shows up in TestFlight once App Store Connect finishes processing it."
fi
