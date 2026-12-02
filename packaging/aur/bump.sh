#!/usr/bin/env bash
# Points the PKGBUILD in <dir> at Promethee <version>: its Electron and SQLite module versions and every checksum.
# Runs on Arch as a non-root user (makepkg); needs curl, unzip, node, asar and updpkgsums (pacman-contrib).
set -euo pipefail
dir=$1
version=${2:-$(sed -n 's/^pkgver=//p' "$dir/PKGBUILD")}
plist='Promethee.app/Contents/Frameworks/Electron Framework.framework/Versions/A/Resources/Info.plist'
zip=Promethee-$version-arm64.zip

cd "$dir"
# Kept in the PKGBUILD folder, where makepkg looks first: updpkgsums and makepkg won't fetch it again.
[ -e "$zip" ] || curl -fsSL -o "$zip" "https://github.com/promethee-io/Promethee-releases/releases/download/v$version/$zip"
electron=$(unzip -p "$zip" "$plist" | grep -A1 CFBundleVersion | sed -n 's:.*<string>\(.*\)</string>.*:\1:p')
[ -n "$electron" ] || { echo "No Electron version found in $zip" >&2; exit 1; }
# The SQLite module's version is in app.asar's package.json (its sources are fetched from npm).
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unzip -p "$zip" Promethee.app/Contents/Resources/app.asar > "$tmp/app.asar"
sqlite=$(cd "$tmp" && asar extract-file app.asar node_modules/better-sqlite3-multiple-ciphers/package.json &&
  node -p 'require("./package.json").version')
[ -n "$sqlite" ] || { echo "No better-sqlite3-multiple-ciphers version found in $zip" >&2; exit 1; }
sed -i -e "s/^pkgver=.*/pkgver=$version/" -e "s/^_electron=[^ ]*/_electron=$electron/" -e "s/^_sqlite=[^ ]*/_sqlite=$sqlite/" PKGBUILD
updpkgsums >/dev/null
