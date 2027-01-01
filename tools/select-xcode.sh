#!/bin/sh
# Selects the newest released Xcode for CI. GitHub's two pools of Macs carry different ones:
# xcode-27 has Xcode 27, macos-26 stops at 26.6. Releases need 27 (see release.yml).
set -eu
# Symlinks are skipped: a version-named one can point at a release candidate.
app=$(for a in /Applications/Xcode_*.app; do [ -L "$a" ] || printf '%s\n' "$a"; done |
  grep -E 'Xcode_(26\.6|(2[7-9]|[3-9][0-9])(\.[0-9]+)*)\.app$' | sort -V | tail -1)
if [ -z "$app" ]; then
  echo "::error::No known Xcode on this runner. Update tools/select-xcode.sh to one of these:"
  ls -d /Applications/Xcode*.app
  exit 1
fi
sudo xcode-select -s "$app/Contents/Developer"
xcodebuild -version
