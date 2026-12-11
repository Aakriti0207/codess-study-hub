import 'package:pdfrx/pdfrx.dart';

typedef PdfSource = PdfDocumentRef Function(String asset);

PdfDocumentRef bundledPdf(String asset) => PdfDocumentRefAsset(asset);
