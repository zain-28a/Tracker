# features/library

The Library tab: the trackers, the tasks and, once their slot is filled, the notes.

- `library_screen.dart`: `LibraryScreen`, which shows one part at a time and keeps the others alive.
- `library_state.dart`: `LibraryState`, the chosen part and the scrolling of each. The shell owns it, so
  that the sidebar and other screens can open a part directly.
- `library_tabs.dart`: `LibraryTabs`, the names of the parts as the page title. Every part puts it
  first in its own scroll view.
