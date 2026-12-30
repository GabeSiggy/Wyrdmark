#!/usr/bin/env bash
# JP1–2. From a freshly imported repo root, set GODOT to the Godot 4.8 binary.
set -eu
GODOT="${GODOT:-godot}"
logs=$(mktemp -d)
echo "Combined trial logs $logs"
flags=(--first-person --room=senan --lockkeeper --channel-keeper)
scene=res://scenes/salt_court_trial.tscn

solo() {
    timeout 150 "$GODOT" --headless --fixed-fps 60 --path . "$scene" -- "${flags[@]}" "$@" > "$logs/$1.log" 2>&1
}
pair() {
    local name=$1 port=$2 class=$3 host result=0
    shift 3
    local args=(--headless --path . -- "--port=$port" "--autotest=$name" "--class=$class" "$@")
    timeout 130 "$GODOT" "${args[@]}" --host --name=Host > "$logs/$name-host.log" 2>&1 &
    host=$!
    sleep 3
    timeout 130 "$GODOT" "${args[@]}" --join=127.0.0.1 --name=Friend > "$logs/$name-guest.log" 2>&1 || result=1
    wait "$host" || result=1
    return "$result"
}
trap 'grep -hE "FAIL|ERROR|LAB |PEER |WARN |OBSERVED |timed out" "$logs"/*.log || true' EXIT
solo --autotest=keeper_lab --class=knight
solo --autotest=brute_east --class=wreck_captain --keeper-nav --keeper-north
pair keeper_guest 24962 barrow_knight --first-person
pair brute_east_party 24963 wreck_captain "${flags[@]}" --keeper-nav --keeper-north
if grep -qE "FAIL|ERROR|timed out" "$logs"/*.log; then exit 1; fi
echo "Joint trial passed"
