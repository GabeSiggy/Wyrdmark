# Handoff: Glassmere layout and boss design

- **Status:** REVIEW. The owner comments next. AVAILABLE to pick up after that.
- **Updated:** 2027-01-02
- **Topic and spec:** `specs/glassmere/` (GM1 to GM15, tasks GT1 to GT9)
- **Branch:** `claude/project-thread-a43by3`
- **Base:** `main` at 56ab11e. Only new files, so it also fits `chatgpt/sandbox`
- **Prior local state:** CLEAN

## Owner brief

Asked of Claude on 2026-12-27, word for word in short form in the spec: a towering forest stuck in autumn, a second forest hanging in the sky, winding and easy to get lost in, caves, creeks and abandoned stone houses, a possible secret boss in a basement, five difficult bosses with phases, and the faceless queen from the poster who stops time.

It builds on ChatGPT's practice fights (#122), the Widow (#118), the overlook (#106) and route A of the four sketches (#114). None of their files changed.

## Done

- Map as data and two drawn maps: `tools/glassmere_map.py`, `specs/glassmere/layout/`
- Rough version to walk through: `prototypes/glassmere/`
- Designs for six bosses, enemies, the sky as a map
- Every place dressed with what makes it itself: `prototypes/glassmere/dressing.gd`. It borrows the boss bodies from `tools/creative/party/actor.gd` and the cellar from `tools/creative/widow/grove.gd`, and changes neither
- A filmed walk past all 25 places and down to the queen: `prototypes/glassmere/walk_film.gd`, `tools/glassmere_film.py`, `specs/glassmere/walkthrough.md`

## Tests

| Check | State | Evidence |
| --- | --- | --- |
| `python tools/glassmere_map.py` | PASS | GM1 to GM5 on the plan |
| Rough version with `--check`, no window | PASS | The game's path finder reaches every place and walks all 52 ways from both ends |
| The film, checked as still pictures from start to end | PASS | 5,623 frames, no wall or trunk in the way; the camera turns at most 110 degrees a second |
| Walking it by hand, frame rate | NOT RUN | No graphics card in the cloud. Pictures were drawn by the processor |
| The boss designs | NOT RUN | Nothing is built |

## Owner decisions needed

The owner likes the look (2027-01-02) and asked for more detail and a walkthrough, which is this update. Still open: the three questions at the end of `specs/glassmere/spec.md`.
