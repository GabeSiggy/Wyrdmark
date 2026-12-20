#!/usr/bin/env bash
# Online co-op checks (spec N26), with no windows, on this machine. Run from the project folder:
#   bash tests/coop_test.sh        host + 1 friend: joining, the dungeon, hits, warnings, heals, loot, wipes
#   bash tests/coop_test.sh trio   host + 2 friends + a 4th who must be refused
# Exit code 0 means every copy passed. Set GODOT=/path/to/godot if it isn't on your PATH.
GODOT="${GODOT:-godot}"
LOGS=/tmp/wyrdmark_coop
mkdir -p $LOGS
rm -f $LOGS/*.log
run() { "$GODOT" --headless --path . -- "$@" > "$LOGS/$NAME.log" 2>&1 & PIDS+=($!); }
PIDS=()
if [ "$1" = "trio" ]; then
  NAME=host run --autotest=coop_trio --host --name=Host
  sleep 2
  NAME=friend1 run --autotest=coop_trio --join=127.0.0.1 --name=Friend1
  NAME=friend2 run --autotest=coop_trio --join=127.0.0.1 --name=Friend2
  sleep 3
  NAME=fourth run --autotest=coop_trio --join=127.0.0.1 --name=Fourth --fourth
else
  NAME=host run --autotest=coop --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop --join=127.0.0.1 --name=Friend
fi
FAIL=0
for p in "${PIDS[@]}"; do wait $p || FAIL=1; done
grep -hE "ok  |FAIL|failed|timed out|enemies in|SCRIPT ERROR|^ERROR" $LOGS/*.log
[ $FAIL -eq 0 ] && echo "ALL PASSED" || echo "SOMETHING FAILED (logs in $LOGS)"
exit $FAIL
