import 'package:flutter_test/flutter_test.dart';

import 'package:rag_chat_webapp/app.dart';
import 'package:rag_chat_webapp/data/api/rag_api.dart';
import 'package:rag_chat_webapp/data/models/ask_response.dart';
import 'package:rag_chat_webapp/data/models/file_item.dart';
import 'package:rag_chat_webapp/data/models/process_result.dart';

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
