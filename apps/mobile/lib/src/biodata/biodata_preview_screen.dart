import 'dart:ui' as ui;

import 'package:bappa_core/bappa_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import 'biodata_sheet.dart';

/// Shows the finished biodata and shares it as an image or a PDF.
///
/// The sheet is drawn on the phone, where Flutter shapes Devanagari and other
/// Indic scripts correctly, then captured as a PNG. The PDF holds that image.
class BiodataPreviewScreen extends StatefulWidget {
  const BiodataPreviewScreen({
    super.key,
    required this.biodata,
    required this.schema,
    this.photo,
  });

  final Biodata biodata;
  final FormSchema schema;
  final Uint8List? photo;

  @override
  State<BiodataPreviewScreen> createState() => _BiodataPreviewScreenState();
}

class _BiodataPreviewScreenState extends State<BiodataPreviewScreen> {
  final _sheetKey = GlobalKey();
  Future<(Strings, Strings?)>? _strings;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.read(context);
    _strings ??= () async {
      final first = await app.stringsFor(widget.biodata.lang);
      final second = widget.biodata.secondLang == null
          ? null
          : await app.stringsFor(widget.biodata.secondLang!);
      return (first, second);
    }();
  }

  Future<Uint8List> _png() async {
    final boundary =
        _sheetKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  String get _fileBase {
    final name = widget.biodata.name.replaceAll(
      RegExp(r'[^\p{L}\p{N}]+', unicode: true),
      '_',
    );
    return name.isEmpty ? 'biodata' : 'biodata_$name';
  }

  Future<void> _share({required bool pdf}) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    setState(() => _busy = true);
    try {
      final png = await _png();
      final XFile file;
      if (pdf) {
        final doc = pw.Document(
          title: widget.biodata.name,
          creator: 'BappaApp',
        );
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
          ),
        );
        file = XFile.fromData(
          await doc.save(),
          name: '$_fileBase.pdf',
          mimeType: 'application/pdf',
        );
      } else {
        file = XFile.fromData(
          png,
          name: '$_fileBase.png',
          mimeType: 'image/png',
        );
      }
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [file.name],
          text: widget.biodata.name,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      // Browsers without the Web Share API (most desktop ones) get a download.
      if (kIsWeb && result.status == ShareResultStatus.unavailable) {
        await file.saveTo(file.name);
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('common.error'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final catalog = app.biodataCatalog;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('biodata.preview'))),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _share(pdf: false),
                  icon: const Icon(Icons.image_outlined),
                  label: Text(app.t('biodata.share_image')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _share(pdf: true),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(app.t('biodata.share_pdf')),
                ),
              ),
            ],
          ),
        ),
      ),
      body: catalog == null
          ? Center(child: Text(app.t('common.error')))
          : FutureBuilder<(Strings, Strings?)>(
              future: _strings,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text(app.t('common.error')));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final (first, second) = snap.data!;
                return InteractiveViewer(
                  maxScale: 4,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: FittedBox(
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                blurRadius: 8,
                                color: Color(0x33000000),
                              ),
                            ],
                          ),
                          child: RepaintBoundary(
                            key: _sheetKey,
                            child: BiodataSheet(
                              biodata: widget.biodata,
                              schema: widget.schema,
                              template: catalog.template(
                                widget.biodata.template,
                              ),
                              header: catalog.header(widget.biodata.header),
                              strings: first,
                              second: second,
                              photo: widget.photo,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
