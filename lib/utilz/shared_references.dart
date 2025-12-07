import 'package:shared_preferences/shared_preferences.dart';

class LocalDiagnosisStorage {
  static const String key = "custom_diagnosis_list";

  static Future<List<String>> loadCustomDiagnoses() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? [];
  }

  static Future<void> addDiagnosis(String diagnosis) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(key) ?? [];

    if (!existing.contains(diagnosis)) {
      existing.add(diagnosis);
      await prefs.setStringList(key, existing);
    }
  }
}
