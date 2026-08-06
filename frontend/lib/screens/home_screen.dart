import 'package:flutter/material.dart';

import 'package:rag_chat_webapp/data/api/rag_api.dart';
import 'package:rag_chat_webapp/screens/chat_screen.dart';
import 'package:rag_chat_webapp/screens/upload_screen.dart';
import 'package:rag_chat_webapp/state/upload_store.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api, required this.store});

  final RagApi api;
  final UploadStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RAG Chat WebApp')),
      body: IndexedStack(
        index: _index,
        children: [
          UploadScreen(store: widget.store),
          ChatScreen(api: widget.api),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.upload_file),
            label: 'Upload',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chat',
          ),
        ],
      ),
    );
  }
}
