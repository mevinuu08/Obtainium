#!/usr/bin/env bash
# Presses the real Android install prompt: Cancel three times, then Install.
want=(Cancel Cancel Cancel Install)
for w in "${want[@]}"; do
  for _ in $(seq 1 1200); do
    if ! adb shell dumpsys window 2>/dev/null | grep mCurrentFocus | grep -qi packageinstaller; then sleep 0.5; continue; fi
    adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
    xml=$(adb shell cat /sdcard/ui.xml 2>/dev/null | tr -d '\r')
    if grep -qi 'packageinstaller' <<<"$xml"; then
      b=$(grep -oiE "text=\"$w\"[^>]*bounds=\"[^\"]*\"" <<<"$xml" | grep -oE '\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]' | head -1)
      if [ -n "$b" ]; then
        read -r x1 y1 x2 y2 <<<"$(tr -c '0-9\n' ' ' <<<"$b")"
        mkdir -p shots; adb exec-out screencap -p > "shots/prompt-$(date +%s)-$w.png"
        adb shell input tap $(((x1+x2)/2)) $(((y1+y2)/2))
        echo "PRESSED $w"
        sleep 2
        break
      fi
    fi
    sleep 0.5
  done
done
