# The presentation

An interactive presentation of Disciline in seventeen scenes. One line of light runs through all of it
and becomes what each scene is about. Plain modules and style sheets: no build, no packages.

```
cd presentation && python3 -m http.server 8000     # then open http://localhost:8000
```

Next and back: arrow keys, Space, Page Up and Down, the wheel, a swipe, or the line at the bottom.
The button beside them switches between English and Arabic (`?lang=ar`); the words of both sit
side by side in the scenes, in `tr('English', 'العربية')`. Home and End go to the ends, F is full screen, and `#score` in the address opens that scene.

- `src/main.js`: the order of the scenes.
- `src/scenes/`: one module a scene, with its style sheet in `styles/scenes/`. The timeline's sample year
  is in `timeline-model.js`; the words of the quick add are in `quick-add/words.js`.
- `src/scenes/walk.js`: a walk through pictures of the app, which `plan` and `insights` are made of.
- `src/core/thread.js`: the line, and how it goes from one scene's shape to the next.
- `src/core/director.js`: scenes, beats, frames, and the `ctx` that a scene is given.
- `src/core/`: also springs, input, progress, shared controls and drawing.
- `engine/bridge.dart`: the app's own quick add parser, scores and weekly report. `build.sh` compiles it to
  `assets/engine.js`; run it after changing those rules.
- `capture/`: photographs the real app over a made-up day into `assets/screens`; see `capture.sh`.

A scene says where the line runs (`strands`), where now is (`bead`), and what else to draw. All data in
it is made up. The download on the last scene is always the
newest release.
