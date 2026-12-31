#!/usr/bin/env bash
set -o pipefail
adb install -r -g build/app/outputs/flutter-apk/app-normal-debug.apk
mkdir -p shots
adb logcat -c; adb logcat > logcat.txt 2>&1 & L=$!
(for i in $(seq 1 40); do sleep 15; adb exec-out screencap -p > "shots/t$(printf %03d $i).png"; done) & C=$!
flag=--no-install
case "$1" in *install_update*|*install_as*|*signing*) flag= ;; esac
case "$1" in *real_prompt*) bash .ci/press_prompts.sh > press.log 2>&1 & P=$! ;; esac
sed -i 's/timeout 600/timeout 330/' tool/e2e.sh
bash tool/e2e.sh --phone $flag --no-enable-impeller 2>&1 | tee e2e.log
rc=$?
[ -n "${P:-}" ] && kill "$P" 2>/dev/null
cat press.log 2>/dev/null
kill $L $C 2>/dev/null
exit $rc
