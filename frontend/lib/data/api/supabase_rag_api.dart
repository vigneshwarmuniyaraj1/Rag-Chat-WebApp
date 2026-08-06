import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:rag_chat_webapp/data/api/rag_api.dart';
import 'package:rag_chat_webapp/data/models/ask_response.dart';
import 'package:rag_chat_webapp/data/models/file_item.dart';
import 'package:rag_chat_webapp/data/models/process_result.dart';
import 'package:rag_chat_webapp/data/text_extraction/text_extractor.dart';

class RagApiException implements Exception {
  RagApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SupabaseRagApi implements RagApi {
  SupabaseRagApi(this._client);

  final SupabaseClient _client;

  @override
  Future<AskResponse> ask(String question) async {
    final response = await _client.functions.invoke(
      'ask-question',
      body: {'question': question},
    );
    if (response.status >= 400 || response.data == null) {
      throw RagApiException('ask-question failed (HTTP ${response.status}).');
    }
    return AskResponse.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<ProcessResult> processFile(FileItem file) async {
    final String content;
    try {
      content = await extractText(file.bytes, file.name);
    } on TextExtractionException catch (e) {
      throw RagApiException(e.message);
    }
    final response = await _client.functions.invoke(
      'process-file',
      body: {
        'content': content,
        'file_name': file.name,
      },
    );
    if (response.status >= 400 || response.data == null) {
      throw RagApiException('process-file failed (HTTP ${response.status}).');
    }
    return ProcessResult.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}
