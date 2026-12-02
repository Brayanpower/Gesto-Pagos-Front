import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Guarda y restaura el borrador temporal del formulario de apertura de cuenta.
/// Nunca almacena contraseñas ni credenciales sensibles.
class OnboardingDraftStorage {
  OnboardingDraftStorage._();

  static const String _key = 'onboarding_draft_v1';

  static Future<void> saveDraft(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(data));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
