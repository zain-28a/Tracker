import 'dart:convert';
import 'dart:typed_data';

/// Writes a PDF file out of numbered objects.
///
/// It knows nothing of pages of text: what is put on a page is drawn with PDF's
/// own operators, and pictures are added as streams.
class PdfFile {
  /// Begins a file called [title].
  PdfFile({required String title}) {
    _out.add(ascii.encode('%PDF-1.7\n%'));
    // Tells programs that move files about that this is no text.
    _out.add(const <int>[0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);
    _info = add('<< /Title ${_text(title)} /Producer (Disciline) >>');
  }

  static const int _catalog = 1, _pages = 2;

  final BytesBuilder _out = BytesBuilder(copy: false);
  final Map<int, int> _offsets = <int, int>{};
  final List<int> _kids = <int>[];
  int _next = 3;
  late final int _info;

  /// Text as PDF holds it outside of pages, in any language.
  static String _text(String text) {
    final units = text.codeUnits.map((unit) => unit.toRadixString(16).padLeft(4, '0'));
    return '<FEFF${units.join()}>';
  }

  /// A number short enough and exact enough.
  static String number(double value) {
    final text = value.toStringAsFixed(3);
    return text.contains('.') ? text.replaceFirst(RegExp(r'\.?0+$'), '') : text;
  }

  void _begin(int id) {
    _offsets[id] = _out.length;
    _out.add(ascii.encode('$id 0 obj\n'));
  }

  /// Adds an object and returns its number.
  int add(String body, {int? id}) {
    final number = id ?? _next++;
    _begin(number);
    _out.add(ascii.encode('$body\nendobj\n'));
    return number;
  }

  /// Adds a stream of [bytes] described by [entries], and returns its number.
  int addStream(String entries, Uint8List bytes) {
    final number = _next++;
    _begin(number);
    _out
      ..add(ascii.encode('<< $entries /Length ${bytes.length} >>\nstream\n'))
      ..add(bytes)
      ..add(ascii.encode('\nendstream\nendobj\n'));
    return number;
  }

  /// Adds a page of [width] by [height] points that draws [content] with the
  /// pictures [images], by the names it uses.
  void addPage({
    required double width,
    required double height,
    required Uint8List content,
    required Map<String, int> images,
    bool isPacked = false,
  }) {
    final stream = addStream(isPacked ? '/Filter /FlateDecode' : '', content);
    final pictures = images.entries.map((e) => '/${e.key} ${e.value} 0 R').join(' ');
    _kids.add(
      add(
        '<< /Type /Page /Parent $_pages 0 R /MediaBox [0 0 ${number(width)} ${number(height)}] '
        '/Resources << /XObject << $pictures >> >> /Contents $stream 0 R >>',
      ),
    );
  }

  /// Ends the file and returns it.
  Uint8List finish() {
    add(
      '<< /Type /Pages /Count ${_kids.length} '
      '/Kids [${_kids.map((id) => '$id 0 R').join(' ')}] >>',
      id: _pages,
    );
    add('<< /Type /Catalog /Pages $_pages 0 R >>', id: _catalog);
    final start = _out.length;
    final table = StringBuffer('xref\n0 $_next\n0000000000 65535 f \n');
    for (var id = 1; id < _next; id++) {
      table.write('${_offsets[id]!.toString().padLeft(10, '0')} 00000 n \n');
    }
    table.write(
      'trailer\n<< /Size $_next /Root $_catalog 0 R /Info $_info 0 R >>\n'
      'startxref\n$start\n%%EOF\n',
    );
    _out.add(ascii.encode(table.toString()));
    return _out.takeBytes();
  }
}
