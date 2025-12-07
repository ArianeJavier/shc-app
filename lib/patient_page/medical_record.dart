import 'package:flutter/material.dart';
import 'package:shc/patient_page/medical_history.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shc/patient_page/pdf_generators.dart';
import 'dart:io' show File, Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';

class ViewDetails extends StatefulWidget {
  final Map<String, dynamic> data;

  const ViewDetails({super.key, required this.data});

  @override
  _ViewDetailsState createState() => _ViewDetailsState();
}

class _ViewDetailsState extends State<ViewDetails> {
  final supabase = Supabase.instance.client;

  Map<String, dynamic>? _laboratoryTest;
  Map<String, dynamic>? _sexualHealthData;
  
  Map<String, dynamic>? _symptomsData;
  Map<String, dynamic>? _treatmentPlan;
  Map<String, dynamic>? _diagnosis;
  Map<String, dynamic>? _medicalHistory;
  bool _isLoading = true;

  Map<String, dynamic>? _patientData;

  @override
  void initState() {
    super.initState();
    _fetchMedicalRecords();
  }

  Future<void> _fetchMedicalRecords() async {
    setState(() => _isLoading = true);

    try {
      final incoming = widget.data;

      String? treatmentId = incoming['treatment_id']?.toString();

      print("Incoming treatment_id: $treatmentId");

      if (treatmentId == null) {
        throw Exception("No treatment_id provided.");
      }

      // FETCH PATIENT PERSONAL DETAILS
      final patient = await supabase
          .from('patient')
          .select()
          .eq('patient_id', incoming['patient_id'])
          .maybeSingle();

      print("Fetched patient: $patient");
      _patientData = patient;

      // FETCH CLEAN DATA USING maybeSingle()
      final treatmentPlan = await supabase
          .from('treatment_plan')
          .select()
          .eq('treatment_id', treatmentId)
          .maybeSingle();

      final diagnosis = await supabase
          .from('diagnosis')
          .select()
          .eq('treatment_id', treatmentId)
          .order('date', ascending: false)
          .maybeSingle();

      final medicalHistory = await supabase
          .from('medical_history')
          .select()
          .eq('treatment_id', treatmentId)
          .maybeSingle();

      final sexualHealth = await supabase
          .from('sexual_and_reproductive_health')
          .select()
          .eq('treatment_id', treatmentId)
          .maybeSingle();

      final symptoms = await supabase
          .from('symptoms_and_current_complaint')
          .select()
          .eq('treatment_id', treatmentId)
          .maybeSingle();

      final labTest = await supabase
          .from('laboratory_test')
          .select()
          .eq('treatment_id', treatmentId)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        _patientData = patient;
        _treatmentPlan = treatmentPlan;
        _diagnosis = diagnosis;
        _medicalHistory = medicalHistory;
        _sexualHealthData = sexualHealth;
        _symptomsData = symptoms;
        _laboratoryTest = labTest;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            title: const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red),
                SizedBox(width: 8),
                Text('Error', style: TextStyle(color: Colors.red)),
              ],
            ),
            content: Text('Error loading medical records: $e'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = _medicalHistory ?? {};

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        toolbarHeight: 70,
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Color(0xFFB60825)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Medical Record',
          style: TextStyle(
            fontFamily: 'OpenSansEB',
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2D2D),
          ),
        ),
        centerTitle: true,
        actions: [
          // Prescription PDF Button
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFB60825),
              borderRadius: BorderRadius.circular(8),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.medication,  // ← CHANGED TO CAPSULE ICON
                color: Colors.white,
                size: 20,
              ),
              tooltip: 'Export Prescription as PDF',
              onPressed: () => _exportPrescriptionToPDF(),
            ),
          ),
          // Medical Record PDF Button
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFB60825),
              borderRadius: BorderRadius.circular(8),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.description,
                color: Colors.white,
                size: 20,
              ),
              tooltip: 'Export Medical Record as PDF',
              onPressed: () => _exportMedicalRecordToPDF(),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFB60825)),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Medical Record Card
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          spreadRadius: 0,
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header
                          _buildHeader(history),
                          const SizedBox(height: 32),

                          // Diagnosis
                          _buildDiagnosisSection(),
                          const SizedBox(height: 24),

                          // Medical History
                          _buildMedicalHistorySection(history),
                          const SizedBox(height: 24),

                          // Sexual Health
                          _buildSexualHealthSection(),
                          const SizedBox(height: 24),

                          // Symptoms
                          _buildSymptomsSection(),
                          const SizedBox(height: 24),

                          // Laboratory Tests
                          _buildLabTestsSection(),
                          const SizedBox(height: 24),

                          // Treatment Plan
                          _buildTreatmentSection(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader(Map<String, dynamic> history) {
    return Column(
      children: [
        // Institution Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFB60825), Color(0xFFD63851)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            children: [
              Text(
                'MEDICAL RECORD',
                style: TextStyle(
                  fontSize: 22,
                  fontFamily: 'OpenSansEB',
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                'San Pablo Social Hygiene Clinic',
                style: TextStyle(
                  fontSize: 14,
                  fontFamily: 'OpenSansSB',
                  color: Colors.white70,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Record Information
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Date: ${history['date'] ?? 'N/A'}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontFamily: 'OpenSansSB',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.medical_services_outlined,
                        size: 16,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Patient ID: ${_patientData?['patient_number'] ?? 'N/A'}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontFamily: 'OpenSansSB',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFB60825).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFFB60825)),
          ),
          const SizedBox(width: 12),
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 16,
              fontFamily: 'OpenSansEB',
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFB60825).withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnosisSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Diagnosis', Icons.medical_services),
        _diagnosis == null
            ? _buildNoDataCard('No diagnosis records found.')
            : Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text(
                  '${_diagnosis!['diagnosis_inf'] ?? 'N/A'}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontFamily: 'OpenSansSB',
                    height: 1.5,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildMedicalHistorySection(Map<String, dynamic> history) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Medical History', Icons.history_edu),
        _buildInfoGrid([
          _buildInfoCard(
            'Known Allergies',
            history['known_allergies'],
            Icons.warning_rounded,
          ),
          _buildInfoCard(
            'Past/Current Conditions',
            history['past_current_med_condition'],
            Icons.local_hospital,
          ),
          _buildInfoCard(
            'STI/STD History',
            history['sti_history'],
            Icons.health_and_safety,
          ),
          _buildInfoCard(
            'Hospitalization History',
            history['hospitalization_history'],
            Icons.local_hospital,
          ),
          _buildInfoCard(
            'Current Medications',
            history['current_medication'],
            Icons.medication,
          ),
          _buildInfoCard(
            'Family Medical History',
            history['family_med_history'],
            Icons.family_restroom,
          ),
        ]),
      ],
    );
  }

  Widget _buildSexualHealthSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Sexual & Reproductive Health', Icons.favorite),
        _sexualHealthData == null
            ? _buildNoDataCard('No sexual/reproductive health records found.')
            : _buildInfoGrid([
                _buildInfoCard(
                  'Sexual Partners',
                  _sexualHealthData!['number_of_sex_partner'],
                  Icons.people,
                ),
                _buildInfoCard(
                  'Contraceptives',
                  _sexualHealthData!['use_of_contraceptives'],
                  Icons.medical_services,
                ),
                _buildInfoCard(
                  'Unprotected Sex',
                  _sexualHealthData!['history_of_unprotected_sex'],
                  Icons.warning_amber,
                ),
                _buildInfoCard(
                  'Last Sexual Encounter',
                  _sexualHealthData!['date_of_last_sexual_encounter'],
                  Icons.calendar_today,
                ),
                _buildInfoCard(
                  'Menstrual History',
                  _sexualHealthData!['menstrual_history'],
                  Icons.schedule,
                ),
                _buildInfoCard(
                  'Pregnancy History',
                  _sexualHealthData!['pregnancy_history'],
                  Icons.pregnant_woman,
                ),
              ]),
      ],
    );
  }

  Widget _buildSymptomsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Symptoms & Complaints', Icons.sick),
        _symptomsData == null
            ? _buildNoDataCard('No symptoms or complaints found.')
            : _buildInfoGrid([
                _buildInfoCard(
                  'Pain or Discomfort',
                  _symptomsData!['pain_or_discomfort'],
                  Icons.sentiment_very_dissatisfied,
                ),
                _buildInfoCard(
                  'Abnormal Discharge',
                  _symptomsData!['abnormal_discharge'],
                  Icons.report_problem,
                ),
                _buildInfoCard(
                  'Urinary Problems',
                  _symptomsData!['urinary_problems'],
                  Icons.water_drop,
                ),
                _buildInfoCard(
                  'Other Symptoms',
                  _symptomsData!['symptoms'],
                  Icons.more_horiz,
                ),
              ]),
      ],
    );
  }

  Widget _buildLabTestsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Laboratory & Diagnostic Tests', Icons.science),
        _laboratoryTest == null
            ? _buildNoDataCard('No laboratory test records found.')
            : _buildInfoGrid([
                _buildInfoCard(
                  'Blood Tests',
                  _laboratoryTest!['blood_tests'],
                  Icons.bloodtype,
                ),
                _buildInfoCard(
                  'Infection Status',
                  _laboratoryTest!['infection_status'],
                  Icons.coronavirus,
                ),
                _buildInfoCard(
                  'Urinary Tests',
                  _laboratoryTest!['urinal_tests'],
                  Icons.water_drop,
                ),
                _buildInfoCard(
                  'Swab Tests',
                  _laboratoryTest!['swab_tests'],
                  Icons.medical_services,
                ),
                _buildInfoCard(
                  'Physical Findings',
                  _laboratoryTest!['physical_examination_findings'],
                  Icons.search,
                ),
                _buildInfoCard(
                  'Semen Analysis',
                  _laboratoryTest!['semenalysis'],
                  Icons.analytics,
                ),
                _buildInfoCard(
                  'Pap Smear',
                  _laboratoryTest!['pap_smear'],
                  Icons.health_and_safety,
                ),
              ]),
      ],
    );
  }
Widget _buildTreatmentListCard(
    String? prescriptions,
    String? quantities,
    String? frequencies,
  ) {
    // Convert CSV strings to lists
    final presList = prescriptions?.split(',').map((e) => e.trim()).toList() ?? [];
    final qtyList = quantities?.split(',').map((e) => e.trim()).toList() ?? [];
    final freqList = frequencies?.split(',').map((e) => e.trim()).toList() ?? [];

    // Determine number of rows (safe)
    final itemCount = [
      presList.length,
      qtyList.length,
      freqList.length,
    ].reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            spreadRadius: 0,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // TITLE
          Row(
            children: const [
              Icon(Icons.medication, size: 18, color: Color(0xFFB60825)),
              SizedBox(width: 8),
              Text(
                "Prescriptions",
                style: TextStyle(
                  fontSize: 14,
                  fontFamily: 'OpenSansSB',
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // HEADER ROW
          Row(
            children: const [
              Expanded(
                flex: 2,
                child: Text(
                  "Prescription",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  "Qty",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  "Frequency",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // LIST OF ITEMS
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: itemCount,
            itemBuilder: (context, i) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(presList.length > i ? presList[i] : "N/A"),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(qtyList.length > i ? qtyList[i] : "N/A"),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(freqList.length > i ? freqList[i] : "N/A"),
                    ),
                  ],
                ),
              );
            },
          )
        ],
      ),
    );
  }

  Widget _buildInfoGrid(List<Widget> cards) {
    return Column(
      children: [
        for (int i = 0; i < cards.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cards[i]),
                if (i + 1 < cards.length) ...[
                  const SizedBox(width: 12),
                  Expanded(child: cards[i + 1]),
                ] else
                  const Expanded(child: SizedBox()),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTreatmentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Treatment & Follow-up Plan', Icons.healing),
        _treatmentPlan == null
            ? _buildNoDataCard('No treatment plans found.')
            : Column(
                children: [
                  _buildTreatmentListCard(
                    _treatmentPlan!['prescription'],
                    _treatmentPlan!['quantity'],
                    _treatmentPlan!['frequency'],
                  ),
                  const SizedBox(height: 16),

                  // KEEP the other cards
                  _buildInfoGrid([
                    _buildInfoCard(
                      'For Referral',
                      (_treatmentPlan!['for_referral'] as bool?) == true
                          ? 'Yes'
                          : 'No',
                      Icons.send,
                    ),
                    _buildInfoCard(
                      'Validity Date',
                      _treatmentPlan!['validity_date'],
                      Icons.event,
                    ),
                    _buildInfoCard(
                      'Follow-up Check-up',
                      _treatmentPlan!['follow_up_check_up'],
                      Icons.event_repeat,
                    ),
                  ]),
                ],
              ),
      ],
    );
  }

  Widget _buildInfoCard(String label, dynamic value, IconData icon) {
    final displayValue =
        (value == null || value.toString().isEmpty) ? 'N/A' : value.toString();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            spreadRadius: 0,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: const Color(0xFFB60825)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontFamily: 'OpenSansEB',
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF666666),
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            displayValue,
            style: TextStyle(
              fontSize: 14,
              fontFamily: 'OpenSansSB',
              fontWeight: FontWeight.w500,
              height: 1.4,
              color:
                  displayValue == 'N/A'
                      ? Colors.grey.shade500
                      : const Color(0xFF2D2D2D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(Icons.info_outline, size: 32, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              fontFamily: 'OpenSansSB',
              fontStyle: FontStyle.italic,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ========================================
  // PDF EXPORT METHODS - FIXED VERSION
  // ========================================

 void _exportPrescriptionToPDF() async {
  try {
    // Generate filename with patient number and treatment plan date
    final String patientNumber = _patientData!['patient_number']?.toString() ?? 'Unknown';
    final String treatmentDate = _treatmentPlan?['date']?.toString() ?? DateFormat('MMM-dd-yyyy').format(DateTime.now()).toUpperCase();
    final filename = 'Prescription_${patientNumber}_$treatmentDate.pdf';

      // Use the helper function from pdf_generators.dart
      final success = await savePrescriptionPdf(
        _patientData!,
        _treatmentPlan,
        filename,
      );

      if (mounted && success) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text('Success', style: TextStyle(color: Colors.green)),
                ],
              ),
              content: Text(
                kIsWeb 
                  ? 'Prescription PDF opened. You can save it from the print dialog.'
                  : 'Prescription PDF saved to Downloads folder:\n$filename'
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: const Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Error', style: TextStyle(color: Colors.red)),
                ],
              ),
              content: Text('Error exporting prescription PDF:\n$e'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      }
    }
  }

 void _exportMedicalRecordToPDF() async {
  try {
    // Generate filename with patient number and medical history date
    final String patientNumber = _patientData!['patient_number']?.toString() ?? 'Unknown';
    final String medHistoryDate = _medicalHistory?['date']?.toString() ?? DateFormat('MMM-dd-yyyy').format(DateTime.now()).toUpperCase();
    final filename = 'Medical_Record_${patientNumber}_$medHistoryDate.pdf';
      
      // Use the helper function from pdf_generators.dart
      final success = await saveMedicalRecordPdf(
        _patientData!,
        _diagnosis,
        _treatmentPlan,
        _laboratoryTest,
        _sexualHealthData,
        _symptomsData,
        _medicalHistory,
        filename,
      );

      if (mounted && success) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text('Success', style: TextStyle(color: Colors.green)),
                ],
              ),
              content: Text(
                kIsWeb 
                  ? 'Medical Record PDF opened. You can save it from the print dialog.'
                  : 'Medical Record PDF saved to Downloads folder:\n$filename'
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: const Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Error', style: TextStyle(color: Colors.red)),
                ],
              ),
              content: Text('Error exporting medical record PDF:\n$e'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      }
    }
  }
} // ← END OF _ViewDetailsState CLASS