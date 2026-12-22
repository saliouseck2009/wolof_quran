#!/bin/sh
# Sends the debug symbols of a store archive to Crashlytics, so native iOS
# crashes show function names. Never fails the build: without it, crashes
# are still reported.
[ "$ACTION" = "install" ] || exit 0
[ "$PLATFORM_NAME" = "iphoneos" ] || exit 0

APP_ID="1:941281126306:ios:116b9dae4d4595a6d834fb"
DSYM="$DWARF_DSYM_FOLDER_PATH/$DWARF_DSYM_FILE_NAME"
TOOL=""
for root in "${BUILD_DIR%/Build/*}" "$SRCROOT/../build/ios" "$HOME/Library/Developer/Xcode/DerivedData"; do
  [ -d "$root" ] || continue
  TOOL=$(find "$root" -maxdepth 7 -path '*firebase-ios-sdk/Crashlytics/upload-symbols' -print -quit 2>/dev/null)
  [ -n "$TOOL" ] && break
done

if [ -z "$TOOL" ] || [ ! -d "$DSYM" ]; then
  echo "warning: Crashlytics symbols not sent (tool or dSYM not found)"
  exit 0
fi
"$TOOL" -ai "$APP_ID" -p ios "$DSYM" || echo "warning: Crashlytics symbols not sent"
exit 0
