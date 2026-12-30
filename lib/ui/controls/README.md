# ui/controls

The shared controls. Import `controls.dart`; it includes `ui/depth`. Labels are parameters, already
localised. Controls that report a value are controlled: pass the value, rebuild on the callback.

- `buttons.dart`: `PrimaryButton` (and `.compact`), `GhostButton`, `IconCircleButton`, `CircleFace`.
- `segmented_control.dart`: `SegmentedControl` with `Segment`s; tap or drag.
- `grouped_list.dart`: `GroupedList`, `GroupedRow`, `RowProgress`.
- `progress_track.dart`: `ProgressTrack`, filled from the left.
- `color_dot.dart`, `app_chip.dart`, `app_toggle.dart`: `ColorDot`, `AppChip`, `AppToggle`. The last
  two, and `ValueStepper`, are named so that they do not clash with Material.
- `text_field_well.dart`: `TextFieldWell`.
- `number_pad.dart`, `number_readout.dart`: `NumberPad`, `NumberPadController`, `NumberReadout`.
- `value_stepper.dart`: `ValueStepper`, repeating while held.
- `wheel_picker.dart`: `WheelPicker`, one wheel of values.
- `wheel_group.dart`: `WheelGroup` and `WheelSlot`, the one home of every wheel: the well, the wheels,
  the lens across them and the units above it.
- `wheel_lens.dart`: `WheelLens`, real glass where the shader runs, a painted lens (`LensWarp`) where it
  cannot, a plain band on the solid tier.
- `time_inputs.dart`: `DurationInput`, `TimeOfDayInput`.
- `card_deck.dart`: `CardDeck`, cards one over the other. Give it cards of one size.
- `page_scroll.dart`: `PageScroll`, the scroll view of a whole page. Not `SingleChildScrollView`: that one
  ends a pull past the edge whenever something on the page, such as a clock, is laid out again.
- `empty_state.dart`: `EmptyState`.
- `undo_toast.dart`: `UndoToastHost`, `UndoToastData`.
- `swipe_action_row.dart`: `SwipeActionRow`, `SwipeAction`.
- `hold_pressable.dart`: `HoldPressable`, for buttons that act at pointer down or repeat.
- `reject_shake.dart`: `RejectShake`, `RejectSignal`.
- `glyphs.dart`: `GlyphIcon`, the marks the controls draw themselves.
- `raised_surface.dart`: `RaisedSurface`, the face of raised controls.

Wheel rows are the one tappable thing that is not a `Pressable`: a row under a spinning wheel has no
surface to sink, so the wheel handles the tap itself.
