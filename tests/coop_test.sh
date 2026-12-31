#!/usr/bin/env bash
# Online co-op checks (spec N26), with no windows, on this machine. Run from the project folder:
#   bash tests/coop_test.sh        host + 1 friend: joining, the dungeon, hits, warnings, heals, loot, wipes
#   bash tests/coop_test.sh full   host + 4 friends + a 6th who must be refused; same start, same gates
#   bash tests/coop_test.sh boss   host + 1 friend: the bosses' group moves reach both screens
#   bash tests/coop_test.sh bog    host + 1 friend in Wispmire: its bosses, wisps and bargains on both screens
#   bash tests/coop_test.sh moor   host + 1 friend in Cairnmoor: shared events, weather and rewards
#   bash tests/coop_test.sh oran   host + 1 friend against Oran (or dahan): townsfolk, toll, wave, sea and ropes
#   bash tests/coop_test.sh salt   (and salt2) host + 4 friends in the Salt Court: a start, every boss, the sea, bringing bosses back
#   bash tests/coop_test.sh exit   host + 1 friend: "Exit to hub" as a friend and as the leader
#   bash tests/coop_test.sh fetch  host + 1 friend: nobody is left at the start when the leader goes to a boss
#   bash tests/coop_test.sh restart host + 1 friend: the leader starts a dungeon again from inside it, the friend gets real bosses
#   bash tests/coop_test.sh slow   host + 1 friend: nobody is dropped during a slow loading screen
#   bash tests/coop_test.sh run    host + 4 friends play all of Saltgrave (several minutes, not in check.sh)
# Exit code 0 means every copy passed. Set GODOT=/path/to/godot if it isn't on your PATH.
GODOT="${GODOT:-godot}"
# Each check has its own port and log folder, so they can run at the same time.
LOGS=/tmp/wyrdmark_coop_${1:-duo}
case "$1" in glass) PORT=24751 ;; tidebound) PORT=24694 ;; full) PORT=24681 ;; moor) PORT=24682 ;; exit) PORT=24683 ;; boss) PORT=24684 ;; bog) PORT=24685 ;; oran) PORT=24686 ;; dahan) PORT=24687 ;; run) PORT=24688 ;; slow) PORT=24689 ;; salt) PORT=24690 ;; salt2) PORT=24691 ;; fetch) PORT=24692 ;; restart) PORT=24693 ;; *) PORT=24680 ;; esac
mkdir -p $LOGS
rm -f $LOGS/*.log
run() { "$GODOT" --headless --path . -- --port=$PORT "$@" > "$LOGS/$NAME.log" 2>&1 & PIDS+=($!); }
PIDS=()
if [ "$1" = "keeper" ]; then
  PORT=24842
  NAME=host run --autotest=keeper_guest --host --name=Host --class=barrow_knight
  sleep 2
  NAME=friend run --autotest=keeper_guest --join=127.0.0.1 --name=Friend --class=barrow_knight
elif [ "$1" = "watch" ]; then
  PORT=24977
  NAME=host run --autotest=watch_party --street-watch --host --name=Host
  sleep 3
  NAME=friend run --autotest=watch_party --join=127.0.0.1 --name=Friend
elif [ "$1" = "glass" ]; then
  NAME=host run --autotest=glass_party --host --name=Host --class=wreck_captain
  sleep 2
  NAME=friend run --autotest=glass_party --join=127.0.0.1 --name=Friend --class=stormcaller
elif [ "$1" = "camera" ]; then
  PORT=24849
  NAME=host run --autotest=party_camera --host --name=Host --class=barrow_knight --first-person --knight-contact
  sleep 3
  for c in wreck_captain stormcaller ogham_seer grief_binder; do
    options=()
    if [[ $c == stormcaller || $c == grief_binder ]]; then options+=(--first-person); fi
    NAME="$c" run --autotest=party_camera --join=127.0.0.1 --name="$c" --class="$c" "${options[@]}"
  done
elif [ "$1" = "tidebound" ]; then
  NAME=host run --autotest=coop_tidebound --host --name=Host --class=wreck_captain
  sleep 2
  NAME=friend run --autotest=coop_tidebound --join=127.0.0.1 --name=Friend --class=grief_binder
elif [ "$1" = "full" ]; then
  # --start=roll: the start is rolled as in a real run, instead of the beach that tests use.
  NAME=host run --autotest=coop_full --start=roll --host --name=Host
  sleep 2
  for i in 1 2 3 4; do NAME=friend$i run --autotest=coop_full --start=roll --join=127.0.0.1 --name=Friend$i; done
  sleep 3
  NAME=sixth run --autotest=coop_full --join=127.0.0.1 --name=Sixth --sixth
elif [ "$1" = "run" ]; then
  NAME=host run --autotest=coop_run --start=roll --host --name=Host --class=barrow_knight
  sleep 4
  i=0
  for c in ogham_seer stormcaller stormcaller ogham_seer; do
    i=$((i + 1)); NAME=friend$i run --autotest=coop_run --start=roll --join=127.0.0.1 --name=Friend$i --class=$c
  done
elif [ "$1" = "moor" ]; then
  NAME=host run --autotest=coop_moor --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop_moor --join=127.0.0.1 --name=Friend
elif [ "$1" = "boss" ]; then
  NAME=host run --autotest=coop_boss --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop_boss --join=127.0.0.1 --name=Friend
elif [ "$1" = "bog" ]; then
  NAME=host run --autotest=coop_bog --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop_bog --join=127.0.0.1 --name=Friend
elif [ "$1" = "oran" ] || [ "$1" = "dahan" ]; then
  NAME=host run --autotest=coop_salt --room=$1 --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop_salt --room=$1 --join=127.0.0.1 --name=Friend
elif [ "$1" = "salt" ] || [ "$1" = "salt2" ]; then
  # Two halves, because all seven bosses take over five minutes.
  [ "$1" = "salt" ] && PART=1/2 || PART=2/2
  NAME=host run --autotest=coop_city --part=$PART --host --name=Host --class=barrow_knight
  sleep 2
  for i in 1 2 3 4; do
    case $i in 1) C=ogham_seer ;; 2) C=stormcaller ;; 3) C=barrow_knight ;; *) C=stormcaller ;; esac
    NAME=friend$i run --autotest=coop_city --part=$PART --join=127.0.0.1 --name=Friend$i --class=$C
  done
elif [ "$1" = "exit" ]; then
  NAME=host run --autotest=coop_exit --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop_exit --join=127.0.0.1 --name=Friend
elif [ "$1" = "fetch" ]; then
  NAME=host run --autotest=coop_fetch --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop_fetch --join=127.0.0.1 --name=Friend
elif [ "$1" = "restart" ]; then
  NAME=host run --autotest=coop_restart --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop_restart --join=127.0.0.1 --name=Friend
elif [ "$1" = "slow" ]; then
  NAME=host run --autotest=coop_slow --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop_slow --join=127.0.0.1 --name=Friend
else
  NAME=host run --autotest=coop --host --name=Host
  sleep 2
  NAME=friend run --autotest=coop --join=127.0.0.1 --name=Friend
fi
FAIL=0
for p in "${PIDS[@]}"; do wait $p || FAIL=1; done
# D34: everyone must see the same pack members.
[ "$(grep -h "^packs: " $LOGS/*.log | sort -u | wc -l)" -le 1 ] || { echo "  FAIL the packs differ between players"; FAIL=1; }
# D40: and the same starting spot.
[ "$(grep -h "^start: " $LOGS/*.log | sort -u | wc -l)" -le 1 ] || { echo "  FAIL the starts differ between players"; FAIL=1; }
# RS8: and the same numbers on the results screen.
[ "$(grep -h "^results: " $LOGS/*.log | sort -u | wc -l)" -le 1 ] || { echo "  FAIL the results differ between players"; FAIL=1; }
grep -hE "ok  |FAIL|failed|timed out|enemies in|SCRIPT ERROR|^ERROR" $LOGS/*.log
if grep -q 'ERROR: Unable to send packet on channel' "$LOGS"/*.log; then FAIL=1; fi
[ $FAIL -eq 0 ] && echo "ALL PASSED" || echo "SOMETHING FAILED (logs in $LOGS)"
exit $FAIL
