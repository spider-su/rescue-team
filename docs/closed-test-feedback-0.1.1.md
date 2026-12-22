# Rescue Team 0.1.1 — closed-test feedback follow-up

Owner-reported tester feedback (December 2026): overall positive; improve variety and complexity of introductory puzzles and clearer tips for first levels. Scope limited to existing original game rules, map content and contextual guidance; no SDKs, accounts or new permissions.

## Candidate

- Google Play closed track was on 0.1.0/code 2 in the owner-provided console. Candidate 0.1.1/code 3; confirm code 3 is unused in Play before upload.
- Build with the existing signed release-AAB workflow and existing upload key. No production publishing in this change.
- Preserve all completed mission IDs and best step scores. The four redesigned maps (02–05) intentionally invalidate only their old unfinished checkpoint fingerprints; restart the changed mission. Unchanged maps can still resume. Star targets are not lowered, so existing earned stars are not lost. Historical best scores are retained and may be better than the redesigned path.

## Focused acceptance checklist (physical Android / closed-track build)

| Scenario | Expected |
| --- | --- |
| New 01 | Tap civilian and exit; clear, neutral wording; auto outline; HINT/SHOW does not move a character |
| 02 | Follow bent fire alley; firefighter required; automatic outline follows the objective |
| 03 | Two northward crate pushes; gate opens only on switch; undo closes it; no automatic outline, SHOW reveals crate |
| 04 | Both direct fire corridor and engineer side-lane rescue are winnable; no unsolicited popup, optional hints work |
| 05 | Fire must be cleared before crate access; two pushes open gate; reach civilian and exit; Floodworks unlock unchanged |
| Update from alpha 0.1.0 | Completed missions, stars, audio settings and cosmetics survive; changed unfinished map falls back safely; unchanged checkpoint resumes |
| Portrait touch | Try small and tall screens; objective text and optional prompt readable, non-blocking; touch targets and Back work |

Record device/model/OS, version/code, outcomes and comments. A successful CI run is not proof of device acceptance. Collect additional feedback before production application.

Suggested Play closed-test release notes:

Introduced more varied early rescue puzzles, improved difficulty progression and clearer introductory tips. Hints gradually become optional as players learn. Existing completed missions and scores are preserved.
