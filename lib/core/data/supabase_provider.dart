import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabaseProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Traduce los errores de base de datos a algo que se pueda resolver.
String describeDataError(Object error) {
  if (error is PostgrestException &&
      (error.code == '42501' || error.code == 'PGRST205')) {
    return 'Faltan tablas o permisos en Supabase. Ejecuta supabase/schema.sql.';
  }
  return 'Revisa la conexión a internet.';
}
