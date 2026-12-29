# features/library

The Library tab: the trackers, the tasks and, once their slot is filled, the notes.

- `library_screen.dart`: `LibraryScreen`, the parts side by side, moved by the slab over them.
- `library_state.dart`: `LibraryState`, the chosen part and the scrolling of each. The shell owns it, so
  that the sidebar and other screens can open a part directly.
- `section_bar.dart`: `SectionBar`, the glass slab under the top bar with the names of the parts and the
  bubble (`ui/controls/lens_bubble.dart`) that slides over them.
- `library_title.dart`: `LibraryTitle`, first in the scroll view of every part, and `openSettings`.
