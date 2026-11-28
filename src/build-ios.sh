#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

flutter pub get
flutter build ios --release --no-codesign

mkdir -p dist
staging_dir="$(mktemp -d "$PWD/dist/ipa.XXXXXX")"
trap 'rm -rf "$staging_dir"' EXIT

mkdir "$staging_dir/Payload"
cp -R build/ios/iphoneos/Runner.app "$staging_dir/Payload/"
(
    cd "$staging_dir"
    zip -r -y C-Real.ipa Payload
)
mv "$staging_dir/C-Real.ipa" dist/C-Real.ipa
