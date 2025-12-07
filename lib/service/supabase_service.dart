import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class SupabaseService { 
  final uuid = Uuid();
  final supabase = Supabase.instance.client;

  // 🔹 Generate patient number
  Future<String> generatePatientNumber() async {
    final currentYear = DateTime.now().year;

    final response = await supabase
        .from('patient')
        .select('patient_number')
        .like('patient_number', '$currentYear-%')
        .order('patient_number', ascending: false)
        .limit(1);

    int nextNumber = 1;
    if (response.isNotEmpty) {
      final lastNumber = response.first['patient_number'];
      final parts = lastNumber.split('-');
      if (parts.length == 2) {
        final numPart = int.tryParse(parts[1]) ?? 0;
        nextNumber = numPart + 1;
      }
    }

    return '$currentYear-${nextNumber.toString().padLeft(4, '0')}';
  }

  // 🔹 Insert full patient record with treatment_id foreign key
  Future<void> insertFullPatientRecord(Map<String, dynamic> formData) async {
    final treatmentId = uuid.v4();

    // Step 1: Insert patient
    final patientId = await insertPatient({
      'last_name': formData['last_name'],
      'first_name': formData['first_name'],
      'middle_name': formData['middle_name'],
      'suffix': formData['suffix'],
      'place_of_birth': formData['place_of_birth'],
      'house_number': formData['house_number'],
      'street': formData['street'],
      'barangay': formData['barangay'],
      'city': formData['municipality'],
      'province': formData['province'],
      'zip_code': formData['zip_code'],
      'email': formData['email'],
      'contact_number': formData['contact_number'],
      'civil_status': formData['civil_status'],
      'sex': formData['sex'],
      'patient_number': formData['patient_number'],
      'birthday': formData['birthday'],
    });

    final today = DateTime.now().toIso8601String().split('T').first;

    // Step 2: treatment_plan
    await insertTreatmentPlan({
      'treatment_id': treatmentId,
      'patient_id': patientId,
      'prescription': formData['prescription'],
      'quantity': formData['quantity'],
      'frequency': formData['frequency'],
      'for_referral': formData['for_referral'],
      'active': formData['active'],
      'follow_up_check_up': formData['follow_up_check_up'],
      'validity_date': formData['validity_date'],
      'notes': formData['notes'],
      'date': today,
    });

    // Step 3: diagnosis
    await insertDiagnosis({
      'treatment_id': treatmentId,
      'patient_id': patientId,
      'diagnosis_inf': formData['diagnosis_inf'],
      'date': today,
    });

    // Step 4: Other tables
    await insertMedicalHistory({
      'patient_id': patientId,
      'treatment_id': treatmentId,
      'known_allergies': formData['known_allergies'],
      'past_current_med_condition': formData['past_current_med_condition'],
      'sti_history': formData['sti_history'],
      'hospitalization_history': formData['hospitalization_history'],
      'current_medication': formData['current_medication'],
      'family_med_history': formData['family_med_history'],
      'date': today,
    });

    await insertLaboratoryTest({
      'patient_id': patientId,
      'treatment_id': treatmentId,
      'blood_tests': formData['blood_tests'],
      'urinal_tests': formData['urinal_tests'],
      'swab_tests': formData['swab_tests'],
      'pap_smear': formData['pap_smear'],
      'physical_examination_findings': formData['physical_examination_findings'],
      'semenalysis': formData['semenalysis'],
      'infection_status': formData['infection_status'],
      'date': today,
    });

    await insertSexualHealth({
      'patient_id': patientId,
      'treatment_id': treatmentId,
      'number_of_sex_partner': formData['number_of_sex_partner'],
      'use_of_contraceptives': formData['use_of_contraceptives'],
      'history_of_unprotected_sex': formData['history_of_unprotected_sex'],
      'menstrual_history': formData['menstrual_history'],
      'pregnancy_history': formData['pregnancy_history'],
      'date_of_last_sexual_encounter': formData['date_of_last_sexual_encounter'],
      'date': today,
    });

    await insertSymptoms({
      'patient_id': patientId,
      'treatment_id': treatmentId,
      'pain_or_discomfort': formData['pain_or_discomfort'],
      'abnormal_discharge': formData['abnormal_discharge'],
      'urinary_problems': formData['urinary_problems'],
      'symptoms': formData['symptoms'],
      'date': today,
    });

    // ✅ Check and update appointments after record creation
    await _checkPendingAppointments(patientId: patientId);
  }

  // 🔹 Fetch main diagnosis list
  Future<List<String>> getAllDiagnoses() async {
    try {
      final rows = await supabase
          .from('diagnosis')
          .select('diagnosis_inf')
          .order('diagnosis_inf', ascending: true);

      return rows
          .map<String>((r) => r['diagnosis_inf'].toString())
          .toList();
    } catch (e) {
      print("Error fetching diagnoses: $e");
      return [];
    }
  }

  // 🔹 Insert additional diagnosis option
  Future<void> addDiagnosis(String diagnosis) async {
    if (diagnosis.trim().isEmpty) return;

    try {
      await supabase.from('diagnosis').insert({
        'diagnosis_inf': diagnosis.trim(),
      });
    } catch (e) {
      print("Error inserting diagnosis: $e");
    }
  }

  // 🔹 Insert patient
  Future<String> insertPatient(Map<String, dynamic> data) async {
    final cleanData = data.map(
      (key, value) =>
          MapEntry(key, (value == '' || value == null) ? null : value),
    );

    final response =
        await supabase.from('patient').insert(cleanData).select('patient_id');

    return response[0]['patient_id'];
  }

  // 🔹 Insert patient profile
  Future<void> insertPatientProfile(Map<String, dynamic> data) async {
    final cleanData = data.map(
      (key, value) => MapEntry(key, (value == '' || value == null) ? null : value),
    );

    await supabase.from('patient').insert(cleanData);
  }

  // 🔹 Other inserts
  Future<void> insertMedicalHistory(Map<String, dynamic> data) async {
    await supabase.from('medical_history').insert(data);
  }

  Future<void> insertLaboratoryTest(Map<String, dynamic> data) async {
    await supabase.from('laboratory_test').insert(data);
  }

  Future<void> insertSexualHealth(Map<String, dynamic> data) async {
    await supabase.from('sexual_and_reproductive_health').insert(data);
  }

  Future<void> insertSymptoms(Map<String, dynamic> data) async {
    await supabase.from('symptoms_and_current_complaint').insert(data);
  }

  Future<void> insertTreatmentPlan(Map<String, dynamic> data) async {
    await supabase.from('treatment_plan').insert(data);
  }

  Future<void> insertDiagnosis(Map<String, dynamic> data) async {
    await supabase.from('diagnosis').insert(data);
  }

  /// ========== CHECK PENDING APPOINTMENTS ==========
  Future<void> _checkPendingAppointments({
    required String patientId,
  }) async {
    final today = DateTime.now();
    final todayString = today.toIso8601String().split('T').first;
    
    // Find pending appointments for this patient today
    final appointments = await supabase
        .from('appointment')
        .select('id')
        .eq('patient_id', patientId)
        .eq('status', 'Pending')
        .gte('appointment_date', todayString)
        .lt('appointment_date', '${DateTime(today.year, today.month, today.day + 1).toIso8601String().split('T').first}');

    // Update all matching appointments to "Checked"
    for (var appointment in appointments) {
      await supabase
          .from('appointment')
          .update({'status': 'Checked'})
          .eq('id', appointment['id']);
    }
  }
}