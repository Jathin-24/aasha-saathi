#!/bin/sh
# Generate Flutter's version-matched Android and Web scaffolding locally.
# This script intentionally does not check in generated platform folders.
set -eu
command -v flutter >/dev/null 2>&1 || { echo "Flutter SDK is required. Install Flutter and add it to PATH." >&2; exit 1; }
flutter create . --project-name aasha_saathi --org in.aashasaathi --platforms=android,web
cp deployment/android/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
# record and current Android notification plugins require Android API 23+.
if [ -f android/app/build.gradle.kts ]; then
  sed -i.bak 's/minSdk = flutter.minSdkVersion/minSdk = 23/' android/app/build.gradle.kts
  rm -f android/app/build.gradle.kts.bak
elif [ -f android/app/build.gradle ]; then
  sed -i.bak 's/minSdkVersion flutter.minSdkVersion/minSdkVersion 23/' android/app/build.gradle
  rm -f android/app/build.gradle.bak
fi
flutter pub get
printf '\nPlatform scaffolding generated. Next run: flutter analyze && flutter test\n'
