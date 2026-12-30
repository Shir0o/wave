#!/usr/bin/env bash
# Temporary: walks through the Health Connect request and prints what is on screen.
APK="$1"
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_DRIVER_STARTUP_TIMEOUT=120000
adb shell settings put global hide_error_dialogs 1
adb install -r "$APK" || exit 1
step() {
  printf 'appId: com.twang.wave\n---\n%b\n' "$2" > /tmp/f.yaml
  echo "== $1"
  maestro test /tmp/f.yaml 2>&1 | grep -i "COMPLETED\|FAILED\|WARN\|SKIP" | tail -5
  sleep 3
  maestro hierarchy 2>/dev/null | grep -E '"(text|accessibilityText|hintText|checked|resource-id)" : "[^"]+"' | grep -v 'checked" : "false"' | grep -v systemui | sort | uniq -c | cut -c1-200
}
step setup '- launchApp:\n    clearState: true\n    permissions:\n      all: unset\n- extendedWaitUntil:\n    visible: "Ride your hydration wave."\n    timeout: 60000\n- scrollUntilVisible:\n    element: "Dive in"\n    direction: DOWN'
perms() { adb shell dumpsys package com.twang.wave | grep "permission.health" | grep granted; }
echo "== granted before"; perms
for p in READ_STEPS READ_WEIGHT WRITE_NUTRITION READ_HYDRATION WRITE_HYDRATION; do adb shell pm revoke com.twang.wave android.permission.health.$p; done
echo "== after revoke"; perms
adb shell am start -n com.twang.wave/.MainActivity; sleep 15
step ask '- tapOn:\n    text: "Sync to Health Connect"\n    index: 1'
step getstarted '- tapOn:\n    text: "Get started"\n    optional: true'
step scroll '- scrollUntilVisible:\n    element:\n      id: ".*:id/settingslib_main_switch_bar"\n    direction: DOWN\n    optional: true'
step all '- tapOn:\n    id: ".*:id/settingslib_main_switch_bar"\n    optional: true'
step allow '- tapOn:\n    id: ".*:id/allow"\n    optional: true'
perms
step dive '- tapOn:\n    text: "Dive in"\n    optional: true'
step settings '- tapOn:\n    text: "Settings"\n    optional: true'
true
