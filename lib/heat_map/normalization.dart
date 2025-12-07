import 'dart:convert';
import 'package:flutter/services.dart';

class NormalizationService {
  static final NormalizationService _instance = NormalizationService._internal();
  factory NormalizationService() => _instance;

  NormalizationService._internal();

  Map<String, String> _cityMap = {};
  Map<String, String> _barangayMap = {};
  
  // ADD THIS PROPERTY
  bool _isLoaded = false;
  bool get isLoaded => _isLoaded; // ADD THIS GETTER

  Future<void> loadNormalizationMap() async {
    // ADD THIS CHECK AT THE START
    if (_isLoaded) return; // Prevent duplicate loading
    
    try {
      final String jsonString =
          await rootBundle.loadString('assets/data/normalization.json');
    final Map<String, dynamic> jsonData = json.decode(jsonString);

   _cityMap = Map<String, String>.from(jsonData['city_normalization'] ?? {});
    _barangayMap =
        Map<String, String>.from(jsonData['barangay_normalization'] ?? {});
    
    _isLoaded = true; // Add this line
  } catch (e) {
    print('Error loading normalization map: $e');
    rethrow;
  }
}

  // -------------------------------
  // MAIN PUBLIC METHODS
  // -------------------------------

  String normalizeCity(String input) {
    String cleaned = _cleanBase(input);
    cleaned = _applyCommonRules(cleaned);

    return _cityMap[cleaned] ?? cleaned;
  }

  String normalizeBarangay(String input) {
    String cleaned = _cleanBase(input);

    cleaned = _applyCommonRules(cleaned);
    cleaned = _removeBarangayPrefixes(cleaned);
    cleaned = _convertRomanNumerals(cleaned);

    return _barangayMap[cleaned] ?? cleaned;
  }

  // -------------------------------
  // INTERNAL CLEANING HELPERS
  // -------------------------------

  /// Step 1: base lowercase + trim + remove punctuation
  String _cleanBase(String input) {
    String out = input.toLowerCase().trim();

    out = out.replaceAll(RegExp(r'[(),.]'), ' ');
    out = out.replaceAll(RegExp(r'\s+'), ' '); // remove double spaces

    return out.trim();
  }

  /// Step 2: normalize common name patterns
  String _applyCommonRules(String input) {
    String out = input;

    // Remove "city"
    out = out.replaceAll('city', '');

    // Normalize saints
    out = out.replaceAll('santa ', 'sta ');
    out = out.replaceAll('santo ', 'sto ');
    out = out.replaceAll('saint ', 'san ');

    return out.trim();
  }

  /// Step 3: remove prefixes like barangay, brgy, etc.
  String _removeBarangayPrefixes(String input) {
    String out = input;

    out = out.replaceAll('barangay ', '');
    out = out.replaceAll('brgy ', '');
    out = out.replaceAll('pob ', '');
    out = out.replaceAll('(pob)', '');
    out = out.replaceAll('pob.', '');

    return out.trim();
  }

  /// Step 4: convert roman numerals → Arabic
  String _convertRomanNumerals(String input) {
    final romanMap = {
      ' i': ' 1',
      ' ii': ' 2',
      ' iii': ' 3',
      ' iv': ' 4',
      ' v': ' 5',
      ' vi': ' 6',
      ' vii': ' 7',
      ' viii': ' 8',
      ' ix': ' 9',
      ' x': ' 10',
    };

    String out = input;

    romanMap.forEach((roman, arabic) {
      out = out.replaceAll(roman, arabic);
    });

    return out.trim();
  }
}
