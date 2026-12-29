import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/reports/reports.dart';
import 'widgets/report_letter.dart';

/// Sets a report as a picture to keep or send: white on black, the name of
/// the app at the foot. It is painted off screen, whatever the screen shows.
Future<Uint8List> paintReport({
  required ReportText text,
  required String dates,
  required String appName,
  required TextDirection direction,
}) async {
  const width = 440.0;
  const margin = 36.0;
  const scale = 3.0;
  TextPainter set(String words, TextStyle style, {TextDirection? towards}) => TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: towards ?? direction,
  )..layout(minWidth: width - 2 * margin, maxWidth: width - 2 * margin);

  final parts = <(TextPainter, double)>[
    (set(dates, AppText.caption), 0),
    (set(text.headline, AppText.title), 6),
    for (final paragraph in text.paragraphs)
      (set(paragraph.map((s) => s.text).join(' '), ReportLetter.body), 18),
    // The wordmark stands at the left in both languages.
    (set(appName, AppText.wordmark.copyWith(fontSize: 17), towards: TextDirection.ltr), 34),
  ];
  final height = parts.fold<double>(2 * margin, (sum, part) => sum + part.$1.height + part.$2);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..scale(scale);
  canvas.drawRect(ui.Rect.fromLTWH(0, 0, width, height), ui.Paint()..color = AppColors.black);
  var y = margin;
  for (final (painter, gap) in parts) {
    y += gap;
    painter.paint(canvas, Offset(margin, y));
    y += painter.height;
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage((width * scale).round(), (height * scale).round());
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
    for (final (painter, _) in parts) {
      painter.dispose();
    }
  }
}
