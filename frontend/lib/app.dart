import 'package:flutter/material.dart';

import 'package:rag_chat_webapp/core/theme.dart';
import 'package:rag_chat_webapp/data/api/rag_api.dart';
import 'package:rag_chat_webapp/screens/home_screen.dart';
import 'package:rag_chat_webapp/state/upload_store.dart';

class RagChatApp extends StatelessWidget {
  const RagChatApp({super.key, required this.api});

  final RagApi api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RAG Chat WebApp',
      theme: buildAppTheme(),
      home: HomeScreen(api: api, store: UploadStore(api)),
    );
  }
}
