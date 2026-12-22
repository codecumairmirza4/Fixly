#!/bin/sh
# Starts local Firebase with fresh test accounts. Ctrl+C stops it and clears data.
# Then run: flutter run --dart-define=FIXLY_EMULATOR=true
cd "$(dirname "$0")/.." || exit 1
export JAVA_HOME="${JAVA_HOME:-/Applications/Android Studio.app/Contents/jbr/Contents/Home}"
export PATH="$JAVA_HOME/bin:$PATH"
exec firebase emulators:exec --only auth,firestore --project demo-fixly \
  'node functions/test/seed.cjs && tail -f /dev/null'
