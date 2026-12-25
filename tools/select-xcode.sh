#!/bin/sh
# Selects the Xcode for CI. GitHub's two pools of Macs carry different ones.
set -eu
for app in /Applications/Xcode_27.2.app /Applications/Xcode_26.6.app; do
  if [ -d "$app" ]; then
    sudo xcode-select -s "$app/Contents/Developer"
    xcodebuild -version
    exit 0
  fi
done
echo "::error::No known Xcode on this runner. Update tools/select-xcode.sh to one of these:"
ls -d /Applications/Xcode*.app
exit 1
