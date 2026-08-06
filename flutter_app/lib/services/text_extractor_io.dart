import 'dart:convert';
import 'dart:typed_data';

import 'text_extractor.dart' show TextExtractionException;

Future<String> extractForExtension(Uint8List bytes, String extension) {
  switch (extension) {
    case 'txt':
      return Future.value(utf8.decode(bytes));
    case 'pdf':
      return Future.error(
        TextExtractionException(
          'PDF text extraction requires a web environment.',
        ),
      );
    default:
      return Future.error(
        TextExtractionException('Unsupported file type: .$extension'),
      );
  }
}
