#!/bin/zsh -l
# Builds the Dalil website (Flutter web) and opens it at http://localhost:8080
# Log: dalil_run.log (next to this file). Close this window to stop the server.
cd "$(dirname "$0")/nazlah_flutter" || exit 1
LOG=../dalil_run.log
{
  echo "START $(date)"
  which flutter && flutter --version
  flutter pub get
  flutter analyze --no-fatal-infos --no-fatal-warnings
  echo "ANALYZE_EXIT $?"
  flutter build web --release
  echo "BUILD_EXIT $?"
} > "$LOG" 2>&1
if [ -f build/web/index.html ]; then
  echo "SERVING http://localhost:8080" >> "$LOG"
  (sleep 2; open "http://localhost:8080") &
  cd build/web && python3 -m http.server 8080
else
  echo "Build failed — see dalil_run.log"
fi
