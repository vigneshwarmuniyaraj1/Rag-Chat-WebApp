import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'text_extractor.dart' show TextExtractionException;

const String _pdfJsUrl =
    'https://cdn.jsdelivr.net/npm/pdfjs-dist@4.0.379/build/pdf.min.mjs';
const String _pdfJsWorkerUrl =
    'https://cdn.jsdelivr.net/npm/pdfjs-dist@4.0.379/build/pdf.worker.min.mjs';

JSObject? _pdfjs;

Future<JSObject> _loadPdfJs() async {
  final cached = _pdfjs;
  if (cached != null) {
    return cached;
  }
  final module = await importModule(_pdfJsUrl.toJS)
      .toDart
      .timeout(const Duration(seconds: 20));
  final workerOptions = module.getProperty<JSObject>('GlobalWorkerOptions'.toJS);
  workerOptions.setProperty('workerSrc'.toJS, _pdfJsWorkerUrl.toJS);
  _pdfjs = module;
  return module;
}

Future<String> extractForExtension(Uint8List bytes, String extension) async {
  switch (extension) {
    case 'txt':
      return utf8.decode(bytes);
    case 'pdf':
      return _extractPdfText(bytes);
    default:
      throw TextExtractionException('Unsupported file type: .$extension');
  }
}

Future<String> _extractPdfText(Uint8List bytes) async {
  final pdfjs = await _loadPdfJs();

  final params = JSObject();
  params.setProperty('data'.toJS, bytes.toJS);

  final loadingTask = pdfjs.callMethod<JSObject>('getDocument'.toJS, params);
  final document = await loadingTask
      .getProperty<JSPromise<JSObject>>('promise'.toJS)
      .toDart;
  final numPages = document.getProperty<JSNumber>('numPages'.toJS).toDartInt;
  final pageTexts = <String>[];

  for (var i = 1; i <= numPages; i++) {
    final page = await document
        .callMethod<JSPromise<JSObject>>('getPage'.toJS, i.toJS)
        .toDart;
    final textContent = await page
        .callMethod<JSPromise<JSObject>>('getTextContent'.toJS)
        .toDart;
    final items = textContent.getProperty<JSArray<JSObject>>('items'.toJS);
    final pageText = items.toDart
        .map((item) =>
            item.getProperty<JSString?>('str'.toJS)?.toDart ?? '')
        .join(' ');
    pageTexts.add(pageText);
  }

  return pageTexts.join('\n');
}
