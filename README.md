# Lost & Found

**[Play it in your browser](https://harry0052.github.io/lost-and-found/)**: on a computer it runs inside a phone frame (use the mouse as a finger); on a phone it opens full screen. No install, nothing to sign up for.


An original story-puzzle mobile game built with **Godot 4.7** and GDScript.

You run the lost-and-found counter on Bramble Lane. Each case is one lost
thing: turn it over, find the three details on it, and try each clue
against the neighbours who might own it. When the evidence points to one
person, return it - and watch a small, warm memory come back to them.
Eight cases, ten residents, a journal of who they are and how they are
connected, and one secret the street has kept for fifty years.

Portrait, fully offline. No accounts, ads, analytics or purchases.

| The counter | A knitted glove | Does it fit? | Turn it over | A warm memory | Not quite | The pocket watch | Found again | The journal | A full desk |
|---|---|---|---|---|---|---|---|---|---|
| ![](store/screenshots/01_the_counter.png) | ![](store/screenshots/02_a_knitted_glove.png) | ![](store/screenshots/03_does_it_fit.png) | ![](store/screenshots/04_turn_it_over.png) | ![](store/screenshots/05_a_warm_memory.png) | ![](store/screenshots/06_not_quite.png) | ![](store/screenshots/07_the_pocket_watch.png) | ![](store/screenshots/08_lost_and_found_again.png) | ![](store/screenshots/09_the_journal.png) | ![](store/screenshots/10_a_full_desk.png) |

## Status

Release candidate for a first small launch. What that means precisely:

- **Verified here:**
  - Automated tests of the case rules:
    - each detail is found once;
    - a wrong guess never soft-locks a case;
    - nobody can be named owner without enough fitting evidence;
    - hints never take anything away and never name the owner;
    - an unsolved case comes back exactly as it was left;
    - the desk's progress and stars;
    - save repair;
    - forty cases of random play.
  - A content report showing every case is a fair puzzle: the owner fits every clue, someone else fits some, and nobody can be named blind.
  - An automated play-through that solves all eight cases with real touch input at four screen sizes, with larger text and on a notched phone. On every screen it checks that no text is smaller than 13 px and that all text has enough contrast.
  - A 20-minute random-input soak.
  - A debug Android build.

  Numbers and raw evidence are in [docs/TEST_REPORT.md](docs/TEST_REPORT.md).
- **Not verified here:** play on a physical phone, how the drag-the-card gesture feels on glass, whether the cases are satisfying to real players (not too easy, not too obscure), and how the sound actually sounds. See [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md).
- **Needs you:** developer accounts, signing keys, a final bundle identifier and the store submission itself. See [docs/EXPORT.md](docs/EXPORT.md).

Known issues are listed, with priorities, in [docs/BUGS.md](docs/BUGS.md).

## How to play

- **Turn the object:** drag it sideways (or tap Turn). It settles front or back up.
- **Find details:** each ringed spot is a detail. Tap it and it becomes a clue card.
  - Every object has three, on both sides.
  - A detail can only be tapped when it faces you, so a stray touch on a tilted object finds nothing.
- **Try a clue on someone:** drag the card onto a person, or tap the card and then the person.
  - A tick means it fits them; a cross means it doesn't.
  - Each person's card shows a mark for every clue tried on them.
- **Return it:** when enough clues fit someone, a **Return** button appears on their card.
  - A wrong guess teaches you something specific and the case goes on. Nothing is lost.
- **Hints:**
  - Each hint points at something still to find or try, but never names the owner, and never takes anything away.
  - The first hint in a case is free; each one after that costs a star.
  - A solved case can be played again for three stars, and the best is kept.
- **Every solved case** returns a memory to its owner, puts a keepsake on your desk, and adds a connection between neighbours to the journal.
- **Desk skins:** stars open two more desks.

## Run it

1. Install [Godot 4.7.x](https://godotengine.org/download) (standard build).
2. Open `project.godot` in the editor and press Play, or from a terminal:

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The second command exits non-zero if any test fails. The automated
play-through needs a display (use `xvfb-run` on a headless box):

```bash
tools/run_bot.sh bot_smoke.gd /tmp/lostfound-shots 390x844
```

`tools/collect_evidence.sh` runs everything and refreshes `docs/evidence/`;
`tools/make_test_report.py` then rebuilds `docs/TEST_REPORT.md` from it.

## Project layout

```text
main.tscn               boot scene
scenes/                 home (the counter), queue (the shelf), case, journal
scripts/core/           boot, palette, content loading, the save model
scripts/game/           a case's rules, the desk's progress, the reference player
scripts/ui/             screens, the object and portrait drawings, cards, panels
kit/                    shared foundation: save file, audio, screen flow, clock, widgets, test tools
data/                   cases.json, residents.json, tuning.json
assets/                 fonts (OFL), synthesised audio, icons
tests/                  headless tests and play-test bot scenarios
tools/                  content and asset tools (audio, icons, content report, evidence, report)
docs/                   test report, device test plan, export steps, store listing, bugs
```

The rules never touch nodes: `scripts/game/case_file.gd` holds one case in
progress and is saved after every change, so a case reopens exactly as it
was left.

## Writing cases

- Cases are in `data/cases.json`: an object, three details (front or back, a position, the trait each points to), the candidates, the owner, a lesson for each wrong guess, and the memory.
- Residents and their traits are in `data/residents.json`. A clue fits a resident who has its trait.
- After writing or changing a case, check it is a fair puzzle:

```bash
godot --headless --path . --script res://tools/case_report.gd
```

- Sound is rendered by `tools/make_audio.py`; icons by `tools/make_icons.gd`.

## Browser preview

The playable page linked at the top is the game's real web export (Godot,
single-threaded, so it runs on plain static hosting) inside a phone-frame page.
It lives on the `gh-pages` branch and is served by GitHub Pages. To rebuild it:

```bash
tools/make_web_preview.sh /tmp/preview
```

Then commit the contents of that folder to `gh-pages`. Progress in the browser
is saved in the browser's own storage.

## Credits and licences

Game design, stories, code, art and audio in this repository are original
to this project. See [LICENSE.md](LICENSE.md) for terms and third-party
notices (Godot Engine, and the Nunito and Patrick Hand fonts under the SIL
Open Font License). The design brief this was built from is kept as
[GAME_BLUEPRINT.md](GAME_BLUEPRINT.md).
