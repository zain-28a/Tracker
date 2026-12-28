import 'findings.dart';
import 'quick_add_text.dart';
import 'quick_add_token.dart';
import 'quick_add_vocabulary.dart';

/// Tags and priorities.
mixin LabelRules on LexemeReader {
  /// `#physics`, «#جامعة», `#deep-work`. `#5` is a number, not a tag.
  Finding? tagAt(int i) {
    if (at(i) != '#' || !isGlued(i + 1) || !lexemes[i + 1].isAlphanumeric) return null;
    var end = i + 2;
    var hasLetter = !isNumber(i + 1);
    while (end < length && isGlued(end)) {
      final isJoined =
          const <String>{'_', '-'}.contains(at(end)) &&
          isGlued(end + 1) &&
          lexemes[end + 1].isAlphanumeric;
      if (!lexemes[end].isAlphanumeric && !isJoined) break;
      if (lexemes[end].type == LexemeType.word) hasLetter = true;
      end++;
    }
    return hasLetter ? TagFinding(i, end) : PlainFinding(i, end);
  }

  /// `!high`, «!عالي», `!2`, "high priority", «أولوية عالية».
  Finding? priorityAt(int i) {
    if (at(i) == '!' && isGlued(i + 1)) {
      final priority = priorityWords[at(i + 1)];
      return priority == null ? null : PriorityFinding(i, i + 2, priority);
    }
    const english = <String, QuickAddPriority>{
      'high priority': QuickAddPriority.high, 'top priority': QuickAddPriority.high, //
      'medium priority': QuickAddPriority.medium, 'low priority': QuickAddPriority.low,
      'priority high': QuickAddPriority.high, 'priority medium': QuickAddPriority.medium,
      'priority low': QuickAddPriority.low, 'priority : high': QuickAddPriority.high,
      'priority : medium': QuickAddPriority.medium, 'priority : low': QuickAddPriority.low,
    };
    final phrase = look(english, i);
    if (phrase != null) return PriorityFinding(i, phrase.end, phrase.value);
    if (!const <String>{'اولويه', 'الاولويه', 'باولويه', 'بالاولويه'}.contains(at(i))) return null;
    final from = at(i + 1) == ':' ? i + 2 : i + 1;
    final priority = arabicPriorityWords[at(from)];
    return priority == null ? null : PriorityFinding(i, from + 1, priority);
  }
}
