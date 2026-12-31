#!/usr/bin/env bash
# N7. Engine send failures do not affect Godot's exit code. Inspect every log.
set -eu
# The optional Salt Court run can overlap the default Yard run.
port=24835
if [[ ${1:-} == --city ]]; then port=24836; fi
dir=$(mktemp -d)
echo "Logs in $dir"
for mode in together stagger drop; do
  pids=()
  for name in Host Friend1 Friend2 Friend3 Friend4; do
    role=--join=127.0.0.1
    if [[ $name == Host ]]; then role=--host; fi
    "${GODOT:-godot}" --headless --path . -- "--port=$port" --autotest=departures "$role" "--name=$name" "--$mode" "$@" > "$dir/$mode-$name.log" 2>&1 &
    pids+=($!)
    if [[ $name == Host ]]; then sleep 2; fi
  done
  failed=0
  for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
  if (( failed )); then
    grep -E 'ERROR:|FAIL|timed out' "$dir/$mode-"*.log || true
    exit 1
  fi
  grep 'failed' "$dir/$mode-"*.log
done
if grep -E 'ERROR:|FAIL' "$dir/"*.log; then exit 1; fi
