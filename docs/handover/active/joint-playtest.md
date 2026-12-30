# JP1–3 • REVIEW • 2026-12-30

Player owner checkpoint on chatgpt/joint-playtest against chatgpt/sandbox 1c2083bebc03d0c4baf706276055453835cd12a4. [Spec](../../../specs/first-person-view/joint-playtest.md). Gabe asked for a joint review. No package or shared branch changes.

Use a fresh topic branch from d13f418135f02307588e1c0d33546e96223bb4a6 for joint testing. Drop the old FP6 overlay. This includes FP8 #145, LK19 af1dd33, #136 party fixes, #134 seam, #125–127 Glassmere, grounding and status, plus #146 guest pose and #147 campaign driver. Exclude superseded #129 and #130. Retained reset cancellation and Brute reset, first-person pitch and floor snap. Took the later LK19B versions of six overlapping lab files. Independent drafts remain open. Do not merge overlapping snapshots together again.

Godot 4.8 on Windows, before #146–147 at 6a6cea66b2b32ca8f48255f014fab19a818ed6e9, both passed

    bash tests/check.sh unit eye-gait knight-contact storm-sight storm-cast eye-route-first eye-action-knight eye-action-storm lockkeeper lockkeeper-reverse lockkeeper-live sluice-flow coop-camera coop-keeper coop-glass coop-departures
    bash tests/check.sh health-bars salt-city visits eye-route-third

After #146–147 at d13f418 the following passed

    bash tests/check.sh keeper-lab keeper-counter knight-contact unit lockkeeper lockkeeper-reverse lockkeeper-live coop-keeper
    bash tests/joint_playtest.sh

Two local ENet pairs saw two warnings, strikes and recoveries in one trial and the Brute, two swept enemies and full kneel in the other. Experimental encounter stays opt-in. No Steam, exact tick parity, full campaign recording or hardware review here.

Next player task is low aim during Senan's kneel. Encounter owner should review north obstruction and gallery late-step damage when the key tooth looks clear. Keep existing timings and default encounter selection.
