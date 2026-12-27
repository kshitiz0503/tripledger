import 'dart:convert';
import 'dart:typed_data';

import '../core/dates/date_format.dart';
import '../core/money/money_format.dart';
import '../features/expenses/data/models/expense.dart';
import '../features/reports/data/models/report.dart';

// Small but valid files, so export and share can be tried before the server
// exists. The real files come from the API.

List<List<String>> reportRows(
  String tripName,
  ReportSummary summary,
  List<Expense> expenses,
) {
  // The PDF's built-in font has no rupee sign.
  String money(int paise) => formatPaise(paise).replaceFirst('₹', 'Rs. ');
  return [
    [tripName],
    ['Sample report', 'Total ${money(summary.totalSpent)}'],
    [],
    ['Date', 'Expense', 'Amount', 'Paid by', 'Added by', 'Status'],
    for (final e in expenses)
      [
        AppDates.day(e.recordedAt),
        e.description,
        money(e.amount),
        e.paidBy.name,
        e.addedBy.name,
        e.status.name,
      ],
    [],
    ['Person', 'Paid', 'Share'],
    for (final p in summary.byPerson) [p.name, money(p.paid), money(p.share)],
  ];
}

const _linesPerPage = 48;

Uint8List buildPdf(List<List<String>> rows) {
  String escape(String text) => String.fromCharCodes([
    for (final code in text.runes) code < 256 ? code : 63,
  ]).replaceAllMapped(RegExp(r'[\\()]'), (m) => '\\${m[0]}');

  final pages = [
    for (var i = 0; i < rows.length; i += _linesPerPage)
      rows.skip(i).take(_linesPerPage),
  ];
  final objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Count ${pages.length} /Kids '
        '[${[for (var i = 0; i < pages.length; i++) '${4 + i * 2} 0 R'].join(' ')}] >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
        '/Encoding /WinAnsiEncoding >>',
  ];
  for (final (i, page) in pages.indexed) {
    final content = StringBuffer('BT /F1 10 Tf 15 TL 40 800 Td\n');
    for (final row in page) {
      content.write('(${escape(row.join('   '))}) Tj T*\n');
    }
    content.write('ET');
    objects
      ..add(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 3 0 R >> >> /Contents ${5 + i * 2} 0 R >>',
      )
      ..add('<< /Length ${content.length} >>\nstream\n$content\nendstream');
  }

  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (final (i, object) in objects.indexed) {
    offsets.add(out.length);
    out.write('${i + 1} 0 obj\n$object\nendobj\n');
  }
  final xref = out.length;
  out.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    out.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer << /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF',
  );
  return latin1.encode(out.toString());
}

Uint8List buildXlsx(List<List<String>> rows) {
  const head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  const main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  const rel =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const packageRel =
      'http://schemas.openxmlformats.org/package/2006/relationships';
  final escape = const HtmlEscape(HtmlEscapeMode.element).convert;
  final sheet = StringBuffer('$head<worksheet xmlns="$main"><sheetData>');
  for (final row in rows) {
    sheet.write('<row>');
    for (final cell in row) {
      sheet.write('<c t="inlineStr"><is><t>${escape(cell)}</t></is></c>');
    }
    sheet.write('</row>');
  }
  sheet.write('</sheetData></worksheet>');
  return _zip({
    '[Content_Types].xml':
        '$head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '</Types>',
    '_rels/.rels':
        '$head<Relationships xmlns="$packageRel">'
        '<Relationship Id="rId1" Type="$rel/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
    'xl/workbook.xml':
        '$head<workbook xmlns="$main" xmlns:r="$rel"><sheets>'
        '<sheet name="Expenses" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '$head<Relationships xmlns="$packageRel">'
        '<Relationship Id="rId1" Type="$rel/worksheet" Target="worksheets/sheet1.xml"/>'
        '</Relationships>',
    'xl/worksheets/sheet1.xml': '$sheet',
  });
}

/// A zip file without compression.
Uint8List _zip(Map<String, String> files) {
  final body = BytesBuilder();
  final directory = BytesBuilder();
  Uint8List numbers(List<(int value, int bytes)> fields) => Uint8List.fromList([
    for (final (value, bytes) in fields)
      for (var i = 0; i < bytes; i++) (value >> (8 * i)) & 0xFF,
  ]);

  for (final MapEntry(key: name, value: text) in files.entries) {
    final data = utf8.encode(text);
    final path = utf8.encode(name);
    final shared = [
      (20, 2), // version needed
      (0, 2), // flags
      (0, 2), // stored, not compressed
      (0, 2), // time
      (0x5C21, 2), // date: 1 Jan 2026
      (_crc32(data), 4),
      (data.length, 4),
      (data.length, 4),
      (path.length, 2),
      (0, 2), // extra length
    ];
    directory
      ..add(
        numbers([
          (0x02014b50, 4),
          (20, 2),
          ...shared,
          (0, 2),
          (0, 2),
          (0, 2),
          (0, 4),
          (body.length, 4),
        ]),
      )
      ..add(path);
    body
      ..add(numbers([(0x04034b50, 4), ...shared]))
      ..add(path)
      ..add(data);
  }
  final end = numbers([
    (0x06054b50, 4),
    (0, 2),
    (0, 2),
    (files.length, 2),
    (files.length, 2),
    (directory.length, 4),
    (body.length, 4),
    (0, 2),
  ]);
  return Uint8List.fromList([
    ...body.toBytes(),
    ...directory.toBytes(),
    ...end,
  ]);
}

int _crc32(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final byte in data) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = crc & 1 == 1 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
