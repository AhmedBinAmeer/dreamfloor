#!/usr/bin/env bash
# Runs the commands whose output goes in docs/report/outputs/. Each file
# starts with the exact command. Run from the project root.
set -u
OUT=docs/report/outputs
ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
run() { # run <file> <command...>
  local file="$OUT/$1"; shift
  { echo "\$ $*"; echo; "$@" 2>&1; local rc=$?; echo; echo "[exit code $rc]"; } > "$file"
}
run flutter_test.txt flutter test --reporter expanded
run flutter_analyze.txt flutter analyze
{
  echo '$ flutter test --coverage'
  flutter test --coverage 2>&1 | tail -3
  echo
  echo '$ dart run docs/report/scripts/coverage_summary.dart'
  echo
  dart run docs/report/scripts/coverage_summary.dart 2>&1
} > "$OUT/coverage.txt"
{
  echo '$ flutter build apk --release'
  echo
  flutter build apk --release 2>&1
  echo
  echo "Final APK: build/app/outputs/flutter-apk/app-release.apk"
  ls -l build/app/outputs/flutter-apk/app-release.apk | awk '{printf "Size: %d bytes (%.1f MB)\n", $5, $5/1048576}'
} > "$OUT/build_apk.txt"
if "$ADB" devices | grep -qE "\sdevice$"; then
  DEVICE=$("$ADB" devices | awk '/\tdevice$/{print $1; exit}')
  run integration_test.txt flutter test integration_test --no-uninstall -d "$DEVICE"
  # The test installs a debug build; put the release build back.
  "$ADB" -s "$DEVICE" install -r build/app/outputs/flutter-apk/app-release.apk > /dev/null
else
  printf '$ flutter test integration_test --no-uninstall\n\nSkipped: no device or emulator was connected.\n' > "$OUT/integration_test.txt"
fi
echo ALL-DONE
