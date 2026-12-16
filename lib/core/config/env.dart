import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Variables del archivo `.env`, empaquetado en el APK al compilar.
abstract final class Env {
  static Future<void> load() => dotenv.load(fileName: '.env');

  static String get supabaseUrl => _required('SUPABASE_URL');
  static String get supabaseKey => _required('SUPABASE_PUBLISHABLE_KEY');

  /// Sin clave, la tarjeta de llegada ofrece reintentar; el resto funciona.
  static String get orsKey => dotenv.env['ORS_API_KEY']?.trim() ?? '';

  static String _required(String name) {
    final value = dotenv.env[name];
    if (value == null || value.isEmpty) {
      throw StateError('Falta $name en el archivo .env');
    }
    return value;
  }
}
