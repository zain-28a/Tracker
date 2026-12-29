// The whole app over realistic notes in memory, for looking at it in a browser.
// Never part of the app: build it on purpose with
//
//   flutter build web --release -t test/features/notes/preview_app.dart \
//     --output /tmp/disciline-web-notes
//
// Query parameters: lang=en|ar, empty=1, heavy=1 for a page full of writing.

import 'dart:convert';
import 'dart:math' as math;

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/data/notes/note_image_store.dart';
import 'package:disciline/data/notes/picture_store.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/note_page.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:disciline/features/notes/logic/page_ink.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:flutter/widgets.dart';

import '../../support/preview_clock.dart';
import 'preview_picture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final settings = SettingsController(
    MemorySettingsStore(),
    initial: AppSettings(languageCode: query['lang'] == 'ar' ? 'ar' : 'en'),
  );
  final clock = PreviewClock();
  final glassQuality = GlassQualityController(settings: settings);
  final services = AppServices(
    clock: clock,
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: glassQuality,
    repositories: await SembastRepositories.inMemory(),
    notePictures: PictureStore.platform(),
    noteImages: NoteImageStore.platform(),
  );
  await glassQuality.start();
  if (query['empty'] == null) {
    await seedNotes(services, clock, arabic: query['lang'] == 'ar', heavy: query['heavy'] != null);
  }
  runApp(DiscilineApp(services: services));
}

InkStroke _stroke(List<Offset> points, {int color = 0xFFFFFFFF, double width = 2.6}) => InkStroke(
  brush: InkBrush.pen,
  color: color,
  width: width,
  points: <InkPoint>[
    for (final (i, p) in points.indexed)
      InkPoint(p.dx, p.dy, pressure: 0.45 + 0.25 * math.sin(i / 3)),
  ],
);

/// A cell of a leaf, roughly as a student would draw it.
InkDocument _sketch() {
  List<Offset> ring(double x, double y, double rx, double ry, [double wobble = 0]) => <Offset>[
    for (var i = 0; i <= 48; i++)
      Offset(
        x + (rx + wobble * math.sin(i * 0.9)) * math.cos(i * math.pi / 24),
        y + (ry + wobble * math.cos(i * 1.3)) * math.sin(i * math.pi / 24),
      ),
  ];
  List<Offset> line(double x1, double y1, double x2, double y2) => <Offset>[
    for (var i = 0; i <= 12; i++)
      Offset(x1 + (x2 - x1) * i / 12, y1 + (y2 - y1) * i / 12 + math.sin(i * 1.1)),
  ];
  return InkDocument(
    pageHeight: 384,
    strokes: <InkStroke>[
      _stroke(ring(190, 180, 150, 118, 2), width: 4.4),
      _stroke(ring(190, 180, 140, 108, 2), color: 0xFF9A9AA2, width: 1.6),
      _stroke(ring(150, 170, 42, 38, 1), color: 0xFFB79CFF),
      _stroke(ring(148, 168, 14, 12, 1), color: 0xFFB79CFF, width: 4.4),
      for (final (x, y) in <(double, double)>[(250, 120), (275, 190), (235, 245), (90, 235)])
        _stroke(ring(x, y, 22, 11), color: 0xFF5CD68D),
      _stroke(line(262, 118, 350, 60)),
      _stroke(line(180, 160, 340, 300)),
      InkStroke(
        brush: InkBrush.highlighter,
        color: 0xFFFFD60A,
        width: 16,
        points: const <InkPoint>[InkPoint(300, 330), InkPoint(340, 329), InkPoint(385, 331)],
      ),
    ],
  );
}

InkDocument _fullPage() {
  final random = math.Random(4);
  return InkDocument(
    pageHeight: 96 * 12,
    strokes: <InkStroke>[
      for (var row = 0; row < 34; row++)
        for (var word = 0; word < 9; word++)
          _stroke(<Offset>[
            for (var i = 0; i < 90; i++)
              Offset(
                20 + word * 41 + i * 0.36,
                26 + row * 32 + 7 * math.sin(i * (0.4 + random.nextDouble() * 0.02) + word),
              ),
          ], width: 1.8),
    ],
  );
}

/// Fills the app with what this preview shows.
Future<void> seedNotes(
  AppServices app,
  PreviewClock clock, {
  required bool arabic,
  required bool heavy,
}) async {
  String t(String en, String ar) => arabic ? ar : en;
  final now = clock.base;
  final study = await app.noteFolders.create(t('University', 'الجامعة'));
  await app.noteFolders.create(t('Ideas', 'أفكار'));
  final task = await app.tasks.tasks.save(
    app.tasks.tasks.draft(title: t('Print the lab sheet', 'طباعة ورقة المختبر')),
  );
  var id = 0;
  String next() => 'b${id++}';
  TextBlock text(
    String text, {
    TextBlockStyle style = TextBlockStyle.paragraph,
    List<TextMark> marks = const <TextMark>[],
  }) => TextBlock(next(), style: style, text: StyledText(text, marks));
  ChecklistBlock list(List<(String, bool)> items) => ChecklistBlock(next(), <ChecklistItem>[
    for (final (text, done) in items) ChecklistItem(next(), text: StyledText(text), isDone: done),
  ]);
  Future<void> add(
    int hoursAgo,
    String title,
    List<NoteBlock> blocks, {
    String? folderId,
    int? color,
    bool pinned = false,
    NotePage page = const NotePage(),
    List<String> tags = const <String>[],
    List<NoteLink> links = const <NoteLink>[],
  }) async {
    clock.base = now.subtract(Duration(hours: hoursAgo));
    await app.notes.save(
      app.notes
          .draft(folderId: folderId, tags: tags, links: links)
          .copyWith(
            title: title,
            document: NoteDocument(blocks),
            page: page,
            color: color,
            isPinned: pinned,
          ),
    );
  }

  await add(
    1,
    t('Plant cell', 'الخلية النباتية'),
    <NoteBlock>[
      text(
        t(
          'The wall gives the cell its shape; the membrane decides what passes.',
          'يمنح الجدار الخلية شكلها، ويقرر الغشاء ما يمر عبره.',
        ),
        marks: <TextMark>[
          if (!arabic) const TextMark(TextMarkType.bold, 4, 8),
          if (arabic) const TextMark(TextMarkType.bold, 5, 11),
        ],
      ),
      InkBlock(next(), _sketch().toJson()),
      text(t('To review', 'للمراجعة'), style: TextBlockStyle.heading),
      text(t('Chloroplasts and light', 'البلاستيدات والضوء'), style: TextBlockStyle.bullet),
      text(t('The role of the vacuole', 'دور الفجوة العصارية'), style: TextBlockStyle.bullet),
    ],
    folderId: study.id,
    color: 0xFF62D2A2,
    pinned: true,
    tags: <String>[t('biology', 'أحياء')],
    links: <NoteLink>[NoteLink.task(task.id), NoteLink.day(app.today)],
  );
  await add(3, t('Groceries', 'مشتريات'), <NoteBlock>[
    list(<(String, bool)>[
      (t('Olive oil', 'زيت زيتون'), true),
      (t('Lentils and rice', 'عدس وأرز'), false),
      (t('Coffee', 'قهوة'), false),
      (t('Lemons', 'ليمون'), false),
    ]),
  ]);
  await add(
    26,
    t('Physics, lecture 9', 'فيزياء، المحاضرة 9'),
    <NoteBlock>[
      text(t('Newton\'s second law', 'قانون نيوتن الثاني'), style: TextBlockStyle.heading),
      text(
        t(
          'Force is the rate at which momentum changes. For a constant mass this is mass times '
              'acceleration.',
          'القوة هي معدل تغيّر الزخم. وعند ثبات الكتلة تساوي حاصل ضرب الكتلة في التسارع.',
        ),
      ),
      text(t('Draw the forces first', 'ارسم القوى أولًا'), style: TextBlockStyle.numbered),
      text(t('Then choose the axes', 'ثم اختر المحاور'), style: TextBlockStyle.numbered),
    ],
    folderId: study.id,
    page: const NotePage(paper: NotePaper.light, template: NoteTemplate.ruled),
    color: 0xFF7FA2FF,
  );
  await add(50, '', <NoteBlock>[
    InkBlock(next(), (heavy ? _fullPage() : _sketch()).toJson()),
  ], page: const NotePage(paper: NotePaper.light, template: NoteTemplate.dotted));
  await add(75, '', <NoteBlock>[
    text(
      t(
        'Ask Sami about the room for the study group before Thursday.',
        'اسأل سامي عن قاعة مجموعة الدراسة قبل يوم الخميس.',
      ),
    ),
  ]);
  await add(200, t('Project idea', 'فكرة مشروع'), <NoteBlock>[
    text(
      t(
        'A small box that measures light on the desk and tells when to rest the eyes.',
        'علبة صغيرة تقيس الضوء على المكتب وتنبّه إلى وقت إراحة العينين.',
      ),
    ),
  ], page: const NotePage(template: NoteTemplate.grid));
  await app.noteImages.write('cells', base64Decode(previewPicture));
  final word = next(), photo = next();
  final marked = text(
    t(
      'Chloroplasts turn light into chemical energy. Most of them lie near the surface of the leaf.',
      'تحوّل البلاستيدات الخضراء الضوء إلى طاقة كيميائية، ويقع معظمها قرب سطح الورقة.',
    ),
  );
  List<InkPoint> oval(double x, double y, double rx, double ry) => <InkPoint>[
    for (var i = 0; i <= 44; i++)
      InkPoint(
        x + (rx + i * 0.07) * math.cos(i * math.pi / 21 - 2),
        y + (ry + i * 0.05) * math.sin(i * math.pi / 21 - 2),
        pressure: 0.4 + 0.2 * math.sin(i / 5),
      ),
  ];
  InkStroke pen(List<InkPoint> points, int color) =>
      InkStroke(brush: InkBrush.pen, color: color, width: 2.6, points: points);
  clock.base = now.subtract(const Duration(minutes: 20));
  await app.notes.save(
    app.notes
        .draft(folderId: study.id)
        .copyWith(
          title: t('Chloroplasts', 'البلاستيدات الخضراء'),
          document: NoteDocument(<NoteBlock>[
            TextBlock(word, text: marked.text),
            ImageBlock(photo, imageId: 'cells', width: 480, height: 300),
            text(t('Draw one from the side', 'ارسم واحدة من الجانب'), style: TextBlockStyle.bullet),
            text(t('Compare with a root cell', 'قارنها بخلية الجذر'), style: TextBlockStyle.bullet),
            text(''),
          ]),
          inkOver: PageInkForm(
            strokes: <String, List<InkStroke>>{
              word: <InkStroke>[
                pen(arabic ? oval(298, 14, 74, 14) : oval(66, 14, 54, 14), 0xFFFF6B6B),
                InkStroke(
                  brush: InkBrush.highlighter,
                  color: 0xFFFFD60A,
                  width: 16,
                  points: <InkPoint>[
                    for (var i = 0; i <= 10; i++) InkPoint((arabic ? 200 : 40) + i * 14.0, 41),
                  ],
                ),
              ],
              photo: <InkStroke>[
                pen(oval(200, 128, 66, 66), 0xFFFFFFFF),
                pen(const <InkPoint>[
                  InkPoint(262, 100),
                  InkPoint(290, 66),
                  InkPoint(330, 40),
                ], 0xFFFFFFFF),
              ],
            },
          ).toJson(),
        ),
  );
  clock.base = now;
}
