# domain/quick_add

Reads one typed line in Arabic, English or both. Import `quick_add_parser.dart`; the rest is
internal.

- `quick_add_parser.dart`: `QuickAddParser`. Picks one phrase of each kind and builds the result.
- `quick_add_token.dart`: the public types: `QuickAddResult`, `QuickAddMoment` and the tokens.
- `quick_add_text.dart`: folding (diacritics, hamza, digits) and splitting into lexemes that
  remember their place in the typed text.
- `quick_add_vocabulary.dart`, `weekday_vocabulary.dart`: the words, in folded spelling, and the
  phrases that only look like dates. Most new wordings need a line here and a test, nothing more.
- `quick_add_grammar.dart`: runs the rules from left to right.
- `amount_rules.dart` (numbers, durations, "in 2 hours"), `calendar_rules.dart` ("5 January"),
  `date_rules.dart` (relative days and weekdays), `time_rules.dart`, `deadline_rules.dart`,
  `recurrence_rules.dart`, `label_rules.dart` (tags, priority): one mixin each.
- `findings.dart`: what the rules return, before am or pm and the day are settled.
- `quick_add_resolver.dart`: settles them against now, the day start hour and the week start.
- `quick_add_title.dart`: the words that are left.

A rule returns `PlainFinding` for a phrase that must stay in the title as a whole ("Black
Friday", "2 hours ago"), so that no later rule reads a part of it.
