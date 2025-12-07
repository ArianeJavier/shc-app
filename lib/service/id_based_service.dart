import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class SupabaseServices {
  final uuid = const Uuid();
  final supabase = Supabase.instance.client;
  SupabaseClient get client => supabase;

  /// ========== MEDICAL HISTORY ==========
  Future<void> insertMedicalHistory({
    required String patientId,
    required String treatmentId,
    required Map<String, dynamic> data,
  }) async {
    await supabase.from('medical_history').insert({
      'treatment_id': treatmentId,
      'patient_id': patientId,
      'known_allergies': data['known_allergies'],
      'past_current_med_condition': data['past_current_med_condition'],
      'sti_history': data['sti_history'],
      'hospitalization_history': data['hospitalization_history'],
      'current_medication': data['current_medication'],
      'family_med_history': data['family_med_history'],
      'date': DateTime.now().toIso8601String().split('T').first,
    });
  }

  /// ========== LABORATORY TEST ==========
  Future<void> insertLaboratoryTest({
    required String patientId,
    required String treatmentId,
    required Map<String, dynamic> data,
  }) async {
    await supabase.from('laboratory_test').insert({
      'treatment_id': treatmentId,
      'patient_id': patientId,
      'blood_tests': data['blood_tests'],
      'urinal_tests': data['urinal_tests'],
      'swab_tests': data['swab_tests'],
      'pap_smear': data['pap_smear'],
      'physical_examination_findings': data['physical_examination_findings'],
      'semenalysis': data['semenalysis'],
      'infection_status': data['infection_status'],
      'date': DateTime.now().toIso8601String().split('T').first,
    });
  }

  /// ========== SEXUAL & REPRODUCTIVE HEALTH ==========
  Future<void> insertSexualHealth({
    required String patientId,
    required String treatmentId,
    required Map<String, dynamic> data,
  }) async {
    await supabase.from('sexual_and_reproductive_health').insert({
      'treatment_id': treatmentId,
      'patient_id': patientId,
      'number_of_sex_partner': data['number_of_sex_partner'],
      'use_of_contraceptives': data['use_of_contraceptives'],
      'history_of_unprotected_sex': data['history_of_unprotected_sex'],
      'menstrual_history': data['menstrual_history'],
      'pregnancy_history': data['pregnancy_history'],
      'date_of_last_sexual_encounter': data['date_of_last_sexual_encounter'],
      'date': DateTime.now().toIso8601String().split('T').first,
    });
  }

  /// ========== SYMPTOMS ==========
  Future<void> insertSymptoms({
    required String patientId,
    required String treatmentId,
    required Map<String, dynamic> data,
  }) async {
    await supabase.from('symptoms_and_current_complaint').insert({
      'treatment_id': treatmentId,
      'patient_id': patientId,
      'pain_or_discomfort': data['pain_or_discomfort'],
      'abnormal_discharge': data['abnormal_discharge'],
      'urinary_problems': data['urinary_problems'],
      'symptoms': data['symptoms'],
      'date': DateTime.now().toIso8601String().split('T').first,
    });
  }

  /// ========== AUTO-MARK EXPIRED TREATMENTS AS CLEARED ==========
  Future<void> updateExpiredTreatments() async {
    final today = DateTime.now().toIso8601String().split('T').first;
    
    await supabase
        .from('treatment_plan')
        .update({'active': false})
        .eq('active', true)
        .lt('validity_date', today);
  }

  /// ========== TREATMENT & DIAGNOSIS COMBINED INSERT ==========
  Future<void> insertTreatmentAndDiagnosisFromMap({
    required String patientId,
    required String treatmentId,
    required Map<String, dynamic> data,
  }) async {
    final now = DateTime.now();

    final treatmentData = {
      'treatment_id': treatmentId,
      'patient_id': patientId,
      'prescription': data['prescription'],
      'quantity': data['quantity'],
      'frequency': data['frequency'],
      'for_referral': data['for_referral'],
      'active': data['active'],
      'follow_up_check_up': data['follow_up_check_up'],
      'validity_date': data['validity_date'],
      'notes': data['notes']?.trim() ?? '',
      'date': now.toIso8601String().split('T').first,
    };

    final diagnosisData = {
      'treatment_id': treatmentId,
      'patient_id': patientId,
      'diagnosis_inf': data['diagnosis_inf'],
      'date': now.toIso8601String().split('T').first,
      'time_stored': "${now.hour}:${now.minute}:${now.second}",
    };

    await supabase.from('treatment_plan').insert(treatmentData);
    await supabase.from('diagnosis').insert(diagnosisData);
  }

  /// ========== ADD NEW DIAGNOSIS OPTION ==========
  ///
  /// This should be saved in a DIAGNOSIS CATALOG table,
  /// NOT the real diagnosis table.
  ///
  Future<void> addDiagnosis(String diagnosis) async {
    await supabase.from('diagnosis_catalog').insert({
      'name': diagnosis,
    });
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

  /// ========== SUBMIT ALL PATIENT DATA ==========
  Future<void> submitAllPatientData({
  required String patientId,
  required Map<String, dynamic> formData,
}) async {
  final treatmentId = uuid.v4();

  // ✅ NEW: Check if this patient was previously cleared
  // If the new treatment is active, mark all previous cleared treatments as active
  if (formData['active'] == true) {
    await supabase
        .from('treatment_plan')
        .update({'active': true})
        .eq('patient_id', patientId)
        .eq('active', false);
  }

  if (formData.containsKey('prescription') &&
      formData.containsKey('diagnosis_inf')) {
    await insertTreatmentAndDiagnosisFromMap(
      patientId: patientId,
      treatmentId: treatmentId,
      data: formData,
    );
  }

    if (formData.containsKey('known_allergies')) {
      await insertMedicalHistory(
        patientId: patientId,
        treatmentId: treatmentId,
        data: formData,
      );
    }

    if (formData.containsKey('blood_tests')) {
      await insertLaboratoryTest(
        patientId: patientId,
        treatmentId: treatmentId,
        data: formData,
      );
    }

    if (formData.containsKey('number_of_sex_partner')) {
      await insertSexualHealth(
        patientId: patientId,
        treatmentId: treatmentId,
        data: formData,
      );
    }

    if (formData.containsKey('pain_or_discomfort')) {
      await insertSymptoms(
        patientId: patientId,
        treatmentId: treatmentId,
        data: formData,
      );
    }

    // ✅ Check and update appointments after record creation
    await _checkPendingAppointments(patientId: patientId);
  }
}