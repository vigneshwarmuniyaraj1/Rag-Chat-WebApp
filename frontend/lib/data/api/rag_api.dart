import 'package:rag_chat_webapp/data/models/ask_response.dart';
import 'package:rag_chat_webapp/data/models/file_item.dart';
import 'package:rag_chat_webapp/data/models/process_result.dart';

abstract class RagApi {
  Future<AskResponse> ask(String question);

  Future<ProcessResult> processFile(FileItem file);
}
