# Staff release preview

Branch chatgpt/staff-release starts from c2fd2f9 on PR #167. Weapon Lab
options 7, 8 and 9 use the Stormcaller, Seer and Binder respectively.
The custom relic changes require --armory. The Stormcaller changes also
apply to the standard first-person staff. No tuning or network changes.

Run tests/check.sh with storm-cast, armory-storm, gesture-storm, storm-sight,
eye-action-storm, gesture-seer, gesture-binder, relic-seer, relic-binder and
eye-gait. For footage, run the training yard with --fixed-fps 60 and user
arguments --autotest=storm_cast --first-person --armory --cast-gestures
--blade-film --class=stormcaller. Repeat with ogham_seer and grief_binder.
Encode the 30 fps frames in .godot/staff-film after each run before reuse.
The relic runs are shorter, so exclude stale frames beyond their duration.

The scripted sequence checks charge cancellation, successful release,
alternating attacks, the heavier Spark and Drench. Relic sequences check
three attacks, crown displacement and return. Review against a moving enemy
and in multiplayer separately. The brief trails terminate at the sampled
hit location. They do not track the enemy after damage.

### Tool review for the next animation and spell pass

Ran tools/review/reuse.py from PR #154 at d1f55eb against c2fd2f9..0d951cf.
The path filter grouped hand_arcs.gd under combat and missed effects.
Review it explicitly alongside scripts/combat/hit_look.gd. Ignore unrelated
navigation suggestions from untracked UID files.

The current preview reuses ViewArm bone sockets, the existing combat events,
HitLook._strip and a reusable ImmediateMesh. All ten targeted checks passed
and the Forward+ recordings show the staff head following the grip.
For the next layered impact, compare the native effect with an isolated
EffekseerForGodot4 trial at the same camera and cast timing. Check warning
visibility and frame time with overlapping casts, then verify Windows export
and headless startup before adoption. No plugin was added in this pass.
For competing wrist and aim constraints, test SkeletonModifier3D against
the current rig and check grip drift and release timing in both cameras.

After feedback on sideways movement, the Stormcaller lifts beside the
shoulder. Spark varies pitch and depth with minimal yaw and roll. The test
samples lateral grip and projected crown travel 120 ms into the first Spark.
Check the following two attacks visually as well, especially the finisher.
