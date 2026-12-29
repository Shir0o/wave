#!/usr/bin/env bash
APK="$1"; APP_ID="$2"; OUT=core-check; mkdir -p $OUT
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_DRIVER_STARTUP_TIMEOUT=120000
adb shell settings put global hide_error_dialogs 1
adb install -r "$APK" || exit 1
n=0
snap() { n=$((n+1)); adb exec-out screencap -p > "$OUT/$n-$1.png"; adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull -q /sdcard/ui.xml "$OUT/$n-$1.xml" >/dev/null 2>&1; adb shell dumpsys activity activities | grep -m3 -i "resumed" > "$OUT/$n-$1.txt"; }
tap() { python3 - "$OUT/last.xml" "$1" <<'PY'
import re,sys,subprocess
subprocess.run('adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml '+sys.argv[1]+' >/dev/null 2>&1',shell=True)
x=open(sys.argv[1]).read()
c=[]
for m in re.finditer(r'<node [^>]*>',x):
    t=m.group(0)
    if re.search(sys.argv[2],t):
        b=list(map(int,re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',t).groups())); c.append((b,t))
print(sys.argv[2],len(c))
if c:
    b=c[-1][0]; subprocess.run(f'adb shell input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}',shell=True)
PY
sleep 4; }
adb shell am start -n $APP_ID/.MainActivity; sleep 25
snap setup
adb shell input swipe 500 1500 500 500 300; sleep 2
snap setup-bottom
tap 'class="android.widget.Switch"'; snap ask1
tap 'text="Get started"'; snap ask2
tap '(text|content-desc)="Allow all"'; snap ask3
tap '(text|content-desc)="Allow"'; snap back
sleep 3; snap back2
tap 'content-desc="Dive in"'; sleep 3; snap home
tap 'content-desc="Settings'; snap settings
adb logcat -d | grep -i "FLUTTER_HEALTH\|flutter" > $OUT/log.txt
true
