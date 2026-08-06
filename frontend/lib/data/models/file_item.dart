import 'dart:typed_data';

enum FileUploadStatus { queued, extracting, processing, processed, failed }

class FileItem {
  FileItem({
    required this.name,
    required this.bytes,
    this.status = FileUploadStatus.queued,
    this.errorMessage,
    this.chunksCreated,
  });

  final String name;
  final Uint8List bytes;
  FileUploadStatus status;
  String? errorMessage;
  int? chunksCreated;
}
