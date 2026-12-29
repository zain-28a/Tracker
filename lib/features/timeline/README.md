# features/timeline

The Timeline tab: the user's records on the branching thread of `lib/ui/timeline`, with a slab below
it that holds the levels of zoom and either a list or the card of what was chosen. How the parts work
together is in `docs/contracts-timeline.md`.

- `timeline_screen.dart`: `TimelineScreen()`, the layouts for a phone, a laptop, a low screen and a
  screen reader.
- `timeline_source.dart`: `TimelineSource`, follows the storage.
- `timeline_model.dart`: `TimelineModel`, records as spans and points, and back.
- `timeline_rows.dart`: `AgendaRows`, the same items as rows by day.
- `timeline_words.dart`: `TimelineWords`, every word on the thread and beside it.
- `timeline_actions.dart`: `TimelineActions`, saving what was dragged and adding at a moment.
- `widgets/level_bar.dart`: `LevelBar`, day to year, and going to a date.
- `widgets/agenda_list.dart`, `rows_sliver.dart`: `AgendaList`, tied to the thread.
- `widgets/item_card.dart`: `ItemCard`, `OpeningCard`, `GroupCard`.
- `widgets/item_row.dart`, `item_mark.dart`: a row, and the shape of an item.
