# Changelog

All notable product-facing changes are documented here. The project is pre-release; versioning follows the Android version name and code selected for each candidate.

## 0.1.1 — closed-testing feedback update

- Clarified the first-mission pickup/exit tutorial and distinguished the civilian from named rescuers.
- Redesigned introductory puzzles 02–05 to add a bent fire alley, vertical two-push crate lane, alternate side-lane rescue and fire-first relay.
- Gradually reduce automatic outlines and popups while retaining contextual objectives and optional HINT/SHOW.
- Updated reference routes and star targets; completed mission IDs, scores, unlocks and rewards remain intact. Unfinished checkpoints from the four changed layouts restart safely rather than replay old coordinates.
- Corrected the Old Town chapter transition message.

## 0.1.0 — initial closed-testing vertical slice

### Added

- Twenty authored campaign missions in Coastal District and Old Town Quarantine.
- Three optional Floodworks trials.
- Firefighter, engineer and containment ranger puzzle abilities.
- Contextual teaching, two-stage hints, undo/restart, resumable unfinished missions and local progress.
- Original human crew art, named heroes, district recovery and cosmetic insignia rewards.
- Original theme music, action effects, mute controls and lifecycle-aware audio handling.
- Clear obstacle feedback and specialist action animations.

### Changed

- Replaced the original launcher icon with illustrated rescue helmets and added matching Android/native and Godot title splashes during loading.
- Coastal Missions 06–09 now introduce valve/water, bridge and ranger mechanics one at a time before a short relay.
- Mission lists support touch drag scrolling with inertial coast and drag-to-tap cancellation.
- CI debug APKs now use a persistent repository signing key for repeatable test-device updates.
- Mission 05/10, Old Town 12–19 and Floodworks 21–23 now vary approach direction, entry/exit anchors and route orientation while retaining deterministic reference solutions.
- Coastal Missions 01–05 now proactively outline the next training target and show a non-blocking hero instruction; optional HINT/SHOW remains available in every mission.

### Known release limitations

- The current CI artifact is an arm64 debug APK, not a Play-ready signed AAB.
- Android hardware acceptance for the expanded campaign, scrolling, audio, animations and lifecycle handling remains to be recorded.
