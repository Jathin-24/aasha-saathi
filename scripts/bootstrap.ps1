$ErrorActionPreference = 'Stop'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter SDK is required. Install Flutter and add flutter/bin to PATH.'
}
flutter create . --project-name aasha_saathi --org in.aashasaathi --platforms=android,web
Copy-Item -Force 'deployment/android/AndroidManifest.xml' 'android/app/src/main/AndroidManifest.xml'
$kts = 'android/app/build.gradle.kts'
$groovy = 'android/app/build.gradle'
if (Test-Path $kts) {
  $content = Get-Content $kts -Raw
  $content = $content -replace 'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 23'
  Set-Content -Path $kts -Value $content -NoNewline
} elseif (Test-Path $groovy) {
  $content = Get-Content $groovy -Raw
  $content = $content -replace 'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 23'
  Set-Content -Path $groovy -Value $content -NoNewline
}
if (Test-Path 'test/widget_test.dart') { Remove-Item 'test/widget_test.dart' -Force }
flutter pub get
Write-Host 'Platform scaffolding generated. Next: flutter analyze; flutter test; flutter test integration_test.'
