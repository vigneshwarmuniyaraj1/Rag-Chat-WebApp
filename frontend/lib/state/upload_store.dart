import 'package:flutter/foundation.dart';

import 'package:rag_chat_webapp/data/api/rag_api.dart';
import 'package:rag_chat_webapp/data/models/file_item.dart';

class UploadStore extends ChangeNotifier {
  UploadStore(this._api);

  final RagApi _api;

  static const int maxFiles = 10;
  static const Set<String> allowedExtensions = {'txt', 'pdf'};

  final List<FileItem> _files = [];

  List<FileItem> get files => List.unmodifiable(_files);

  bool get hasFiles => _files.isNotEmpty;

  bool get isFull => _files.length >= maxFiles;

  bool get isBusy => _files.any(
        (f) =>
            f.status == FileUploadStatus.extracting ||
            f.status == FileUploadStatus.processing,
      );

  void addFiles(List<FileItem> newFiles) {
    for (final file in newFiles) {
      if (_files.length >= maxFiles) {
        break;
      }
      _files.add(file);
      _processOne(file);
    }
    notifyListeners();
  }

  Future<void> _processOne(FileItem file) async {
    file.status = FileUploadStatus.extracting;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 350));
    file.status = FileUploadStatus.processing;
    notifyListeners();
    try {
      final result = await _api.processFile(file);
      file.status = FileUploadStatus.processed;
      file.chunksCreated = result.chunksCreated;
      file.errorMessage = null;
    } catch (e) {
      file.status = FileUploadStatus.failed;
      file.errorMessage = e.toString();
    }
    notifyListeners();
  }

  void removeFile(FileItem file) {
    _files.remove(file);
    notifyListeners();
  }

  void clear() {
    _files.clear();
    notifyListeners();
  }
}
