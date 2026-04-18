import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  const SupabaseService();

  bool get isInitialized {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  SupabaseClient get client => Supabase.instance.client;
}

