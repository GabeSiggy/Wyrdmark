# Salt Court regressions • REVIEW

chatgpt/salt-regressions stacks on Forge #171 at 65569fa3cfc3fdc61f303d0c562f7a1bf21d2a74 for review against chatgpt/sandbox. No merge. Reproduced all four failures from workflow 52835541278.

The NB30 test teleported once every seven ticks, spending more than four seconds stationary during the cast. Real left and right movement now covers the whole song. The stationary control still sleeps. No change to Lullaby.
On the last client frame after going offline Oran and Dahan ticked authority timers they never owned. BossBase now retains the remote role through the engagement. No network payload change.

Godot 4.8 Linux, two local ENet processes for each co-op check. All passed after the change.

    LOGS=/tmp/fixed JOBS=2 bash tests/check.sh salt-nine salt-nine-five coop-oran coop-dahan

Next check Steam disconnect on Windows. Do not promote a package from this branch.
