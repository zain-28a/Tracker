// A standalone page that shows the timeline with made-up data, for looking at
// it and for screenshots:
//
//   flutter build web --release -t test/ui/timeline/gallery/timeline_gallery.dart
//
// Parameters in the address: lang (en, ar), level (hours, day, week, month,
// year), select (an item id), days (an offset from now), zoom (a factor),
// motion (full, reduced, minimal), list (1 for the screen reader list).

import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'sample_data.dart';
import 'sample_strings.dart';

void main() => runApp(TimelineGallery(Uri.base.queryParameters));

/// The gallery app.
class TimelineGallery extends StatefulWidget {
  /// Shows what [options] ask for.
  const TimelineGallery(this.options, {super.key});

  /// The parameters of the address.
  final Map<String, String> options;

  @override
  State<TimelineGallery> createState() => _TimelineGalleryState();
}

class _TimelineGalleryState extends State<TimelineGallery> {
  late final bool _arabic = widget.options['lang'] == 'ar';
  late final TimelineController _controller = TimelineController(
    selectedId: widget.options['select'],
  );
  late TimelineData _data = sampleData(arabic: _arabic);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final days = double.tryParse(widget.options['days'] ?? '');
      final zoom = double.tryParse(widget.options['zoom'] ?? '');
      if (days != null) {
        _controller.goTo(sampleNow.add(Duration(minutes: (days * 1440).round())));
      }
      if (zoom != null) _controller.zoomBy(zoom);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _reschedule(String id, DateTime start) => setState(() {
    _data = TimelineData(
      spans: _data.spans,
      points: [
        for (final p in _data.points)
          if (p.id != id)
            p
          else
            TimelinePoint(
              id: p.id,
              title: p.title,
              kind: p.kind,
              color: p.color,
              start: start,
              end: p.end == null ? null : start.add(p.end!.difference(p.start)),
              allDay: p.allDay,
              originalStart: p.originalStart ?? p.start,
              postponements: p.postponements + 1,
              deadline: p.deadline,
            ),
      ],
    );
  });

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: Locale(_arabic ? 'ar' : 'en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(
      backgroundColor: Colors.black,
      body: MotionPolicyScope(
        policy: MotionPolicy(
          MotionLevel.values.asNameMap()[widget.options['motion']] ?? MotionLevel.full,
        ),
        child: Builder(
          builder: (context) => TimelineView(
            data: _data,
            strings: _arabic ? arabicStrings : englishStrings,
            clock: FixedClock(sampleNow),
            controller: _controller,
            initialLevel:
                TimelineLevel.values.asNameMap()[widget.options['level']] ?? TimelineLevel.day,
            // The room of the app's floating bars.
            insets: MediaQuery.sizeOf(context).width < 600
                ? const EdgeInsets.only(top: 84, bottom: 104)
                : const EdgeInsets.only(top: 72, bottom: 32),
            onReschedule: _reschedule,
            asList: widget.options['list'] == '1',
            autofocus: true,
          ),
        ),
      ),
    ),
  );
}
