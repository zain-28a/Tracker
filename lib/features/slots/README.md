# features/slots

Where a screen built elsewhere joins the app. Each file belongs to one feature, so two features can
be added at the same time without touching the same lines. A slot left empty shows nothing: no tab,
no button, no section.

- `timeline_slot.dart`: the Timeline tab, between Today and the add button.
- `notes_slot.dart`: the Notes part of the Library, the quick note at the end of Today, and "New note"
  in the add sheet.

To add a screen, fill in the constant at the top of its file. Nothing else has to change: the bottom
bar, the laptop sidebar, the Library and Today read the slot.
