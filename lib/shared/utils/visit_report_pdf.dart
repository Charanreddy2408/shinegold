import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' as paint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_typography.dart';
import '../../data/models/visit.dart';
import '../../data/models/visit_form.dart';

const _leaf = PdfColor.fromInt(0xFF0B5D34);

/// Builds and shares a visit report PDF. Its headings are English, as it is an
/// office paper; names and answers stay in the language they were written in.
class VisitReportPdf {
  VisitReportPdf._();

  static Future<Uint8List> build({
    required Visit visit,
    VisitFormTemplate? template,
  }) async {
    Future<pw.Font> font(String name) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
    final time = DateFormat('dd MMM yyyy · hh:mm a');
    final page = PdfPageFormat.a4.copyWith(
      marginTop: 32,
      marginBottom: 32,
      marginLeft: 32,
      marginRight: 32,
    );
    final width = page.availableWidth;

    Future<pw.Widget> fact(String label, String value) async => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(width: 100, child: _heading(label, 11)),
              pw.Expanded(child: await _text(value, width - 100)),
            ],
          ),
        );

    final answers = <(String, String)>[
      for (final a in visit.formAnswers)
        if (a.questionType != FormQuestionType.sectionHeader)
          (a.questionLabel, a.displayValue(template: template)),
      if (visit.formAnswers.isEmpty)
        for (final MapEntry(:key, :value) in visit.mcqAnswers.entries)
          (key, value),
    ];
    final note = visit.textNote?.trim() ?? '';
    final photos =
        visit.photos.isNotEmpty ? visit.photos.length : visit.photoCount;
    final spent = _duration(visit.durationMinutes);

    // Made first, because the page itself cannot wait for anything.
    final content = <pw.Widget>[
      pw.Text(
        'Shine Gold visit report',
        style: pw.TextStyle(
          fontSize: 20,
          fontWeight: pw.FontWeight.bold,
          color: _leaf,
        ),
      ),
      pw.SizedBox(height: 6),
      await _text(visit.farmName, width, size: 16, bold: true),
      pw.SizedBox(height: 16),
      await fact('Status', toBeginningOfSentenceCase(visit.status.name)),
      await fact('Executive', visit.executiveName),
      await fact('Started', time.format(visit.startedAt.toLocal())),
      if (visit.endedAt != null)
        await fact('Finished', time.format(visit.endedAt!.toLocal())),
      if (spent.isNotEmpty) await fact('Time spent', spent),
      if (photos > 0) await fact('Photos', '$photos'),
      if (visit.hasVoiceNote || (visit.voiceNotePath ?? '').trim().isNotEmpty)
        await fact('Voice note', 'Recorded'),
      if (answers.isNotEmpty) ...[
        pw.SizedBox(height: 18),
        _heading('Answers', 14),
        pw.SizedBox(height: 8),
        for (final (question, answer) in answers)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                await _text(question, width, bold: true),
                pw.SizedBox(height: 2),
                await _text(answer.isEmpty ? '—' : answer, width),
              ],
            ),
          ),
      ],
      pw.SizedBox(height: 18),
      _heading('Notes', 14),
      pw.SizedBox(height: 8),
      if (note.isEmpty)
        pw.Text('No written notes.', style: const pw.TextStyle(fontSize: 11))
      else
        for (final line in note.split('\n')) await _text(line, width),
      pw.SizedBox(height: 24),
      pw.Text(
        'Made with Shine Gold · ${time.format(DateTime.now())}',
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
      ),
    ];

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(
        base: await font('AnekLatin-Medium'),
        bold: await font('AnekLatin-Bold'),
      ),
    )..addPage(pw.MultiPage(pageFormat: page, build: (_) => content));
    return doc.save();
  }

  /// Makes the report and hands it to the phone's share sheet.
  static Future<void> share({
    required Visit visit,
    VisitFormTemplate? template,
  }) async {
    final bytes = await build(visit: visit, template: template);
    final farm = visit.farmName.replaceAll(RegExp('[^a-zA-Z0-9]+'), '_');
    final id = visit.id.substring(0, visit.id.length.clamp(0, 8));
    final fileName = 'visit_report_${farm}_$id.pdf';

    if (kIsWeb) {
      await Printing.sharePdf(bytes: bytes, filename: fileName);
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    try {
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Visit report: ${visit.farmName}',
        text: 'Shine Gold visit report for ${visit.farmName}',
      );
    } catch (_) {
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    }
  }

  static pw.Widget _heading(String text, double size) => pw.Text(
        text,
        style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold),
      );

  /// The PDF library cannot join Telugu and Kannada letters, so a line that has
  /// them is drawn by Flutter and placed as a sharp picture.
  static Future<pw.Widget> _text(
    String text,
    double width, {
    double size = 11,
    bool bold = false,
  }) async {
    if (!text.contains(RegExp('[\u0900-\u0DFF]'))) {
      return pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      );
    }
    const sharpness = 3.0;
    final painter = paint.TextPainter(
      textDirection: ui.TextDirection.ltr,
      text: paint.TextSpan(
        text: text,
        style: paint.TextStyle(
          fontFamily: AppTypography.family,
          fontFamilyFallback: AppTypography.fallback,
          fontSize: size,
          fontWeight: bold ? ui.FontWeight.w700 : ui.FontWeight.w500,
          color: const ui.Color(0xFF000000),
        ),
      ),
    )..layout(maxWidth: width);
    final (w, h) = (painter.width.ceilToDouble(), painter.height);
    final recorder = ui.PictureRecorder();
    painter.paint(ui.Canvas(recorder)..scale(sharpness), ui.Offset.zero);
    painter.dispose();
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (w * sharpness).ceil(),
      (h * sharpness).ceil(),
    );
    picture.dispose();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return pw.Image(
      pw.MemoryImage(png!.buffer.asUint8List()),
      width: w,
      height: h,
    );
  }

  static String _duration(int? minutes) {
    if (minutes == null || minutes <= 0) return '';
    final (hours, rest) = (minutes ~/ 60, minutes % 60);
    if (hours == 0) return '$rest min';
    return rest == 0 ? '$hours h' : '$hours h $rest min';
  }
}
