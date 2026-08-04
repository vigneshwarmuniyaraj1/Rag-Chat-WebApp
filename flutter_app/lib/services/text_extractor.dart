import 'dart:typed_data';

import 'text_extractor_io.dart'
    if (dart.library.js_interop) 'text_extractor_web.dart' as impl;

class TextExtractionException implements Exception {
  TextExtractionException(this.message);

  final String message;

  @override
  String toString() => message;
}

Future<String> extractText(Uint8List bytes, String fileName) {
  final extension = fileName.split('.').last.toLowerCase();
  return impl.extractForExtension(bytes, extension);
}
