#!/bin/bash
set -euo pipefail

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
build_dir="$project_dir/build"
archive_name="CatShift-macOS-arm64.zip"
signing_identity="${CATSHIFT_SIGNING_IDENTITY:-}"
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

# An explicit override is useful for CI. Keep a developer's normal identity local to this checkout.
if [[ -z "$signing_identity" && -e "$project_dir/.git" ]]; then
    if signing_identity="$(git -C "$project_dir" config --local --get catshift.signingIdentity)"; then
        if [[ -z "$signing_identity" ]]; then
            echo "Empty catshift.signingIdentity" >&2
            exit 1
        fi
    else
        status=$?
        [[ "$status" == 1 ]] || exit "$status"
    fi
fi
signing_identity="${signing_identity:--}"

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

# Check the new build against the previous certificate-signed copy before replacing it.
if [[ -d "$final_app" ]]; then
    previous_signature="$(/usr/bin/codesign --display --verbose=2 "$final_app" 2>&1)"
    if ! /usr/bin/grep -qx 'Signature=adhoc' <<< "$previous_signature"; then
        /usr/bin/codesign --display -r- "$final_app" > "$staging/previous-requirements.txt" 2>&1
        requirement="$(/usr/bin/sed -n -e 's/^# //' -e 's/^designated => //p' "$staging/previous-requirements.txt")"
        if [[ -z "$requirement" ]] || ! /usr/bin/codesign --verify --strict "-R=$requirement" "$app"; then
            echo "The update does not satisfy the existing app's signing requirement. Check catshift.signingIdentity." >&2
            exit 1
        fi
    fi
fi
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
