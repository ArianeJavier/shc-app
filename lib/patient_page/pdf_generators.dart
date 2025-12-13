// ========================================
// pdf_generators.dart - COMPLETE FILE (FIXED)
// ========================================
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:io' show File, Platform, Directory;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

// ========================================
// PRESCRIPTION PDF GENERATOR
// ========================================
Future<pw.Document> generatePrescriptionPdf(
  PdfPageFormat format,  // Keep parameter but it won't be used
  Map<String, dynamic> patientData,
  Map<String, dynamic>? treatment,
) async {
  final pdf = pw.Document();

  const clinicName = 'SAN PABLO SOCIAL HYGIENE CLINIC';
  const clinicAddress = 'Brgy. San Jose, San Pablo City';
  const clinicPhone = '09939348240/09953872781';

  String safe(dynamic val) {
    if (val == null) return '';
    if (val is String && val.trim().isEmpty) return '';
    return val.toString();
  }

  // PUT THE _formatDate FUNCTION HERE
  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return '';
    
    try {
      final date = DateTime.parse(dateStr);
      const months = ['January', 'February', 'March', 'April', 'May', 'June',
                      'July', 'August', 'September', 'October', 'November', 'December'];
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    } catch (e) {
      return dateStr;
    }
  }

String _formatFullName(Map<String, dynamic> data) {
  final firstName = data['first_name'];
  final middleName = data['middle_name'];
  final lastName = data['last_name'];
  final suffix = data['suffix'];

  final parts = <String>[];
  
  // Add first name
  if (firstName != null && firstName.toString().trim().isNotEmpty) {
    parts.add(firstName.toString().trim());
  }
  
  // Add middle name only if it's not null, empty, or "N/A"
  if (middleName != null) {
    final m = middleName.toString().trim();
    if (m.isNotEmpty && m.toUpperCase() != "N/A") {
      parts.add(m);
    }
  }
  
  // Add last name
  if (lastName != null && lastName.toString().trim().isNotEmpty) {
    parts.add(lastName.toString().trim());
  }
  
  // Add suffix only if it's not null, empty, or "N/A"
  if (suffix != null) {
    final s = suffix.toString().trim();
    if (s.isNotEmpty && s.toUpperCase() != "N/A") {
      parts.add(s);
    }
  }

  return parts.join(' ');
}

  String _formatAddress(Map<String, dynamic> data) {
    final parts = [
      data['barangay'],
      data['city'],
      data['province'],
      data['zip_code'],
      data['street'],
      data['house'],
    ];

    final filtered = parts.where((e) {
      if (e == null) return false;
      final s = e.toString().trim();
      return s.isNotEmpty && s != "N/A";
    }).toList();

    return filtered.join(', ');
  }

  String _formatSex(dynamic value) {
    if (value == null) return "";
    final s = value.toString().toLowerCase();
    if (s == "male") return "Male";
    if (s == "female") return "Female";
    return "";
  }

  List<String> prescriptions = [];
  List<String> quantities = [];
  List<String> frequencies = [];

  if (treatment != null) {
    prescriptions = safe(treatment['prescription'])
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    quantities = safe(treatment['quantity']).split(',').map((e) => e.trim()).toList();
    frequencies = safe(treatment['frequency']).split(',').map((e) => e.trim()).toList();

    int maxLen = [
      prescriptions.length,
      quantities.length,
      frequencies.length
    ].reduce((a, b) => a > b ? a : b);
    
    while (prescriptions.length < maxLen) prescriptions.add('');
    while (quantities.length < maxLen) quantities.add('');
    while (frequencies.length < maxLen) frequencies.add('');
  }

  pw.Widget buildPrescriptionRows() {
    if (prescriptions.isEmpty) {
      return pw.Text('No prescription data', style: pw.TextStyle(fontSize: 10));
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          children: [
            pw.Expanded(
                flex: 4,
                child: pw.Text('Prescription',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
            pw.Expanded(
                flex: 2,
                child: pw.Text('Quantity',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
            pw.Expanded(
                flex: 3,
                child: pw.Text('Frequency',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
          ],
        ),
        pw.Divider(),
        ...List.generate(prescriptions.length, (index) {
          return pw.Row(
            children: [
              pw.Expanded(
                  flex: 4,
                  child: pw.Text(prescriptions[index], style: pw.TextStyle(fontSize: 9))),
              pw.Expanded(
                  flex: 2,
                  child: pw.Text(quantities[index], style: pw.TextStyle(fontSize: 9))),
              pw.Expanded(
                  flex: 3,
                  child: pw.Text(frequencies[index], style: pw.TextStyle(fontSize: 9))),
            ],
          );
        }),
      ],
    );
  }

pw.Widget buildPrescriptionCopy({bool isPatientCopy = false}) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 1, color: PdfColors.black),
      ),
      padding: const pw.EdgeInsets.all(8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(height: 6),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
   pw.Text('Clinic Name: $clinicName',
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
    pw.Text('Clinic Address: $clinicAddress', style: pw.TextStyle(fontSize: 9)),
    pw.Text('Phone: $clinicPhone', style: pw.TextStyle(fontSize: 9)),
    pw.SizedBox(height: 6),
    pw.Text('Date: ${_formatDate(safe(treatment?['date']))}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
    pw.SizedBox(height: 10),
            ],
          ),
          pw.Divider(),
          pw.Text('Patient information:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
          pw.Text('Name: ${_formatFullName(patientData)}', style: pw.TextStyle(fontSize: 9)),
          pw.Text('Sex: ${_formatSex(patientData['sex'])}', style: pw.TextStyle(fontSize: 9)),
          pw.Text('Address: ${_formatAddress(patientData)}', style: pw.TextStyle(fontSize: 9)),
         pw.Divider(),
pw.Text('Treatment/ Prescription:',
    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
pw.SizedBox(height: 4),
buildPrescriptionRows(),
pw.SizedBox(height: 8),
// Add Doctor's Note section only if there's content
if (safe(treatment?['doctors_note']).isNotEmpty) ...[
  pw.Text('Doctor\'s Note:',
      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
  pw.SizedBox(height: 4),
  pw.Text(safe(treatment?['doctors_note']), 
      style: pw.TextStyle(fontSize: 9)),
],
pw.Divider(),
pw.Row(
  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  children: [
    pw.Container(
      width: 140,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text('Follow Up Date:', style: pw.TextStyle(fontSize: 9)),
          pw.SizedBox(height: 2),
          pw.Text('${_formatDate(safe(treatment?['follow_up_check_up']))}', 
              style: pw.TextStyle(fontSize: 9)),
          pw.SizedBox(height: 2),
          pw.Container(width: 140, height: 1, color: PdfColors.black),
        ],
      ),
    ),
    pw.Container(
      width: 140,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text('Physician Signature:', style: pw.TextStyle(fontSize: 9)),
          pw.SizedBox(height: 12),
          pw.Container(width: 140, height: 1, color: PdfColors.black),
        ],
      ),
    ),
  ],
),
         pw.Divider(),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(isPatientCopy ? '--- PATIENT COPY ---' : '--- CLINIC COPY ---',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
          ),
        ],
      ),
        ]
      )
    );
  }

 pdf.addPage(
  pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.symmetric(
      horizontal: 56.7,  // 20mm left/right
      vertical: 56.7,    // 20mm top/bottom
    ),
      build: (context) => pw.Column(
        children: [
          buildPrescriptionCopy(isPatientCopy: false),
          pw.SizedBox(height: 16),
          pw.Center(
              child: pw.Text('--- CUT HERE ---', style: pw.TextStyle(fontSize: 9))),
          pw.SizedBox(height: 16),
          buildPrescriptionCopy(isPatientCopy: true),
        ],
      ),
    ),
  );

  return pdf;
}

// ========================================
// MEDICAL RECORD PDF GENERATOR
// ========================================
Future<pw.Document> generateMedicalRecordPdf(
  PdfPageFormat format,
  Map<String, dynamic> patientData,
  Map<String, dynamic>? diagnosis,
  Map<String, dynamic>? treatment,
  Map<String, dynamic>? lab,
  Map<String, dynamic>? sexual,
  Map<String, dynamic>? symptoms,
  Map<String, dynamic>? medicalHistory,
) async {
  final pdf = pw.Document();

  const clinicName = 'SAN PABLO SOCIAL HYGIENE CLINIC';
  const clinicAddress1 = 'Brgy. San Jose, San Pablo City Laguna';
  const clinicEmail = 'spsocialhygieneclinic@gmail.com';
  const clinicSubtitle = 'City Health Office Extension';

  final redColor = PdfColor.fromInt(0xFF8B0000); // Dark red
  final greyColor = PdfColor.fromInt(0xFF808080);

  String safe(dynamic val) => val?.toString() ?? '';

  // Helper to create underlined field (label on left, underline for value)
  pw.Widget buildField(String label, String value, {double flex = 1}) {
    return pw.Expanded(
      flex: (flex * 10).round(),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 8, color: PdfColors.black),
          ),
          pw.Expanded(
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(width: 0.5, color: PdfColors.black),
                ),
              ),
              padding: pw.EdgeInsets.only(bottom: 1, left: 2),
              child: pw.Text(
                value.isEmpty ? '' : value,
                style: pw.TextStyle(fontSize: 8),
              ),
            ),
          ),
        ],
      ),
    );
  }

 pdf.addPage(
  pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.symmetric(
      horizontal: 56.7,  // 20mm left/right
      vertical: 56.7,    // 20mm top/bottom
    ),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // ========================================
          // HEADER
          // ========================================
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  clinicName,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: redColor,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  clinicAddress1,
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.black),
                ),
                pw.Text(
                  clinicEmail,
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.black),
                ),
                pw.Text(
                  clinicSubtitle,
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.black),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          // ========================================
          // MEDICAL RECORD TITLE
          // ========================================
          pw.Center(
            child: pw.Text(
              'MEDICAL RECORD',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: redColor,
              ),
            ),
          ),
          pw.SizedBox(height: 14),
          // ========================================
          // PATIENT INFORMATION
          // ========================================
          pw.Text(
            'Patient Information',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: redColor,
            ),
          ),
          pw.SizedBox(height: 5),
          // Row 1: Surname, First Name, Middle Name
          pw.Row(
            children: [
              buildField('Surname:', safe(patientData['last_name']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('First Name:', safe(patientData['first_name']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Middle Name:', safe(patientData['middle_name']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          // Row 2: Sex, Birthday, Place of Birth
          pw.Row(
            children: [
              buildField('Sex:', safe(patientData['sex']), flex: 0.8),
              pw.SizedBox(width: 8),
              buildField('Birthday:', safe(patientData['birthday']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Place of Birth:', safe(patientData['place_of_birth']), flex: 1.2),
            ],
          ),
          pw.SizedBox(height: 5),
          // Row 3: Place of Birth (duplicate in template), Contact No, Email
          pw.Row(
            children: [
              buildField('Place of Birth:', safe(patientData['place_of_birth']), flex: 1.2),
              pw.SizedBox(width: 8),
              buildField('Contact No.:', safe(patientData['contact_number']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Email:', safe(patientData['email']), flex: 1.5),
            ],
          ),
          pw.SizedBox(height: 5),
          // Row 4: Complete Address
          pw.Row(
            children: [
              buildField(
                'Complete Address:',
                '${safe(patientData['house_number'])} ${safe(patientData['street'])}, ${safe(patientData['barangay'])}, ${safe(patientData['city'])}, ${safe(patientData['province'])} ${safe(patientData['zip_code'])}'.trim(),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          // ========================================
          // MEDICAL HISTORY
          // ========================================
          pw.Text(
            'Medical History',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: redColor,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Known Allergies:', safe(medicalHistory?['known_allergies']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Family Medical History:', safe(medicalHistory?['family_med_history']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Past Medication:', safe(medicalHistory?['past_current_med_condition']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Current Medication:', safe(medicalHistory?['current_medication']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('STI/STD History:', safe(medicalHistory?['sti_history']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Hospitalization History:', safe(medicalHistory?['hospitalization_history']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 12),
          // ========================================
          // SEXUAL & REPRODUCTIVE HEALTH
          // ========================================
          pw.Text(
            'Sexual & Reproductive Health',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: redColor,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Number of Sexual Partners:', safe(sexual?['number_of_sex_partner']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Use of Contraceptives:', safe(sexual?['use_of_contraceptives']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Unprotected Sex:', safe(sexual?['history_of_unprotected_sex']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Last Sexual Encounter:', safe(sexual?['date_of_last_sexual_encounter']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Menstrual History:', safe(sexual?['menstrual_history']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Pregnancy History:', safe(sexual?['pregnancy_history']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 12),
          // ========================================
          // SYMPTOMS & COMPLAINTS
          // ========================================
          pw.Text(
            'Symptoms & Complaints',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: redColor,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Pain or Discomfort:', safe(symptoms?['pain_or_discomfort']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Abnormal Discharge:', safe(symptoms?['abnormal_discharge']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Urinary Problems:', safe(symptoms?['urinary_problems']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Other Symptoms:', safe(symptoms?['symptoms']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 12),
          // ========================================
          // LABORATORY AND DIAGNOSTIC TESTS
          // ========================================
          pw.Text(
            'Laboratory and Diagnostic Tests',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: redColor,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Blood Tests:', safe(lab?['blood_tests']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Infection Status:', safe(lab?['infection_status']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Urinary Tests:', safe(lab?['urinal_tests']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Swab Tests:', safe(lab?['swab_tests']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Physical Findings:', safe(lab?['physical_examination_findings']), flex: 1),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              buildField('Smear Test:', safe(lab?['pap_smear']), flex: 1),
              pw.SizedBox(width: 8),
              buildField('Semen Analysis:', safe(lab?['semenalysis']), flex: 1),
            ],
          ),
          pw.Spacer(),
          // ========================================
          // SIGNATURE LINE
          // ========================================
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Container(
                  width: 180,
                  height: 0.5,
                  color: PdfColors.black,
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Signature of Clinic Doctor/Staff',
                  style: pw.TextStyle(fontSize: 7, fontStyle: pw.FontStyle.italic),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          // ========================================
          // FOOTER - CONFIDENTIAL NOTICE
          // ========================================
          pw.Center(
            child: pw.Text(
              'CONFIDENTIAL MEDICAL RECORD. This data is the confidential property of San Pablo Social Hygiene Clinic generated by IntimaCare and cannot be reproduced, shared, or distributed without explicit written consent.',
              style: pw.TextStyle(fontSize: 6.5, color: greyColor),
              textAlign: pw.TextAlign.center,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Patient ID: ${safe(patientData['patient_number'])}',
                style: pw.TextStyle(fontSize: 7, color: greyColor),
              ),
              pw.Text(
                'Date of Issuance: ${DateTime.now().toString().split(' ')[0]}',
                style: pw.TextStyle(fontSize: 7, color: greyColor),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  return pdf;
}

// ========================================
// HELPER FUNCTIONS
// ========================================

/// Get the Downloads directory path
Future<String> _getDownloadsPath() async {
  if (Platform.isWindows) {
    final userProfile = Platform.environment['USERPROFILE'];
    if (userProfile != null) {
      final downloadsPath = '$userProfile\\Downloads';
      final directory = Directory(downloadsPath);
      
      // Create directory if it doesn't exist
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      
      return downloadsPath;
    }
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  } else if (Platform.isMacOS) {
    final user = Platform.environment['USER'];
    if (user != null) {
      final downloadsPath = '/Users/$user/Downloads';
      final directory = Directory(downloadsPath);
      
      // Create directory if it doesn't exist
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      
      return downloadsPath;
    }
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  } else if (Platform.isLinux) {
    final home = Platform.environment['HOME'];
    if (home != null) {
      final downloadsPath = '$home/Downloads';
      final directory = Directory(downloadsPath);
      
      // Create directory if it doesn't exist
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      
      return downloadsPath;
    }
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  } else {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }
}

// ========================================
// SAVE FUNCTIONS
// ========================================

/// Save Prescription PDF to Downloads
Future<bool> savePrescriptionPdf(
  Map<String, dynamic> patientData,
  Map<String, dynamic>? treatment,
  String filename,
) async {
  try {
    final pdf = await generatePrescriptionPdf(
      PdfPageFormat.letter,
      patientData,
      treatment,
    );

    if (kIsWeb) {
      final result = await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name: filename,
      );
      return result;
    } else {
      final downloadsPath = await _getDownloadsPath();
      final file = File('$downloadsPath${Platform.pathSeparator}$filename');
      
      // Ensure parent directory exists
      await file.parent.create(recursive: true);
      
      await file.writeAsBytes(await pdf.save());
      print('Prescription PDF Exported Successfully');
      return true;
    }
  } catch (e) {
    print('Error saving prescription PDF: $e');
    rethrow;
  }
}

/// Save Medical Record PDF to Downloads
Future<bool> saveMedicalRecordPdf(
  Map<String, dynamic> patientData,
  Map<String, dynamic>? diagnosis,
  Map<String, dynamic>? treatment,
  Map<String, dynamic>? lab,
  Map<String, dynamic>? sexual,
  Map<String, dynamic>? symptoms,
  Map<String, dynamic>? medicalHistory,
  String filename,
) async {
  try {
    final pdf = await generateMedicalRecordPdf(
      PdfPageFormat.letter,
      patientData,
      diagnosis,
      treatment,
      lab,
      sexual,
      symptoms,
      medicalHistory,
    );

    if (kIsWeb) {
      final result = await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name: filename,
      );
      return result;
    } else {
      final downloadsPath = await _getDownloadsPath();
      final file = File('$downloadsPath${Platform.pathSeparator}$filename');
      
      // Ensure parent directory exists
      await file.parent.create(recursive: true);
      
      await file.writeAsBytes(await pdf.save());
      print('Medical Record PDF Exported Successfully');
      return true;
    }
  } catch (e) {
    print('Error saving medical record PDF: $e');
    rethrow;
  }
}