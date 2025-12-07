import 'package:csv/csv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show File, Platform, Directory;
import 'package:path_provider/path_provider.dart';
import 'dart:convert';

// Only import on web - use conditional import properly
import 'csv_web_helper.dart' if (dart.library.io) 'csv_stub_helper.dart';

class CSVExporter {
  static final supabase = Supabase.instance.client;

  // Helper function to clean and escape text for CSV
  static String _cleanText(dynamic value) {
    if (value == null) return '';
    String text = value.toString().trim();
    // Replace newlines and carriage returns with space
    text = text.replaceAll('\n', ' ').replaceAll('\r', ' ');
    // Replace multiple spaces with single space
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    text = text.replaceAll(',', ' ');
    return text;
  }

  // Format dates to readable string (YYYY-MM-DD)
  static String _formatDate(dynamic value) {
    if (value == null || value.toString().isEmpty) return '';
    try {
      DateTime date;
      if (value is DateTime) {
        date = value;
      } else {
        date = DateTime.parse(value.toString());
      }
      // Add apostrophe prefix to force Excel to treat as text
      return "'${DateFormat('yyyy-MM-dd').format(date)}";
    } catch (e) {
      return value.toString();
    }
  }

  // Format datetime to readable string (YYYY-MM-DD HH:mm:ss)
  static String _formatDateTime(dynamic value) {
    if (value == null || value.toString().isEmpty) return '';
    try {
      DateTime dateTime;
      if (value is DateTime) {
        dateTime = value;
      } else {
        dateTime = DateTime.parse(value.toString());
      }
      // Add apostrophe prefix
      return "'${DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime)}";
    } catch (e) {
      return value.toString();
    }
  }

  // Format time to readable string (HH:mm:ss)
  static String _formatTime(dynamic value) {
    if (value == null || value.toString().isEmpty) return '';
    try {
      // If it's already a time string, return it
      if (value.toString().contains(':')) {
        return value.toString();
      }
      // Otherwise try to parse as DateTime
      DateTime time = DateTime.parse(value.toString());
      return DateFormat('HH:mm:ss').format(time);
    } catch (e) {
      return value.toString();
    }
  }

  // Format numbers to prevent scientific notation
  static String _formatNumber(dynamic value) {
    if (value == null || value.toString().isEmpty) return '';
    return value.toString();
  }

  // Format boolean values
  static String _formatBoolean(dynamic value) {
    if (value == null) return '';
    if (value is bool) {
      return value ? 'Yes' : 'No';
    }
    return value.toString();
  }

  // Get Downloads directory path with proper validation
  static Future<String> _getDownloadsPath() async {
    if (Platform.isWindows) {
      final userProfile = Platform.environment['USERPROFILE'];
      if (userProfile != null) {
        final downloadsPath = '$userProfile\\Downloads';
        final directory = Directory(downloadsPath);
        
        if (await directory.exists()) {
          return downloadsPath;
        }
      }
      // Fallback to Documents if Downloads doesn't exist
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    } else if (Platform.isMacOS) {
      final user = Platform.environment['USER'];
      if (user != null) {
        final downloadsPath = '/Users/$user/Downloads';
        final directory = Directory(downloadsPath);
        
        if (await directory.exists()) {
          return downloadsPath;
        }
      }
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    } else if (Platform.isLinux) {
      final home = Platform.environment['HOME'];
      if (home != null) {
        final downloadsPath = '$home/Downloads';
        final directory = Directory(downloadsPath);
        
        if (await directory.exists()) {
          return downloadsPath;
        }
      }
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    } else {
      // For mobile platforms
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    }
  }

  static Future<bool> exportYearData(int year) async {
    try {
      print('Starting export for year $year...');
      final startDate = DateTime(year, 1, 1);
      final endDate = DateTime(year, 12, 31);

      // Fetch all data for the year
      print('Fetching patients...');
      final patients = await _fetchPatients(startDate, endDate);
      print('Found ${patients.length} patients');
      
      print('Fetching appointments...');
      final appointments = await _fetchAppointments(startDate, endDate);
      print('Found ${appointments.length} appointments');
      
      print('Fetching diagnoses...');
      final diagnoses = await _fetchDiagnoses(startDate, endDate);
      print('Found ${diagnoses.length} diagnoses');
      
      print('Fetching treatments...');
      final treatments = await _fetchTreatments(startDate, endDate);
      print('Found ${treatments.length} treatments');
      
      print('Fetching medical history...');
      final medicalHistory = await _fetchMedicalHistory(startDate, endDate);
      print('Found ${medicalHistory.length} medical history records');
      
      print('Fetching lab tests...');
      final labTests = await _fetchLabTests(startDate, endDate);
      print('Found ${labTests.length} lab tests');
      
      print('Fetching sexual health...');
      final sexualHealth = await _fetchSexualHealth(startDate, endDate);
      print('Found ${sexualHealth.length} sexual health records');
      
      print('Fetching symptoms...');
      final symptoms = await _fetchSymptoms(startDate, endDate);
      print('Found ${symptoms.length} symptom records');
      
      print('Fetching day closures...');
      final dayClosures = await _fetchDayClose(startDate, endDate);
      print('Found ${dayClosures.length} day closure records');
      
      print('Fetching RSW location tracking...');
      final rswTracking = await _fetchRSWLocationTracking(startDate, endDate);
      print('Found ${rswTracking.length} RSW location tracking records');

      // Create CSV files with all data
      if (patients.isNotEmpty) {
        print('Creating patients CSV...');
        await _createPatientsCSV(year, patients);
      }
      
      if (appointments.isNotEmpty) {
        print('Creating appointments CSV...');
        await _createAppointmentsCSV(year, appointments);
      }
      
      if (diagnoses.isNotEmpty) {
        print('Creating diagnoses CSV...');
        await _createDiagnosesCSV(year, diagnoses);
      }
      
      if (treatments.isNotEmpty) {
        print('Creating treatments CSV...');
        await _createTreatmentsCSV(year, treatments);
      }
      
      if (medicalHistory.isNotEmpty) {
        print('Creating medical history CSV...');
        await _createMedicalHistoryCSV(year, medicalHistory);
      }
      
      if (labTests.isNotEmpty) {
        print('Creating lab tests CSV...');
        await _createLabTestsCSV(year, labTests);
      }
      
      if (sexualHealth.isNotEmpty) {
        print('Creating sexual health CSV...');
        await _createSexualHealthCSV(year, sexualHealth);
      }
      
      if (symptoms.isNotEmpty) {
        print('Creating symptoms CSV...');
        await _createSymptomsCSV(year, symptoms);
      }
      
      if (dayClosures.isNotEmpty) {
        print('Creating day closures CSV...');
        await _createDayClosuresCSV(year, dayClosures);
      }
      
      if (rswTracking.isNotEmpty) {
        print('Creating RSW location tracking CSV...');
        await _createRSWTrackingCSV(year, rswTracking);
      }

      print('Export completed successfully!');
      return true;

    } catch (e) {
      print('Error exporting CSV: $e');
      print('Stack trace: ${StackTrace.current}');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> _fetchPatients(
      DateTime startDate, DateTime endDate) async {
    final medicalHistory = await supabase
        .from('medical_history')
        .select('patient_id, date')
        .gte('date', startDate.toIso8601String().split('T')[0])
        .lte('date', endDate.toIso8601String().split('T')[0]);

    final patientIds = medicalHistory.map((m) => m['patient_id']).toSet().toList();

    if (patientIds.isEmpty) return [];

    const int chunkSize = 500;
    List<Map<String, dynamic>> allPatients = [];

    for (int i = 0; i < patientIds.length; i += chunkSize) {
      final chunk = patientIds.sublist(
          i, (i + chunkSize > patientIds.length) ? patientIds.length : i + chunkSize);

      final patients = await supabase
          .from('patient')
          .select('*')
          .in_('patient_id', chunk);

      allPatients.addAll(List<Map<String, dynamic>>.from(patients));
    }

    return allPatients;
  }

  static Future<List<Map<String, dynamic>>> _fetchAppointments(
      DateTime startDate, DateTime endDate) async {
    final appointments = await supabase
        .from('appointment')
        .select('*, patient:patient_id(*)')
        .gte('appointment_date', startDate.toIso8601String())
        .lte('appointment_date', endDate.toIso8601String());

    return List<Map<String, dynamic>>.from(appointments);
  }

  static Future<List<Map<String, dynamic>>> _fetchDiagnoses(
      DateTime startDate, DateTime endDate) async {
    final diagnoses = await supabase
        .from('diagnosis')
        .select('*, patient:patient_id(*)')
        .gte('date', startDate.toIso8601String().split('T')[0])
        .lte('date', endDate.toIso8601String().split('T')[0]);

    return List<Map<String, dynamic>>.from(diagnoses);
  }

  static Future<List<Map<String, dynamic>>> _fetchTreatments(
      DateTime startDate, DateTime endDate) async {
    final treatments = await supabase
        .from('treatment_plan')
        .select('*, patient:patient_id(*)')
        .gte('date', startDate.toIso8601String().split('T')[0])
        .lte('date', endDate.toIso8601String().split('T')[0]);

    return List<Map<String, dynamic>>.from(treatments);
  }

  static Future<List<Map<String, dynamic>>> _fetchMedicalHistory(
      DateTime startDate, DateTime endDate) async {
    final history = await supabase
        .from('medical_history')
        .select('*, patient:patient_id(*)')
        .gte('date', startDate.toIso8601String().split('T')[0])
        .lte('date', endDate.toIso8601String().split('T')[0]);

    return List<Map<String, dynamic>>.from(history);
  }

  static Future<List<Map<String, dynamic>>> _fetchLabTests(
      DateTime startDate, DateTime endDate) async {
    final tests = await supabase
        .from('laboratory_test')
        .select('*, patient:patient_id(*)')
        .gte('date', startDate.toIso8601String().split('T')[0])
        .lte('date', endDate.toIso8601String().split('T')[0]);

    return List<Map<String, dynamic>>.from(tests);
  }

  static Future<List<Map<String, dynamic>>> _fetchSexualHealth(
      DateTime startDate, DateTime endDate) async {
    final health = await supabase
        .from('sexual_and_reproductive_health')
        .select('*, patient:patient_id(*)')
        .gte('date', startDate.toIso8601String().split('T')[0])
        .lte('date', endDate.toIso8601String().split('T')[0]);

    return List<Map<String, dynamic>>.from(health);
  }

  static Future<List<Map<String, dynamic>>> _fetchSymptoms(
      DateTime startDate, DateTime endDate) async {
    final symptoms = await supabase
        .from('symptoms_and_current_complaint')
        .select('*, patient:patient_id(*)')
        .gte('date', startDate.toIso8601String().split('T')[0])
        .lte('date', endDate.toIso8601String().split('T')[0]);

    return List<Map<String, dynamic>>.from(symptoms);
  }

  static Future<List<Map<String, dynamic>>> _fetchDayClose(
      DateTime startDate, DateTime endDate) async {
    final closures = await supabase
        .from('day_close')
        .select('*')
        .gte('date', startDate.toIso8601String().split('T')[0])
        .lte('date', endDate.toIso8601String().split('T')[0])
        .order('date', ascending: false);

    return List<Map<String, dynamic>>.from(closures);
  }

  static Future<List<Map<String, dynamic>>> _fetchRSWLocationTracking(
      DateTime startDate, DateTime endDate) async {
    final tracking = await supabase
        .from('rsw_location_tracking')
        .select('*')
        .gte('last_visitation_date', startDate.toIso8601String().split('T')[0])
        .lte('last_visitation_date', endDate.toIso8601String().split('T')[0])
        .order('last_updated', ascending: false);

    return List<Map<String, dynamic>>.from(tracking);
  }

  static Future<void> _createPatientsCSV(
      int year, List<Map<String, dynamic>> patients) async {
    List<List<dynamic>> rows = [];
    
    // Add header row
    rows.add([
      'Patient ID',
      'Patient Number',
      'Username',
      'Last Name',
      'First Name',
      'Middle Name',
      'Suffix',
      'Birthday',
      'Place of Birth',
      'House Number',
      'Street',
      'Barangay',
      'City',
      'Province',
      'Zip Code',
      'Email',
      'Contact Number',
      'Civil Status',
      'Sex',
      'RSW',
      'Work Address',
      'Last RSW Visit Date',
    ]);

    // Add data rows
    for (var patient in patients) {
      rows.add([
        _cleanText(patient['patient_id']),
        _formatNumber(patient['patient_number']),
        _cleanText(patient['username']),
        _cleanText(patient['last_name']),
        _cleanText(patient['first_name']),
        _cleanText(patient['middle_name']),
        _cleanText(patient['suffix']),
        _formatDate(patient['birthday']),
        _cleanText(patient['place_of_birth']),
        _cleanText(patient['house_number']),
        _cleanText(patient['street']),
        _cleanText(patient['barangay']),
        _cleanText(patient['city']),
        _cleanText(patient['province']),
        _formatNumber(patient['zip_code']),
        _cleanText(patient['email']),
        _formatNumber(patient['contact_number']),
        _cleanText(patient['civil_status']),
        _cleanText(patient['sex']),
        _formatBoolean(patient['rsw']),
        _cleanText(patient['work_address']),
        _formatDate(patient['last_rsw_visit_date']),
      ]);
    }

    print('Patients CSV has ${rows.length} rows (including header)');
    await _saveCSV('patients_$year.csv', rows);
  }

  static Future<void> _createSexualHealthCSV(
      int year, List<Map<String, dynamic>> health) async {
    List<List<dynamic>> rows = [];
    
    // Add header row
    rows.add([
      'ID',
      'Patient ID',
      'Patient Number',
      'Patient Name',
      'Number of Sex Partners',
      'Use of Contraceptives',
      'History of Unprotected Sex',
      'Date of Last Sexual Encounter',
      'Menstrual History',
      'Pregnancy History',
      'Date',
      'Time Stored',
      'Treatment ID',
    ]);

    // Add data rows
    for (var record in health) {
      final patient = record['patient'];
      final patientName = patient != null
          ? '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'.trim()
          : '';

      rows.add([
        _formatNumber(record['id']),
        _cleanText(record['patient_id']),
        _formatNumber(patient?['patient_number']),
        _cleanText(patientName),
        _formatNumber(record['number_of_sex_partner']),
        _cleanText(record['use_of_contraceptives']),
        _cleanText(record['history_of_unprotected_sex']),
        _formatDate(record['date_of_last_sexual_encounter']),
        _cleanText(record['menstrual_history']),
        _cleanText(record['pregnancy_history']),
        _formatDate(record['date']),
        _formatTime(record['time_stored']),
        _cleanText(record['treatment_id']),
      ]);
    }

    print('Sexual & Reproductive Health CSV has ${rows.length} rows (including header)');
    await _saveCSV('sexual_reproductive_health_$year.csv', rows);
  }

  static Future<void> _createAppointmentsCSV(
      int year, List<Map<String, dynamic>> appointments) async {
    List<List<dynamic>> rows = [];
    
    rows.add([
      'ID',
      'Patient ID',
      'Patient Number',
      'Patient Name',
      'Appointment Date',
      'Type of Patient',
      'Purpose',
      'Status',
      'Notes',
      'Updated At',
    ]);

    for (var appointment in appointments) {
      final patient = appointment['patient'];
      final patientName = patient != null
          ? '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'.trim()
          : '';

      rows.add([
        _formatNumber(appointment['id']),
        _cleanText(appointment['patient_id']),
        _formatNumber(patient?['patient_number']),
        _cleanText(patientName),
        _formatDateTime(appointment['appointment_date']),
        _cleanText(appointment['type_of_patient']),
        _cleanText(appointment['purpose']),
        _cleanText(appointment['status']),
        _cleanText(appointment['notes']),
        _formatDateTime(appointment['updated_at']),
      ]);
    }

    await _saveCSV('appointments_$year.csv', rows);
  }

  static Future<void> _createDiagnosesCSV(
      int year, List<Map<String, dynamic>> diagnoses) async {
    List<List<dynamic>> rows = [];
    
    rows.add([
      'Diagnosis ID',
      'Patient ID',
      'Patient Number',
      'Patient Name',
      'Diagnosis Information',
      'Treatment ID',
      'Date',
      'Time Stored',
    ]);

    for (var diagnosis in diagnoses) {
      final patient = diagnosis['patient'];
      final patientName = patient != null
          ? '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'.trim()
          : '';

      rows.add([
        _cleanText(diagnosis['diagnosis_id']),
        _cleanText(diagnosis['patient_id']),
        _formatNumber(patient?['patient_number']),
        _cleanText(patientName),
        _cleanText(diagnosis['diagnosis_inf']),
        _cleanText(diagnosis['treatment_id']),
        _formatDate(diagnosis['date']),
        _formatTime(diagnosis['time_stored']),
      ]);
    }

    await _saveCSV('diagnoses_$year.csv', rows);
  }

  static Future<void> _createTreatmentsCSV(
      int year, List<Map<String, dynamic>> treatments) async {
    List<List<dynamic>> rows = [];
    
    rows.add([
      'Treatment ID',
      'Patient ID',
      'Patient Number',
      'Patient Name',
      'Prescription',
      'Quantity',
      'Frequency',
      'For Referral',
      'Follow Up Check Up',
      'Date',
      'Validity Date',
      'Active',
      'Notes',
      'Time Stored',
    ]);

    for (var treatment in treatments) {
      final patient = treatment['patient'];
      final patientName = patient != null
          ? '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'.trim()
          : '';

      rows.add([
        _cleanText(treatment['treatment_id']),
        _cleanText(treatment['patient_id']),
        _formatNumber(patient?['patient_number']),
        _cleanText(patientName),
        _cleanText(treatment['prescription']),
        _cleanText(treatment['quantity']),
        _cleanText(treatment['frequency']),
        _formatBoolean(treatment['for_referral']),
        _formatDate(treatment['follow_up_check_up']),
        _formatDate(treatment['date']),
        _formatDate(treatment['validity_date']),
        _formatBoolean(treatment['active']),
        _cleanText(treatment['notes']),
        _formatTime(treatment['time_stored']),
      ]);
    }

    await _saveCSV('treatments_$year.csv', rows);
  }

  static Future<void> _createMedicalHistoryCSV(
      int year, List<Map<String, dynamic>> history) async {
    List<List<dynamic>> rows = [];
    
    rows.add([
      'ID',
      'Patient ID',
      'Patient Number',
      'Patient Name',
      'Known Allergies',
      'Past/Current Medical Condition',
      'STI History',
      'Hospitalization History',
      'Current Medication',
      'Family Medical History',
      'Date',
      'Time Stored',
      'Treatment ID',
    ]);

    for (var record in history) {
      final patient = record['patient'];
      final patientName = patient != null
          ? '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'.trim()
          : '';

      rows.add([
        _formatNumber(record['id']),
        _cleanText(record['patient_id']),
        _formatNumber(patient?['patient_number']),
        _cleanText(patientName),
        _cleanText(record['known_allergies']),
        _cleanText(record['past_current_med_condition']),
        _cleanText(record['sti_history']),
        _cleanText(record['hospitalization_history']),
        _cleanText(record['current_medication']),
        _cleanText(record['family_med_history']),
        _formatDate(record['date']),
        _formatTime(record['time_stored']),
        _cleanText(record['treatment_id']),
      ]);
    }

    await _saveCSV('medical_history_$year.csv', rows);
  }

  static Future<void> _createLabTestsCSV(
      int year, List<Map<String, dynamic>> tests) async {
    List<List<dynamic>> rows = [];
    
    rows.add([
      'ID',
      'Patient ID',
      'Patient Number',
      'Patient Name',
      'Blood Tests',
      'Urinal Tests',
      'Swab Tests',
      'Pap Smear',
      'Physical Examination Findings',
      'Semenalysis',
      'Infection Status',
      'Date',
      'Time Stored',
      'Treatment ID',
    ]);

    for (var test in tests) {
      final patient = test['patient'];
      final patientName = patient != null
          ? '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'.trim()
          : '';

      rows.add([
        _formatNumber(test['id']),
        _cleanText(test['patient_id']),
        _formatNumber(patient?['patient_number']),
        _cleanText(patientName),
        _cleanText(test['blood_tests']),
        _cleanText(test['urinal_tests']),
        _cleanText(test['swab_tests']),
        _cleanText(test['pap_smear']),
        _cleanText(test['physical_examination_findings']),
        _cleanText(test['semenalysis']),
        _cleanText(test['infection_status']),
        _formatDate(test['date']),
        _formatTime(test['time_stored']),
        _cleanText(test['treatment_id']),
      ]);
    }

    await _saveCSV('lab_tests_$year.csv', rows);
  }

  static Future<void> _createSymptomsCSV(
      int year, List<Map<String, dynamic>> symptoms) async {
    List<List<dynamic>> rows = [];
    
    rows.add([
      'ID',
      'Patient ID',
      'Patient Number',
      'Patient Name',
      'Pain or Discomfort',
      'Abnormal Discharge',
      'Urinary Problems',
      'Symptoms',
      'Date',
      'Time Stored',
      'Treatment ID',
    ]);

    for (var symptom in symptoms) {
      final patient = symptom['patient'];
      final patientName = patient != null
          ? '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'.trim()
          : '';

      rows.add([
        _formatNumber(symptom['id']),
        _cleanText(symptom['patient_id']),
        _formatNumber(patient?['patient_number']),
        _cleanText(patientName),
        _cleanText(symptom['pain_or_discomfort']),
        _cleanText(symptom['abnormal_discharge']),
        _cleanText(symptom['urinary_problems']),
        _cleanText(symptom['symptoms']),
        _formatDate(symptom['date']),
        _formatTime(symptom['time_stored']),
        _cleanText(symptom['treatment_id']),
      ]);
    }

    await _saveCSV('symptoms_$year.csv', rows);
  }

  static Future<void> _createDayClosuresCSV(
      int year, List<Map<String, dynamic>> closures) async {
    List<List<dynamic>> rows = [];
    
    rows.add([
      'ID',
      'Date',
      'Description',
      'Updated At',
    ]);

    for (var closure in closures) {
      rows.add([
        _formatNumber(closure['id']),
        _formatDate(closure['date']),
        _cleanText(closure['description']),
        _formatDateTime(closure['updated_at']),
      ]);
    }

    await _saveCSV('day_closures_$year.csv', rows);
  }

  static Future<void> _createRSWTrackingCSV(
      int year, List<Map<String, dynamic>> tracking) async {
    List<List<dynamic>> rows = [];
    
    rows.add([
      'ID',
      'Barangay',
      'City',
      'RSW Count',
      'Active Cases Count',
      'Last Visitation Date',
      'Last Updated',
    ]);

    for (var record in tracking) {
      rows.add([
        _cleanText(record['id']),
        _cleanText(record['barangay']),
        _cleanText(record['city']),
        _formatNumber(record['rsw_count']),
        _formatNumber(record['active_cases_count']),
        _formatDate(record['last_visitation_date']),
        _formatDateTime(record['last_updated']),
      ]);
    }

    await _saveCSV('rsw_location_tracking_$year.csv', rows);
  }

  static Future<void> _saveCSV(String filename, List<List<dynamic>> rows) async {
    try {
      print('Saving CSV: $filename with ${rows.length} rows');
      
      // Convert to CSV
      String csv = const ListToCsvConverter(
        fieldDelimiter: ',',
        textDelimiter: '"',
        textEndDelimiter: '"',
        eol: '\n',
        delimitAllFields: true,
      ).convert(rows);

      print('CSV string length: ${csv.length} characters');

      if (kIsWeb) {
        // Web platform - use helper function
        await downloadCsvWeb(filename, csv);
      } else {
        // Desktop/Mobile platform - use dart:io with proper path validation
        final downloadsPath = await _getDownloadsPath();
        
        final filePath = '$downloadsPath${Platform.pathSeparator}$filename';
        final file = File(filePath);
        
        await file.writeAsString('\uFEFF$csv'); // Add BOM for Excel
        print('CSV saved to: ${file.path}');
      }
    } catch (e) {
      print('Error saving CSV $filename: $e');
      rethrow;
    }
  }
}