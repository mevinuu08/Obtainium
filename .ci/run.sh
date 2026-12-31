#!/usr/bin/env bash
set -o pipefail
flag=--no-install
case "$1" in *install_update*) flag= ;; esac
case "$1" in *real_prompt*) bash .ci/press_prompts.sh > press.log 2>&1 & P=$! ;; esac
bash tool/e2e.sh --phone $flag --no-enable-impeller 2>&1 | tee e2e.log
rc=$?
[ -n "${P:-}" ] && kill "$P" 2>/dev/null
cat press.log 2>/dev/null
exit $rc
