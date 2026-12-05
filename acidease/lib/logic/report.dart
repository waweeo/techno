import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/models.dart';
import 'patterns.dart';
import 'reading.dart';

/// Warning signs asked about, in report order.
const reportFlagLabels = {
  'swallow': 'Painful or hard swallowing',
  'vomit': 'Repeated vomiting',
  'stool': 'Black stools',
  'weight': 'Weight loss without trying',
};

class ReportData {
  final int heartburnDays, symptomNights, antacidDays;
  final Trigger? strongest;
  final String? ownWords;

  /// key → true (yes), false (no), null (not asked yet).
  final Map<String, bool?> flags;
  final DateTime made;
  const ReportData({
    required this.heartburnDays,
    required this.symptomNights,
    required this.antacidDays,
    required this.strongest,
    required this.ownWords,
    required this.flags,
    required this.made,
  });
}

ReportData buildReport(List<Entry> entries, Settings settings, DateTime now) {
  final start = windowStart(now, 30);
  final recent = entries.where((e) => !e.at.isBefore(start) && e.at.isBefore(dayEnd(now))).toList();
  final ts = triggers(entries, now, days: 30).where((t) => t.followed > 0).toList();
  final words = recent.where((e) => e.kind == EntryKind.symptom && (e.ownWords ?? '').isNotEmpty).toList()
    ..sort((a, b) => a.at.compareTo(b.at));
  return ReportData(
    heartburnDays: heartburnDays(entries, now, days: 30),
    symptomNights: badNights(entries, now, days: 30).length,
    antacidDays: recent.where((e) => e.kind == EntryKind.symptom && e.antacid).map((e) => dayOf(e.at)).toSet().length,
    strongest: ts.isEmpty ? null : ts.first,
    ownWords: words.isEmpty ? null : words.last.ownWords,
    flags: {for (final k in reportFlagLabels.keys) k: settings.flagAnswers[k]},
    made: now,
  );
}

String flagAnswerText(bool? v) => v == null ? 'Not asked' : (v ? 'Yes' : 'No');

/// One-page A4 doctor report with the same rows as the Report screen.
Future<Uint8List> reportPdf(ReportData r, String name) async {
  final doc = pw.Document(title: 'AcidEase reflux summary', author: 'AcidEase');
  const ink = PdfColor.fromInt(0xFF101A2C);
  const red = PdfColor.fromInt(0xFFD92B25);
  const muted = PdfColor.fromInt(0xFF5B6475);
  const strip = [0xFFD92B25, 0xFFF28A25, 0xFFF6C21B, 0xFF49B05A, 0xFF1FA39A, 0xFF2457D6, 0xFF7C4DCC];

  pw.Widget row(String l, String v, {String? sub}) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(vertical: 8),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Text(l, style: const pw.TextStyle(fontSize: 12, color: ink)),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              v,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: ink),
            ),
            if (sub != null) pw.Text(sub, style: const pw.TextStyle(fontSize: 11, color: muted)),
          ],
        ),
      ],
    ),
  );

  pw.Widget stat(int n, String label, {bool alert = false}) => pw.Expanded(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '$n',
          style: pw.TextStyle(fontSize: 40, fontWeight: pw.FontWeight.bold, color: alert ? red : ink),
        ),
        pw.Text(label, style: const pw.TextStyle(fontSize: 11, color: muted)),
      ],
    ),
  );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [for (final c in strip) pw.Expanded(child: pw.Container(height: 6, color: PdfColor.fromInt(c)))],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Reflux summary',
            style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: ink),
          ),
          pw.Text(
            '${name.isEmpty ? '' : '$name. '}Last 30 days. Made on this phone, ${DateFormat('d MMM y').format(r.made)}.',
            style: const pw.TextStyle(fontSize: 12, color: muted),
          ),
          pw.SizedBox(height: 10),
          pw.Container(height: 2, color: ink),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              stat(r.heartburnDays, 'days with heartburn', alert: true),
              stat(r.symptomNights, 'nights with symptoms'),
              stat(r.antacidDays, 'days antacid was used'),
            ],
          ),
          pw.SizedBox(height: 12),
          row(
            'Strongest pattern',
            r.strongest?.title ?? 'Not enough data yet',
            sub: r.strongest == null ? null : 'symptoms after ${r.strongest!.followed} of ${r.strongest!.total} times',
          ),
          row("In the patient's words", r.ownWords ?? '-'),
          pw.SizedBox(height: 14),
          pw.Text(
            'Warning signs asked about',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: muted),
          ),
          for (final e in reportFlagLabels.entries) row(e.value, flagAnswerText(r.flags[e.key])),
          pw.Spacer(),
          pw.Text(
            'Made by AcidEase, a self-care log. It does not diagnose or prescribe. Patterns are not proof; please use clinical judgment.',
            style: const pw.TextStyle(fontSize: 9, color: muted),
          ),
        ],
      ),
    ),
  );
  return doc.save();
}
