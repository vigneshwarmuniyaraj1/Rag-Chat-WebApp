import 'package:flutter/material.dart';
import 'package:rag_chat_webapp/services/rag_api.dart';

import 'change_notifiers/upload_store.dart';
import 'screens/home_screen.dart';
import 'services/supabase_rag_api.dart';
import 'services/supabase_service.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  
  final supabaseUrl = dotenv.env['SUPABASE_URL']!;
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY']!;
  
  SupabaseService.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(RagChatApp(api: SupabaseRagApi(SupabaseService.client)));
}

class RagChatApp extends StatelessWidget {
  const RagChatApp({super.key, required this.api});

  final RagApi api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RAG Chat WebApp',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      home: HomeScreen(api: api, store: UploadStore(api)),
    );
  }
}
