#!/usr/bin/env bash
# N7. Engine send failures do not affect Godot's exit code. Inspect every log.
set -eu
dir=$(mktemp -d)
echo "Logs in $dir"
for mode in together stagger; do
  pids=()
  for name in Host Friend1 Friend2 Friend3 Friend4; do
    role=--join=127.0.0.1
    if [[ $name == Host ]]; then role=--host; fi
    "${GODOT:-godot}" --headless --path . -- --port=24835 --autotest=departures "$role" "--name=$name" "--$mode" > "$dir/$mode-$name.log" 2>&1 &
    pids+=($!)
    if [[ $name == Host ]]; then sleep 2; fi
  done
  for pid in "${pids[@]}"; do wait "$pid" || exit 1; done
  grep 'failed' "$dir/$mode-"*.log
done
if grep -E 'ERROR:|FAIL' "$dir/"*.log; then exit 1; fi
