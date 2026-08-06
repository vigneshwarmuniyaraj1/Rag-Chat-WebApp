import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:rag_chat_webapp/app.dart';
import 'package:rag_chat_webapp/data/api/supabase_rag_api.dart';
import 'package:rag_chat_webapp/data/supabase_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  final supabaseUrl = dotenv.env['SUPABASE_URL']!;
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY']!;

  SupabaseClientProvider.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(RagChatApp(api: SupabaseRagApi(SupabaseClientProvider.client)));
}
