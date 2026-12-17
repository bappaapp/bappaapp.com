import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

/// Captures the [RepaintBoundary] under [key] as a PNG at [pixelRatio].
Future<Uint8List> capturePng(GlobalKey key, {double pixelRatio = 3}) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// A safe file name from [title], such as "biodata_सई_पाटील".
String fileBase(String prefix, String title) {
  final name = title.replaceAll(
    RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true),
    '_',
  );
  return name.isEmpty ? prefix : '${prefix}_$name';
}

/// Shares [png] as an image, or wrapped in a one-page PDF of [pageFormat].
/// Browsers without a share sheet (most desktop ones) download the file.
Future<void> sharePng(
  BuildContext context,
  Uint8List png, {
  required String name,
  required String text,
  bool pdf = false,
  PdfPageFormat pageFormat = PdfPageFormat.a4,
}) async {
  final box = context.findRenderObject() as RenderBox?;
  final XFile file;
  if (pdf) {
    final doc = pw.Document(title: text, creator: 'BappaApp');
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
      ),
    );
    file = XFile.fromData(
      await doc.save(),
      name: '$name.pdf',
      mimeType: 'application/pdf',
    );
  } else {
    file = XFile.fromData(png, name: '$name.png', mimeType: 'image/png');
  }
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [file],
      fileNameOverrides: [file.name],
      text: text,
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    ),
  );
  if (kIsWeb && result.status == ShareResultStatus.unavailable) {
    await file.saveTo(file.name);
  }
}
