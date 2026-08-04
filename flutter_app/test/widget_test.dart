import 'package:flutter_test/flutter_test.dart';

import 'package:rag_chat_webapp/main.dart';
import 'package:rag_chat_webapp/models/ask_response.dart';
import 'package:rag_chat_webapp/models/file_item.dart';
import 'package:rag_chat_webapp/models/process_result.dart';
import 'package:rag_chat_webapp/services/rag_api.dart';

class _FakeRagApi implements RagApi {
  @override
  Future<AskResponse> ask(String question) async =>
      const AskResponse(answer: 'fake answer');

  @override
  Future<ProcessResult> processFile(FileItem file) async =>
      const ProcessResult(chunksCreated: 1);
}

void main() {
  testWidgets('app boots and shows both navigation tabs', (tester) async {
    await tester.pumpWidget(RagChatApp(api: _FakeRagApi()));

    expect(find.text('RAG Chat WebApp'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
  });
}
