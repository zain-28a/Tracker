# features/quick_add

Adding a task or an appointment by writing one line, at the top of the add sheet.

- `quick_add_draft.dart`: `QuickAddDraft`, the line, what was understood in it and what the user said
  about it, turned into a task or an appointment. No widgets.
- `quick_add_form.dart`: `QuickAddForm`, the draft with its text field, for the sheet's body and footer.
- `quick_add_panel.dart`: `QuickAddPanel` and `QuickAddFooter`, what the sheet shows.
- `token_text_controller.dart`: lights up the understood words while they are typed.
- `l10n/`: the strings, keys prefixed `quickAdd`.
