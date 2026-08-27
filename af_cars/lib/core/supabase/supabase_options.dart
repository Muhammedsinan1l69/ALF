import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase project configuration for AF Cars.
///
/// After creating the project in the Supabase dashboard:
///   Project Settings -> API -> copy "Project URL" and the "anon/public" key,
/// then paste them below. Run [supabase_schema.sql] (or the .txt copy) in the
/// Supabase SQL Editor first so the tables, bucket and policies exist.
///
/// The app still works fully offline when Supabase is not configured yet.
class AppSupabaseOptions {
  AppSupabaseOptions._();

  /// Replace with your project URL, e.g. https://abcdefghijklm.supabase.co
  static const String projectUrl = 'https://hvsjipxiqngsgcnbwjmf.supabase.co';

  /// Replace with your anon/public (publishable) key from Project Settings ->
  /// API. Supabase 2.x passes it as the publishable key.
  static const String publishableKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imh2c2ppcHhpcW5nc2djbmJ3am1mIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODc4MzI1NDUsImV4cCI6MjEwMzQwODU0NX0.XuoOZX3CqR_vPfq4mIywj9w2kYvO_-04AjMIQfGcklk';

  /// Storage bucket created by supabase_schema.sql.
  static const String storageBucket = 'vehicles';

  static bool get isConfigured =>
      !projectUrl.startsWith('https://YOUR') &&
      !publishableKey.startsWith('YOUR') &&
      projectUrl.contains('supabase.co');

  static bool _initialized = false;

  /// Initializes the Supabase singleton once and returns the shared client.
  /// Callers must check [isConfigured] first.
  static Future<SupabaseClient> client() async {
    if (!_initialized) {
      await Supabase.initialize(
        url: projectUrl,
        publishableKey: publishableKey,
      );
      _initialized = true;
    }
    return Supabase.instance.client;
  }
}
