# Party departures · BLOCKED · P0 Day 1

N7 and N26 in specs/online-coop/spec.md. Branch chatgpt/party-departures from chatgpt/sandbox 1c2083b. Independent of #134. The director needs reliable parties before accepting first person play.

Code fb6e92094361115a6844d75b115470f42825a8be batches the remaining roster broadcast at the end of the poll and guards against session replacement. Local roster removal remains immediate. No protocol change. Godot 4.8 stable 6b1d9928d on Windows loopback. No extra assets. Tested with the floor patch from #134 present.

- Baseline bash tests/coop_test.sh salt reported success with 12 host ENet send errors including net.gd:374. Earlier salt2 logs also had 12.
- bash tests/departures.sh passed. Four guests disconnect in one host pause, then in a separate run wait for each prior departure. Both host rosters returned to one. The script checks raw logs.
- bash tests/coop_test.sh salt and salt2 passed gameplay assertions after the change, but still logged six and one host send errors respectively. The first host log no longer showed the GDScript disconnect callback. Counts depend on timing. Do not treat the green output as a clean exit.

Next isolate transport relay traffic from game RPCs during a loaded scene teardown. Compare ordered and grouped exits in the campaign itself. Keep guest-to-guest state delivery working. Require clean logs, remaining guest updates and the full suite before review. No Steam or internet test yet.
