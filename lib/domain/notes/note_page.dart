import '../models/json.dart';

/// The colour of a note's paper.
enum NotePaper {
  /// Light ink on black.
  dark,

  /// Dark ink on white.
  light,
}

/// What is printed on a note's paper.
enum NoteTemplate {
  /// Nothing.
  blank,

  /// Lines to write on.
  ruled,

  /// Squares.
  grid,

  /// A dot at each corner of the squares.
  dotted,
}

/// How the sheet of a note looks, the same under its text and its drawings.
class NotePage {
  /// Creates a look. The default is blank black paper.
  const NotePage({this.paper = NotePaper.dark, this.template = NoteTemplate.blank});

  /// Reads a look written by [toJson]. A value this version does not know
  /// falls back to the default: the words matter more than the paper.
  factory NotePage.read(Object? value) {
    if (value is! Map) return const NotePage();
    return NotePage(
      paper: NotePaper.values.asNameMap()[value['paper']] ?? NotePaper.dark,
      template: NoteTemplate.values.asNameMap()[value['template']] ?? NoteTemplate.blank,
    );
  }

  /// The paper.
  final NotePaper paper;

  /// The print.
  final NoteTemplate template;

  /// Whether ink on it is dark.
  bool get isLight => paper == NotePaper.light;

  /// A copy with some values replaced.
  NotePage copyWith({NotePaper? paper, NoteTemplate? template}) =>
      NotePage(paper: paper ?? this.paper, template: template ?? this.template);

  /// The look as JSON.
  JsonMap toJson() => <String, Object?>{'paper': paper.name, 'template': template.name};

  @override
  bool operator ==(Object other) =>
      other is NotePage && other.paper == paper && other.template == template;

  @override
  int get hashCode => Object.hash(paper, template);

  @override
  String toString() => 'NotePage(${paper.name}, ${template.name})';
}
