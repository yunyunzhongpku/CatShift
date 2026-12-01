#!/bin/bash
set -euo pipefail

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
build_dir="$project_dir/build"
archive_name="CatShift-macOS-arm64.zip"
signing_identity="${CATSHIFT_SIGNING_IDENTITY:--}"
build_archive=true

if [[ "${1:-}" == "--app-only" ]]; then
    build_archive=false
    shift
fi
if [[ "$#" -ne 0 ]]; then
    printf 'Usage: %s [--app-only]\n' "$0" >&2
    exit 2
fi
if [[ "$(uname -s)" != Darwin ]]; then
    printf 'CatShift requires macOS and Xcode Command Line Tools to build.\n' >&2
    exit 1
fi

sdk_path="$(/usr/bin/xcrun --sdk macosx --show-sdk-path)"
mkdir -p -- "$build_dir"
staging="$(mktemp -d "$build_dir/.catshift.XXXXXXXX")"
app="$staging/CatShift.app"
final_app="$build_dir/CatShift.app"

cleanup() {
    if [[ -e "$staging/previous.app" && ! -e "$final_app" ]]; then
        mv -- "$staging/previous.app" "$final_app" || return
    fi
    rm -rf -- "$staging"
}
trap cleanup EXIT

mkdir -p -- "$app/Contents/MacOS" "$app/Contents/Resources" "$build_dir/module-cache"
cp -- "$project_dir/Info.plist" "$app/Contents/Info.plist"
if [[ -d "$project_dir/Resources" ]]; then
    /usr/bin/ditto --norsrc "$project_dir/Resources" "$app/Contents/Resources"
fi
if [[ -f "$app/Contents/Resources/AppIcon.icns" ]]; then
    /usr/libexec/PlistBuddy -c 'Add :CFBundleIconFile string AppIcon.icns' "$app/Contents/Info.plist"
fi

/usr/bin/xcrun --sdk macosx swiftc \
    -sdk "$sdk_path" \
    -target arm64-apple-macos13.0 \
    -swift-version 5 \
    -module-cache-path "$build_dir/module-cache" \
    -module-name CatShift \
    -O \
    "$project_dir"/Sources/*.swift \
    -o "$app/Contents/MacOS/CatShift"

/usr/bin/codesign --force --sign "$signing_identity" --timestamp=none \
    --entitlements "$project_dir/Entitlements.plist" "$app"
/usr/bin/codesign --verify --deep --strict "$app"
/usr/bin/codesign --display --entitlements - --xml "$app" > "$staging/signed-entitlements.plist"

entitlements="$staging/signed-entitlements.plist"
sandbox_state="$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.app-sandbox' "$entitlements")"
if [[ "$sandbox_state" != true ]]; then
    printf 'The signed app does not enable App Sandbox.\n' >&2
    exit 1
fi
for network_key in com.apple.security.network.client com.apple.security.network.server; do
    if /usr/libexec/PlistBuddy -c "Print :$network_key" "$entitlements" >/dev/null 2>&1; then
        printf 'Unexpected network entitlement in the signed app (%s).\n' "$network_key" >&2
        exit 1
    fi
done

if "$build_archive"; then
    /usr/bin/ditto -c -k --norsrc --keepParent "$app" "$staging/$archive_name"
    /usr/bin/unzip -tq "$staging/$archive_name" >/dev/null
fi

if [[ -e "$final_app" ]]; then
    mv -- "$final_app" "$staging/previous.app"
fi
mv -- "$app" "$final_app"
printf '%s\n' "$final_app"
if "$build_archive"; then
    mv -f -- "$staging/$archive_name" "$build_dir/$archive_name"
    printf '%s\n' "$build_dir/$archive_name"
fi
