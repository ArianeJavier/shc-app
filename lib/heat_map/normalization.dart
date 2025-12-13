import 'dart:convert';
import 'package:flutter/services.dart';

class NormalizationService {
  static final NormalizationService _instance = NormalizationService._internal();
  factory NormalizationService() => _instance;

  NormalizationService._internal();

  Map<String, String> _provinceMap = {};
  Map<String, String> _cityMap = {};
  Map<String, String> _barangayMap = {};
  
  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;

  Future<void> loadNormalizationMap() async {
    if (_isLoaded) return; // Prevent duplicate loading
    
    try {
      final String jsonString =
          await rootBundle.loadString('assets/data/normalization.json');
      final Map<String, dynamic> jsonData = json.decode(jsonString);

      _provinceMap = Map<String, String>.from(jsonData['province_normalization'] ?? {});
      _cityMap = Map<String, String>.from(jsonData['city_normalization'] ?? {});
      _barangayMap = Map<String, String>.from(jsonData['barangay_normalization'] ?? {});
      
      _isLoaded = true;
      print('Normalization maps loaded: ${_cityMap.length} cities, ${_barangayMap.length} barangays');
    } catch (e) {
      print('Error loading normalization map: $e');
      rethrow;
    }
  }

  // -------------------------------
  // MAIN PUBLIC METHODS
  // -------------------------------

  String normalizeProvince(String input) {
    if (input.isEmpty) return input;
    String cleaned = _cleanBase(input);
    return _provinceMap[cleaned] ?? _toTitleCase(cleaned);
  }

  String normalizeCity(String input) {
    if (input.isEmpty) return input;
    
    String cleaned = _cleanBase(input);
    cleaned = _applyCommonRules(cleaned);

    // Try exact match first
    if (_cityMap.containsKey(cleaned)) {
      return _cityMap[cleaned]!;
    }

    // Try without common suffixes
    String withoutCity = cleaned.replaceAll(' city', '').trim();
    if (_cityMap.containsKey(withoutCity)) {
      return _cityMap[withoutCity]!;
    }

    // Return title case if no match
    return _toTitleCase(input);
  }

  String normalizeBarangay(String input) {
    if (input.isEmpty) return input;
    
    String cleaned = _cleanBase(input);
    cleaned = _applyCommonRules(cleaned);
    cleaned = _removeBarangayPrefixes(cleaned);
    
    // Try exact match first
    if (_barangayMap.containsKey(cleaned)) {
      return _barangayMap[cleaned]!;
    }

    // Try with roman numeral conversion
    String withArabic = _convertRomanNumerals(cleaned);
    if (_barangayMap.containsKey(withArabic)) {
      return _barangayMap[withArabic]!;
    }

    // Return title case if no match
    return _toTitleCase(input);
  }

  // Batch normalization for lists
  List<String> normalizeCities(List<String> cities) {
    return cities.map((city) => normalizeCity(city)).toList();
  }

  List<String> normalizeBarangays(List<String> barangays) {
    return barangays.map((barangay) => normalizeBarangay(barangay)).toList();
  }

  // Check if a city exists in the normalization map
  bool isValidCity(String city) {
    String cleaned = _cleanBase(city);
    cleaned = _applyCommonRules(cleaned);
    return _cityMap.containsKey(cleaned) || 
           _cityMap.containsKey(cleaned.replaceAll(' city', '').trim());
  }

  // Check if a barangay exists in the normalization map
  bool isValidBarangay(String barangay) {
    String cleaned = _cleanBase(barangay);
    cleaned = _applyCommonRules(cleaned);
    cleaned = _removeBarangayPrefixes(cleaned);
    return _barangayMap.containsKey(cleaned) || 
           _barangayMap.containsKey(_convertRomanNumerals(cleaned));
  }

  // Get all normalized cities (useful for dropdowns)
  List<String> getAllCities() {
    return _cityMap.values.toSet().toList()..sort();
  }

  // Get all normalized barangays (useful for dropdowns)
  List<String> getAllBarangays() {
    return _barangayMap.values.toSet().toList()..sort();
  }

  // -------------------------------
  // INTERNAL CLEANING HELPERS
  // -------------------------------

  /// Step 1: base lowercase + trim + remove punctuation
  String _cleanBase(String input) {
    String out = input.toLowerCase().trim();

    // Remove common punctuation
    out = out.replaceAll(RegExp(r'[(),.\-]'), ' ');
    
    // Normalize special characters
    out = out.replaceAll('ñ', 'n');
    out = out.replaceAll('ñ', 'n'); // Both encodings
    
    // Remove double spaces
    out = out.replaceAll(RegExp(r'\s+'), ' ');

    return out.trim();
  }

  /// Step 2: normalize common name patterns
  String _applyCommonRules(String input) {
    String out = input;

    // Remove "city" and "municipality"
    out = out.replaceAll(' city', '');
    out = out.replaceAll(' municipality', '');

    // Normalize saints (but keep full words for matching)
    // Note: We're not converting these anymore to match the JSON keys
    // out = out.replaceAll('santa ', 'sta ');
    // out = out.replaceAll('santo ', 'sto ');
    // out = out.replaceAll('saint ', 'san ');

    return out.trim();
  }

  /// Step 3: remove prefixes like barangay, brgy, etc.
  String _removeBarangayPrefixes(String input) {
    String out = input;

    // Remove common barangay prefixes
    final prefixes = ['barangay ', 'brgy ', 'brgy. ', 'pob ', 'pob. '];
    for (var prefix in prefixes) {
      if (out.startsWith(prefix)) {
        out = out.substring(prefix.length);
      }
    }

    // Remove (pob) and (pob.)
    out = out.replaceAll('(pob)', '');
    out = out.replaceAll('(pob.)', '');
    out = out.replaceAll('pob.', '');

    return out.trim();
  }

  /// Step 4: convert roman numerals → Arabic
  String _convertRomanNumerals(String input) {
    final romanMap = {
      ' i-': ' 1-',
      ' ii-': ' 2-',
      ' iii-': ' 3-',
      ' iv-': ' 4-',
      ' v-': ' 5-',
      ' vi-': ' 6-',
      ' vii-': ' 7-',
      ' viii-': ' 8-',
      ' ix-': ' 9-',
      ' x-': ' 10-',
      ' i ': ' 1 ',
      ' ii ': ' 2 ',
      ' iii ': ' 3 ',
      ' iv ': ' 4 ',
      ' v ': ' 5 ',
      ' vi ': ' 6 ',
      ' vii ': ' 7 ',
      ' viii ': ' 8 ',
      ' ix ': ' 9 ',
      ' x ': ' 10 ',
    };

    String out = ' ' + input + ' '; // Add spaces for matching

    romanMap.forEach((roman, arabic) {
      out = out.replaceAll(roman, arabic);
    });

    return out.trim();
  }

  /// Convert to title case
  String _toTitleCase(String input) {
    if (input.isEmpty) return input;
    
    return input.split(' ').map((word) {
      if (word.isEmpty) return word;
      
      // Handle special cases
      if (word.toLowerCase() == 'de' || 
          word.toLowerCase() == 'del' || 
          word.toLowerCase() == 'na') {
        return word.toLowerCase();
      }
      
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  // -------------------------------
  // DEBUG HELPERS
  // -------------------------------

  void debugPrintStats() {
    print('=== Normalization Service Stats ===');
    print('Loaded: $_isLoaded');
    print('Provinces: ${_provinceMap.length}');
    print('Cities: ${_cityMap.length}');
    print('Barangays: ${_barangayMap.length}');
    print('Unique Cities: ${_cityMap.values.toSet().length}');
    print('Unique Barangays: ${_barangayMap.values.toSet().length}');
  }

  String debugNormalizeCity(String input) {
    print('--- City Normalization Debug ---');
    print('Input: "$input"');
    String cleaned = _cleanBase(input);
    print('After cleanBase: "$cleaned"');
    cleaned = _applyCommonRules(cleaned);
    print('After commonRules: "$cleaned"');
    String result = _cityMap[cleaned] ?? cleaned;
    print('Result: "$result"');
    print('Found in map: ${_cityMap.containsKey(cleaned)}');
    return result;
  }

  String debugNormalizeBarangay(String input) {
    print('--- Barangay Normalization Debug ---');
    print('Input: "$input"');
    String cleaned = _cleanBase(input);
    print('After cleanBase: "$cleaned"');
    cleaned = _applyCommonRules(cleaned);
    print('After commonRules: "$cleaned"');
    cleaned = _removeBarangayPrefixes(cleaned);
    print('After removePrefixes: "$cleaned"');
    String withArabic = _convertRomanNumerals(cleaned);
    print('After romanNumerals: "$withArabic"');
    String result = _barangayMap[withArabic] ?? withArabic;
    print('Result: "$result"');
    print('Found in map: ${_barangayMap.containsKey(withArabic)}');
    return result;
  }
}