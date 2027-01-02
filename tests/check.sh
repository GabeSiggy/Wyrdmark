#!/usr/bin/env bash
# Runs the project's checks. Use this before opening a pull request; GitHub runs the same file.
#   bash tests/check.sh              everything: unit tests, self-playing tests, online co-op
#   bash tests/check.sh unit         only the unit tests (a few seconds)
#   bash tests/check.sh dungeon hub  only the self-playing tests with these names
# Set GODOT=/path/to/godot if it isn't on your PATH, and JOBS=2 to run fewer at once.
#
# A test fails if it exits with an error, runs out of time, prints a script error or asks for a
# missing file. Godot
# keeps going after a script error, so the exit code alone can't be trusted.
# Every test gets its own empty save folder, so nothing here can touch your real save.
cd "$(dirname "$0")/.." || exit 1
export GODOT="${GODOT:-godot}"
export LOGS="${LOGS:-/tmp/wyrdmark_checks}"
JOBS="${JOBS:-4}"
rm -rf "$LOGS" && mkdir -p "$LOGS"

BARROW=res://scenes/saltgrave_barrow.tscn
YARD=res://scenes/training_yard.tscn
HOLLOW=res://scenes/wispmire_hollow.tscn
# name | scene | test and its settings
TESTS="
glassmere-life|res://prototypes/glassmere/glassmere.tscn|--autotest=glassmere --life
briar-hart|res://tests/boss_room.tscn|--autotest=briar_hart --first-person --class=stormcaller
nessa|res://tests/boss_room.tscn|--autotest=nessa --first-person --class=stormcaller
orchardist|res://tests/boss_room.tscn|--autotest=orchardist --first-person --class=stormcaller
hollow-kiln|res://tests/boss_room.tscn|--autotest=hollow_kiln --first-person --class=stormcaller
widow|res://tests/boss_room.tscn|--autotest=widow --first-person --class=stormcaller
queen|res://tests/boss_room.tscn|--autotest=queen --first-person --class=stormcaller
glassmere-ways|res://prototypes/glassmere/glassmere.tscn|--autotest=glassmere --check
street-watch|res://prototypes/street_watch/watch.tscn|--autotest=street_watch --first-person --class=barrow_knight
watch-routes|res://prototypes/street_watch/watch.tscn|--autotest=watch_routes --start=shingle
forge-court|res://tools/creative/workshop.tscn|--autotest=workshop --forge=glassmere --verify-court
forge-arena-edit|res://tools/creative/workshop.tscn|--autotest=workshop --forge=glassmere --verify-arena-edit
forge-dressings|res://tools/creative/workshop.tscn|--autotest=workshop --forge=dressings --verify-dressings
action-binder|$YARD|--autotest=action --class=grief_binder
binder|$YARD|--autotest=binder --class=grief_binder
forge-combat|res://tools/creative/workshop.tscn|--autotest=workshop --forge=glassmere --verify-combat
action-captain|$YARD|--autotest=action --class=wreck_captain
captain|$YARD|--autotest=captain --class=wreck_captain
action-knight|$YARD|--autotest=action --class=barrow_knight
action-seer|$YARD|--autotest=action --class=ogham_seer
action-storm|$YARD|--autotest=action --class=stormcaller
dungeon|$BARROW|--autotest=dungeon
dungeon-knight|$BARROW|--autotest=dungeon --class=barrow_knight
dungeon-seer|$BARROW|--autotest=dungeon --class=ogham_seer
dungeon-five|$BARROW|--autotest=dungeon --party=5
hollow|$HOLLOW|--autotest=wispmire
hollow-knight|$HOLLOW|--autotest=wispmire --class=barrow_knight
hollow-seer|$HOLLOW|--autotest=wispmire --class=ogham_seer
hollow-five|$HOLLOW|--autotest=wispmire --party=5
bog-moves|$HOLLOW|--autotest=bog_moves
bog-moves-three|$HOLLOW|--autotest=bog_moves --party=3
group-moves|$BARROW|--autotest=group_moves --party=3
fixes|$BARROW|--autotest=fixes
marks|$BARROW|--autotest=marks --mark=7 --affixes=hardened,rallying,runeburst,wyrdfall,downpour
models|$BARROW|--autotest=models
bosses|$BARROW|--autotest=bosses
unwriting|$BARROW|--autotest=unwriting
classes-knight|$YARD|--autotest=classes --class=barrow_knight
classes-seer|$YARD|--autotest=classes --class=ogham_seer
pool-stormcaller|$YARD|--autotest=pool --class=stormcaller
pool-knight|$YARD|--autotest=pool --class=barrow_knight
pool-seer|$YARD|--autotest=pool --class=ogham_seer
bog|$YARD|--autotest=bog
builds|$YARD|--autotest=builds
gear-stormcaller|$YARD|--autotest=gear --class=stormcaller
gear-knight|$YARD|--autotest=gear --class=barrow_knight
gear-seer|$YARD|--autotest=gear --class=ogham_seer
combos-stormcaller|$YARD|--autotest=bt10 --class=stormcaller
combos-knight|$YARD|--autotest=bt10 --class=barrow_knight
combos-seer|$YARD|--autotest=bt10 --class=ogham_seer
spenders-stormcaller|$YARD|--autotest=spenders --class=stormcaller
spenders-knight|$YARD|--autotest=spenders --class=barrow_knight
balance-knight|$YARD|--autotest=balance_knight --class=barrow_knight
spenders-seer|$YARD|--autotest=spenders --class=ogham_seer
four-storm|$YARD|--autotest=four_spells --four-spells --class=stormcaller
four-knight|$YARD|--autotest=four_spells --four-spells --class=barrow_knight
four-seer|$YARD|--autotest=four_spells --four-spells --class=ogham_seer
four-captain|$YARD|--autotest=four_spells --four-spells --class=wreck_captain
four-binder|$YARD|--autotest=four_spells --four-spells --class=grief_binder
reiver|$YARD|--autotest=reiver --four-spells --first-person --class=stephens_reiver
reiver-fury|$YARD|--autotest=reiver --four-spells --first-person --class=stephens_reiver --fury
controls|$YARD|--autotest=controls
eye-view|$YARD|--autotest=eye_view --class=barrow_knight
eye-seer|$YARD|--autotest=eye_view --class=ogham_seer
eye-captain|$YARD|--autotest=eye_view --class=wreck_captain
eye-binder|$YARD|--autotest=eye_view --class=grief_binder
eye-route-first|$YARD|--autotest=eye_route --class=barrow_knight --first-person
eye-route-third|$YARD|--autotest=eye_route --class=barrow_knight
eye-route-input|$YARD|--autotest=route_input_check --drive --first-person --class=barrow_knight
eye-action-knight|$YARD|--autotest=action --class=barrow_knight --first-person
eye-action-storm|$YARD|--autotest=action --class=stormcaller --first-person
storm-sight|$YARD|--autotest=storm_sight --class=stormcaller --first-person
storm-book|$YARD|--autotest=storm_cast --class=stormcaller --first-person --armory --cast-gestures --spellbook
seer-casts|$YARD|--autotest=storm_cast --class=ogham_seer --first-person --armory --cast-gestures --spellbook
hammer-casts|$YARD|--autotest=storm_cast --class=barrow_knight --first-person --armory --cast-gestures --spellbook --knight-contact --heavy=hammer --wide-cuts --impact-nod
captain-casts|$YARD|--autotest=storm_cast --class=wreck_captain --first-person --armory --cast-gestures --spellbook
storm-cast|$YARD|--autotest=storm_cast --class=stormcaller --first-person
knight-contact|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact
armory-knight|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --armory
heavy-hammer|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=hammer
lab-moon|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=moon --armory --cast-gestures --impact-nod
wide-hammer|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=hammer --armory --cast-gestures --impact-nod --wide-cuts
wide-sword|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=sword --armory --cast-gestures --impact-nod --wide-cuts
relic-gallery|res://tools/review/relic_gallery.tscn|--relic-plates
drop-lanthorn|$YARD|--autotest=relic_drop --first-person --class=stormcaller --lanthorn
drop-lanthorn-seer|$YARD|--autotest=relic_drop --first-person --class=ogham_seer --lanthorn
relic-lanthorn|$YARD|--autotest=storm_cast --class=stormcaller --first-person --relic=22 --armory --cast-gestures
relic-lanthorn-seer|$YARD|--autotest=storm_cast --class=ogham_seer --first-person --relic=22 --armory --cast-gestures
drop-captain|$YARD|--autotest=relic_drop --first-person --class=wreck_captain
drop-seer|$YARD|--autotest=relic_drop --first-person --class=ogham_seer
drop-knight|$YARD|--autotest=relic_drop --first-person --class=barrow_knight
drop-stormcaller|$YARD|--autotest=relic_drop --first-person --class=stormcaller
relic-knells|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --relic=3 --armory --cast-gestures --impact-nod --wide-cuts
relic-autumn|$YARD|--autotest=storm_cast --class=stormcaller --first-person --armory --cast-gestures --relic=10
lab-thorn|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=thorn --armory --cast-gestures --impact-nod
trace-sword|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --contact-trace
trace-close|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --contact-trace --trace-close
trace-close-hammer|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=hammer --contact-trace --trace-close
trace-hammer|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=hammer --contact-trace
heavy-axe|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=axe
heavy-sword|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=sword
heavy-glaive|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=glaive
armory-storm|$YARD|--autotest=storm_cast --class=stormcaller --first-person --armory
armory-captain|$YARD|--autotest=captain --class=wreck_captain --first-person --armory
armory-seer|$YARD|--autotest=action --class=ogham_seer --first-person --armory
armory-binder|$YARD|--autotest=action --class=grief_binder --first-person --armory
relic-wight|$YARD|--autotest=storm_cast --class=ogham_seer --first-person --armory --cast-gestures --relic-wight
relic-seer|$YARD|--autotest=storm_cast --class=ogham_seer --first-person --armory --cast-gestures
relic-binder|$YARD|--autotest=storm_cast --class=grief_binder --first-person --armory --cast-gestures
gesture-storm|$YARD|--autotest=storm_cast --class=stormcaller --first-person --armory --cast-gestures
gesture-captain|$YARD|--autotest=captain --class=wreck_captain --first-person --armory --cast-gestures
gesture-library|$YARD|--autotest=eye_view --class=wreck_captain --first-person --armory --cast-gestures --gesture-library
gesture-seer|$YARD|--autotest=action --class=ogham_seer --first-person --armory --cast-gestures
gesture-binder|$YARD|--autotest=action --class=grief_binder --first-person --armory --cast-gestures
gesture-knight|$YARD|--autotest=knight_contact --class=barrow_knight --first-person --knight-contact --heavy=hammer --cast-gestures
keeper-lab|res://scenes/salt_court_trial.tscn|--autotest=keeper_lab --first-person --room=senan --lockkeeper --channel-keeper --class=barrow_knight
keeper-counter|res://scenes/salt_court_trial.tscn|--autotest=keeper_counter --first-person --room=senan --lockkeeper --channel-keeper --class=barrow_knight --knight-contact
keeper-low|res://scenes/salt_court_trial.tscn|--autotest=keeper_counter --first-person --room=senan --lockkeeper --channel-keeper --class=barrow_knight --knight-contact --low-aim
eye-start|$YARD|--autotest=eye_view --class=stormcaller --first-person
eye-gait|$YARD|--autotest=eye_gait --class=stormcaller --first-person
group-knight|$YARD|--autotest=group --class=barrow_knight
group-seer|$YARD|--autotest=group --class=ogham_seer
mana|$YARD|--autotest=mana
queue|$YARD|--autotest=queue
paths|$YARD|--autotest=paths
notice|$YARD|--autotest=notice
health-bars|$YARD|--autotest=health_bars
settings|$YARD|--autotest=settings
tutorial|$YARD|--autotest=tutorial
weekly|$YARD|--autotest=weekly
yard|$YARD|--autotest=yard
heroes-stormcaller|$YARD|--autotest=heroes --class=stormcaller
heroes-knight|$YARD|--autotest=heroes --class=barrow_knight
heroes-seer|$YARD|--autotest=heroes --class=ogham_seer
visits|res://scenes/runewick.tscn|--autotest=visits
hub|res://scenes/runewick.tscn|--autotest=hub
scenery-runewick|res://scenes/runewick.tscn|--autotest=scenery
combat-look|$YARD|--autotest=combat_look
combat-look-knight|$YARD|--autotest=combat_look --class=barrow_knight
combat-look-seer|$YARD|--autotest=combat_look --class=ogham_seer
scenery-yard|$YARD|--autotest=scenery
scenery-barrow|$BARROW|--autotest=scenery
sleeper|res://assets/sleeper/preview.tscn|--autotest=sleeper --check
start-cave|$BARROW|--autotest=starts --start=cave --party=2
start-reef|$BARROW|--autotest=starts --start=reef --party=3
start-headland|$BARROW|--autotest=starts --start=headland --party=4
start-ship|$BARROW|--autotest=starts --start=ship --party=5
start-camp|$BARROW|--autotest=starts --start=camp --party=5
start-shingle|$BARROW|--autotest=starts --start=shingle
scenery-ship|$BARROW|--autotest=scenery --start=ship
scenery-camp|$BARROW|--autotest=scenery --start=camp
salt-art|res://scenes/salt_court_trial.tscn|--autotest=art_slots
salt-city|res://scenes/salt_court.tscn|--autotest=salt_city
salt-start-shingle|res://scenes/salt_court.tscn|--autotest=salt_starts --start=shingle
salt-start-cave|res://scenes/salt_court.tscn|--autotest=salt_starts --start=cave
salt-start-reef|res://scenes/salt_court.tscn|--autotest=salt_starts --start=reef
salt-start-headland|res://scenes/salt_court.tscn|--autotest=salt_starts --start=headland
salt-start-ship|res://scenes/salt_court.tscn|--autotest=salt_starts --start=ship
salt-start-camp|res://scenes/salt_court.tscn|--autotest=salt_starts --start=camp
admin-1|res://scenes/salt_court.tscn|--autotest=admin --part=1/3
admin-2|res://scenes/salt_court.tscn|--autotest=admin --part=2/3
admin-3|res://scenes/salt_court.tscn|--autotest=admin --part=3/3
salt-walk-1|res://scenes/salt_court.tscn|--autotest=salt_walk --part=1/3
salt-walk-2|res://scenes/salt_court.tscn|--autotest=salt_walk --part=2/3
salt-walk-3|res://scenes/salt_court.tscn|--autotest=salt_walk --part=3/3
tidebound|res://tests/empty_room.tscn|--autotest=tidebound
sluice-flow|res://scenes/salt_court_trial.tscn|--room=senan --lockkeeper --autotest=sluice_flow
sluice-weather|res://scenes/salt_court_trial.tscn|--room=senan --lockkeeper --autotest=sluice_views
lockkeeper|res://scenes/salt_court_trial.tscn|--room=senan --autotest=lockkeeper --lockkeeper --class=wreck_captain
lockkeeper-reverse|res://scenes/salt_court_trial.tscn|--room=senan --autotest=lockkeeper --lockkeeper --class=wreck_captain --reverse-edge
lockkeeper-live|res://scenes/salt_court_trial.tscn|--room=senan --autotest=lockkeeper --lockkeeper --class=wreck_captain --live
salt-senan|res://tests/boss_room.tscn|--autotest=senan
salt-senan-three|res://tests/boss_room.tscn|--autotest=senan --party=3
salt-shipyard|res://tests/boss_room.tscn|--autotest=shipyard
salt-shipyard-four|res://tests/boss_room.tscn|--autotest=shipyard --party=4
salt-nine|res://tests/boss_room.tscn|--autotest=nine
salt-nine-five|res://tests/boss_room.tscn|--autotest=nine --party=5
salt-oran|res://scenes/salt_court_trial.tscn|--autotest=salt_boss --room=oran --rules
salt-oran-five|res://scenes/salt_court_trial.tscn|--autotest=salt_boss --room=oran --rules --party=5
salt-dahan|res://scenes/salt_court_trial.tscn|--autotest=salt_boss --room=dahan --rules
salt-dahan-five|res://scenes/salt_court_trial.tscn|--autotest=salt_boss --room=dahan --rules --party=5
scenery-bog|res://scenes/bog_yard.tscn|--autotest=scenery
scenery-hollow|$HOLLOW|--autotest=scenery
moor|res://scenes/cairnmoor.tscn|--autotest=moor
scenery-moor|res://scenes/cairnmoor.tscn|--autotest=scenery
cosmetics|res://scenes/character_creation.tscn|--autotest=cosmetics
characters|res://scenes/character_select.tscn|--autotest=characters
"

# Words in the log that fail a test. The last one means copies of a mesh lost their places.
export BAD="SCRIPT ERROR|Parse Error|Cannot set a buffer on a Multimesh"

# Runs one command with its own save folder and reports ok or FAIL.
run_one() {
  local name="$1" start=$SECONDS code
  shift
  XDG_DATA_HOME="$LOGS/$name.saves" timeout "${LIMIT:-600}" "$@" > "$LOGS/$name.log" 2>&1
  code=$?
  if [ $code -eq 0 ] && ! grep -qE "$BAD" "$LOGS/$name.log"; then
    echo "ok    $name ($((SECONDS - start))s)"
    return 0
  fi
  echo "FAIL  $name (exit code $code, $((SECONDS - start))s, log $LOGS/$name.log)"
  grep -E "FAIL|$BAD|timed out" -A 2 "$LOGS/$name.log" | head -20 | sed 's/^/        /'
  touch "$LOGS/failed"
}
export -f run_one

want() { [ ${#ONLY[@]} -eq 0 ] || [[ " ${ONLY[*]} " == *" $1 "* ]]; }
ONLY=("$@")

"$GODOT" --headless --path . --import > "$LOGS/import.log" 2>&1
want unit && run_one unit "$GODOT" --headless --path . -s tests/run_tests.gd

while IFS='|' read -r name scene args; do
  [ -n "$name" ] && want "$name" && printf '%s\0' "run_one $name \"\$GODOT\" --headless --fixed-fps 60 --path . $scene -- $args"
done <<< "$TESTS" | xargs -0 -r -P "$JOBS" -I{} bash -c '{}'

# Five camera clients also need exclusive use of their own test port.
want coop-camera && run_one coop-camera bash tests/coop_test.sh camera

# These start several copies of the game that talk to each other in real time, so they run alone.
want coop-departures && run_one coop-departures bash tests/departures.sh
for mode in keeper watch glass tidebound duo full boss bog moor exit oran dahan slow fetch restart salt salt2; do
  want "coop-$mode" && run_one "coop-$mode" bash tests/coop_test.sh $mode
done

[ ! -e "$LOGS/failed" ] && echo "ALL PASSED" && exit 0
echo "SOMETHING FAILED"
exit 1
