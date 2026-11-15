#!/bin/bash
[ "$CLAUDE_CODE_REMOTE" != "true" ] && exit 0   # cloud only
cd "$CLAUDE_PROJECT_DIR" || exit 1
flutter pub get
exit 0
