# Known issues and open risks

Priorities: **P0** blocks release, **P1** should be resolved before a public
launch, **P2** is polish. Nothing here is hidden behind a passing test.

## P0

None known.

## P1

| # | Issue | Why it matters | What to do |
|---|---|---|---|
| 1 | Never run on a physical phone. | Dragging a small card onto a person, turning the object, and tapping details near the edge of an object all depend on real fingers. Everything was tested with scripted touches. | Run `docs/MANUAL_TEST.md` on real devices. |
| 2 | Whether the cases are fun is untested with people. | The content report proves each case is fair: solvable with evidence, never by a blind guess. It cannot prove a case is satisfying, or that a clue's meaning ("a ticket stamped 5:10 am" means up before dawn) reads naturally to everyone. | Watch five players solve the first three cases. |
| 3 | Audio has not been listened to by a person. | All sounds and the music are synthesised by code and checked only numerically. | Listen on a phone speaker and headphones; tune `tools/make_audio.py`. |
| 4 | Bundle identifier is a placeholder (`com.harry0052.lostandfound`). | It cannot be changed after the first store upload. | Decide the final id before uploading. |
| 5 | Only a debug-signed APK was built. | Store builds need a release keystore and a Mac with Xcode for iOS. | Follow `docs/EXPORT.md`. |

## P2

| # | Issue | Notes |
|---|---|---|
| 6 | The blueprint's "rating for fewer hints" and "hints are non-punitive" pull against each other. | Resolved as follows:<br>- The first hint in a case is free.<br>- Each later hint costs a star, never below one.<br>- Hints never remove anything and never block solving.<br>- A case can be replayed for three stars, and the best is kept. |
| 7 | "Photography-style close-ups" are drawn illustrations on a photo card, not photographs. | All art is original vector drawing. |
| 8 | Eight cases is a short game (roughly 30-45 minutes). | Content is data-driven. New cases need only JSON and a drawing for the object. |
| 9 | Text drawn on the clue cards (handwriting font) is checked by its minimum size in code, not by the on-screen label audit, which covers labels and buttons. | Never smaller than 15 px. |
| 10 | "Larger text" applies from the next screen, not instantly. | A toast says so. |
| 11 | English only. | All text is in data. |
| 12 | The debug APK manifest lists `android.permission.DUMP` (from Godot's debug template). | Confirm it is absent from the release build's manifest. |
| 13 | Safe-area insets were only exercised with simulated values. | Check on a notched device. |
