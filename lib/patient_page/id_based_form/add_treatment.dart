import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shc/service/id_based_service.dart';

class TreatmentAndDiagnosisPage extends StatefulWidget {
  final String patientId;
  final Map<String, dynamic> formData;
  const TreatmentAndDiagnosisPage({
    super.key,
    required this.patientId,
    required this.formData,
  });

  @override
  State<TreatmentAndDiagnosisPage> createState() =>
      _TreatmentAndDiagnosisPageState();
}

class _TreatmentAndDiagnosisPageState extends State<TreatmentAndDiagnosisPage> {
  final _formKey = GlobalKey<FormState>();
  final service = SupabaseServices();
  
  // Track unsaved changes
  bool _hasUnsavedChanges = false;

  // Controllers
  final TextEditingController prescriptionController = TextEditingController();
  final TextEditingController quantityController = TextEditingController();
  final TextEditingController frequencyController = TextEditingController();
  final TextEditingController followUpController = TextEditingController();
  final TextEditingController validityController = TextEditingController();
  final TextEditingController otherDiagnosisController = TextEditingController();
  final TextEditingController notesController = TextEditingController();

  List<Map<String, dynamic>> prescriptionEntries = [];
  Map<String, dynamic> allData = {};
  List<String> stiList = [];

  String? diagnosisText;
  DateTime? followUpDate;
  DateTime? validityDate;
  bool forReferral = false;
  bool active = true;
  bool isOtherDiagnosis = false;
  String? notes;

  bool showOtherDiagnosisField = false;

  List<String> diagnosisOptions = [
    'Gonorrhea',
    'Non-Gonococcal Infection (NGI / NGU)',
    'Bacterial Vaginitis (Bacterial Vaginosis / BV)',
    'HIV',
    'Other',
  ];
  String? selectedDiagnosis;

  // Theme colors
  static const Color primaryColor = Color(0xFFB60825);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color cardColor = Colors.white;

  @override
  void initState() {
    super.initState();
    diagnosisOptions = [
      'Gonorrhea',
      'Non-Gonococcal Infection (NGI / NGU)',
      'Bacterial Vaginitis (Bacterial Vaginosis / BV)',
      'HIV',
      'No Findings',  // ✅ Added here
      'Other',
    ];

    // Add listeners to all controllers
    prescriptionController.addListener(_markAsChanged);
    quantityController.addListener(_markAsChanged);
    frequencyController.addListener(_markAsChanged);
    followUpController.addListener(_markAsChanged);
    validityController.addListener(_markAsChanged);
    otherDiagnosisController.addListener(_markAsChanged);
    notesController.addListener(_markAsChanged);
  }

  @override
  void dispose() {
    prescriptionController.dispose();
    quantityController.dispose();
    frequencyController.dispose();
    followUpController.dispose();
    validityController.dispose();
    otherDiagnosisController.dispose();
    notesController.dispose();
    super.dispose();
  }

  void _markAsChanged() {
    if (!_hasUnsavedChanges) {
      setState(() {
        _hasUnsavedChanges = true;
      });
    }
  }

Future<bool> _onWillPop() async {
    // Check if any field actually has content
    bool hasContent = prescriptionController.text.trim().isNotEmpty ||
        quantityController.text.trim().isNotEmpty ||
        frequencyController.text.trim().isNotEmpty ||
        followUpController.text.trim().isNotEmpty ||
        validityController.text.trim().isNotEmpty ||
        otherDiagnosisController.text.trim().isNotEmpty ||
        notesController.text.trim().isNotEmpty ||
        prescriptionEntries.isNotEmpty ||
        selectedDiagnosis != null ||
        forReferral ||
        !active; // active defaults to true, so !active means it changed
    
    if (!hasContent) {
      return true; // Allow back navigation if no content
    }

    // Show confirmation dialog
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
         backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Unsaved Changes', style: TextStyle(color: Colors.red)),
          ],
        ),
        content: const Text(
          'You have unsaved changes in the treatment and diagnosis form. All entered data will be lost if you go back. Are you sure you want to leave?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  void _addPrescriptionEntry() {
    final prescription = prescriptionController.text.trim();
    final quantity = quantityController.text.trim();
    final frequency = frequencyController.text.trim();

    if (prescription.isEmpty || quantity.isEmpty || frequency.isEmpty) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 8),
                Text('Warning', style: TextStyle(color: Colors.orange)),
              ],
            ),
            content: const Text('Please fill all prescription fields'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
      return;
    }

    setState(() {
      prescriptionEntries.add({
        'prescription': prescription,
        'quantity': quantity,
        'frequency': frequency,
      });

      // Clear input fields
      prescriptionController.clear();
      quantityController.clear();
      frequencyController.clear();
      
      _markAsChanged();
    });
  }

  Future<void> _loadDiagnosisFromSupabase() async {
    setState(() {
      diagnosisOptions = [
        'Gonorrhea',
        'Non-Gonococcal Infection (NGI / NGU)',
        'Bacterial Vaginitis (Bacterial Vaginosis / BV)',
        'HIV',
        'No Findings',  // ✅ Added here
        'Other',
      ];
    });
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: primaryColor),
                SizedBox(height: 16),
                Text(
                  "Submitting...",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      // Must have at least one prescription
      if (prescriptionEntries.isEmpty) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Warning', style: TextStyle(color: Colors.orange)),
                ],
              ),
              content: const Text('Please add at least one prescription'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
        return;
      }

      // DIAGNOSIS HANDLING
      String diagnosisToStore = "";

      if (selectedDiagnosis == "Other") {
        diagnosisToStore = otherDiagnosisController.text.trim();
      } else {
        diagnosisToStore = selectedDiagnosis ?? "";
      }

      // Validate custom diagnosis
      if (diagnosisToStore.isEmpty) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Warning', style: TextStyle(color: Colors.orange)),
                ],
              ),
              content: const Text("Please enter the specific diagnosis"),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
        return;
      }

      // BUILD TREATMENT DATA
      final treatmentData = {
        'prescription':
            prescriptionEntries.map((e) => e['prescription']).join(', '),

        'quantity':
            prescriptionEntries.map((e) => e['quantity'].toString()).join(', '),

        'frequency':
            prescriptionEntries.map((e) => e['frequency']).join(', '),

        'for_referral': forReferral,
        'active': active,

        'follow_up_check_up': followUpDate != null
            ? DateFormat('yyyy-MM-dd').format(followUpDate!)
            : '',

        'validity_date': validityDate != null
            ? DateFormat('yyyy-MM-dd').format(validityDate!)
            : '',

        'diagnosis_inf': diagnosisToStore,
        'notes': notesController.text.trim(),
        'created_at': DateTime.now().toIso8601String(),
      };

      final allData = {
        ...widget.formData,
        ...treatmentData,
      };

      // SHOW LOADING OVERLAY
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) {
          return Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: primaryColor),
                  SizedBox(height: 16),
                  Text(
                    "Submitting...",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      // SEND TO SUPABASE
      try {
        await service.submitAllPatientData(
          patientId: widget.patientId,
          formData: allData,
        );

        // CLOSE LOADING DIALOG
        Navigator.of(context).pop();

        // Mark as saved before showing success
        setState(() {
          _hasUnsavedChanges = false;
        });

        // SUCCESS DIALOG
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              title: const Row(
                children: [
                  Icon(Icons.check_circle_outline, color: Colors.green),
                  SizedBox(width: 8),
                  Text('Success', style: TextStyle(color: Colors.green)),
                ],
              ),
              content: const Text("Successfully Submitted the Data"),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close dialog
                    Navigator.popUntil(context, (route) => route.isFirst); // Return to first screen
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );

        // Return to first screen AFTER snackbar appears
        Future.delayed(const Duration(milliseconds: 300), () {
          Navigator.popUntil(context, (route) => route.isFirst);
        });

      } catch (e) {
        // Close loading dialog if error occurred
        Navigator.of(context).pop();

        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              title: const Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Error', style: TextStyle(color: Colors.red)),
                ],
              ),
              content: Text('Failed to save: $e'),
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

  Future<void> _addCustomDiagnosis(String diagnosis) async {
    final trimmed = diagnosis.trim();
    if (trimmed.isEmpty) return;

    setState(() {
      selectedDiagnosis = "Other";
      isOtherDiagnosis = true;
      diagnosisText = trimmed;
    });
  }

  Future<bool> _confirmSubmit() async {
    bool isChecked = false;
    
    return await showDialog<bool>(
          context: context,
          builder: (context) => StatefulBuilder(
            builder: (context, setState) => AlertDialog(
              title: const Text(
                "Are you sure you want to submit?",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: isChecked,
                          onChanged: (value) {
                            setState(() {
                              isChecked = value ?? false;
                            });
                          },
                          activeColor: primaryColor,
                        ),
                        const Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Text(
                              "I certify that I have been authorized by the patient to create and encode their information in this system on their behalf, or they are unable to register on their own at the moment due to lack of access. This information represents factual and verified details from the patient or their legal representative.",
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Padding(
                      padding: EdgeInsets.only(left: 12),
                      child: Text(
                        "By submitting this form, you confirm that the patient has given verbal or written consent for their information to be recorded in the system. You also affirm that all data entered is accurate and will be handled in compliance with the Data Privacy Act of 2012 (RA 10173).",
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: const BorderSide(color: primaryColor, width: 2),
                  ),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: isChecked
                      ? () => Navigator.pop(context, true)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text("Submit"),
                ),
              ],
            ),
          ),
        ) ??
        false;
  }

  Future<bool> _confirmDiagnosis(String diagnosis) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("Confirm Diagnosis"),
          content: Text("Are you sure about this diagnosis?\n\nSelected: $diagnosis"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Understood"),
            ),
          ],
        );
      },
    ) ?? false;
  }

  Future<void> _pickDate(
    Function(DateTime) onSelected,
    TextEditingController controller,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        onSelected(picked);
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
        _markAsChanged();
      });
    }
  }

  Future<bool> _confirmDiagnosisSelection(String diagnosis) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Confirm Diagnosis"),
            content: Text(
              "Are you sure about selecting this diagnosis?\n\nSelected: $diagnosis",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Understood"),
              ),
            ],
          ),
        ) ??
        false;
  }

  // PART 2: WIDGET BUILDING METHODS

  Widget _buildDiagnosisDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Diagnosis Information',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),

        DropdownButtonFormField<String>(
          value: selectedDiagnosis,
          hint: const Text(
            'Select diagnosis',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
          ),
          items: diagnosisOptions.map((e) {
            return DropdownMenuItem(
              value: e,
              child: Text(e),
            );
          }).toList(),

          onChanged: (val) async {
            if (val == null) return;

            bool confirmed = await _confirmDiagnosisSelection(val);
            if (!confirmed) return;

            setState(() {
              selectedDiagnosis = val;
              isOtherDiagnosis = val == "Other";

              if (!isOtherDiagnosis) {
                otherDiagnosisController.clear();
              }
              _markAsChanged();
            });
          },

          validator: (value) {
            if (value == null || value.isEmpty) {
              return "Please select a diagnosis";
            }
            return null;
          },

          onSaved: (value) {
            if (value == "Other") {
              final customDiagnosis = otherDiagnosisController.text.trim();
              diagnosisText = customDiagnosis;
            } else if (value != null) {
              diagnosisText = value;
            }
          },

          decoration: InputDecoration(
            filled: true,
            fillColor: cardColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            hintStyle: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
            errorBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              borderSide: BorderSide(color: Colors.red),
            ),
          ),
        ),

        // Show OTHER field
        if (isOtherDiagnosis) ...[
          const SizedBox(height: 12),

          TextFormField(
            controller: otherDiagnosisController,
            validator: (value) {
              if (isOtherDiagnosis &&
                  (value == null || value.trim().isEmpty)) {
                return "Please enter the specific diagnosis";
              }
              return null;
            },
            decoration: InputDecoration(
              hintText: 'Enter specific diagnosis',
              hintStyle: const TextStyle(
                fontStyle: FontStyle.italic,
                fontSize: 12,
                color: Colors.grey,
              ),
              filled: true,
              fillColor: cardColor,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(8)),
                borderSide: BorderSide(color: primaryColor, width: 2),
              ),
              errorBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(8)),
                borderSide: BorderSide(color: Colors.red),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFormField({
    required String label,
    required Function(String?) onSaved,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool enabled = true,
    int maxLines = 1,
    String? hintText,
    TextEditingController? controller,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
    TextStyle? hintStyle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          enabled: enabled,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          onSaved: onSaved,
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: hintStyle,
            filled: true,
            fillColor: enabled ? cardColor : Colors.grey.shade100,
            suffixIcon: suffixIcon,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckboxField({
    required String label,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Checkbox(
                value: value,
                onChanged: (val) {
                  onChanged(val);
                  _markAsChanged();
                },
                activeColor: primaryColor,
              ),
              const Text(
                'Check if Yes',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Treatment and Diagnosis Form',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '5 of 5',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Form Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Card(
                    elevation: 4,
                    color: cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'V. Treatment Plan',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Prescription Entry Row
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Prescription',
                                          hintText: 'Enter Prescription Name.',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          onSaved: (v) {},
                                          controller: prescriptionController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Quantity',
                                          hintText: 'Enter Quantity and Measurement',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          onSaved: (v) {},
                                          controller: quantityController,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Frequency and Add Button Row
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Frequency',
                                          hintText: 'How many times a day/ week/ month.',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          onSaved: (v) {},
                                          controller: frequencyController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Note: Filling Fields in Prescription, Quantity, Frequency needs to list.',
                                              style: TextStyle(
                                                color: Colors.grey,
                                                fontSize: 15,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            SizedBox(
                                              width: double.infinity,
                                              height: 48,
                                              child: ElevatedButton.icon(
                                                onPressed: _addPrescriptionEntry,
                                                icon: const Icon(
                                                  Icons.add,
                                                  color: Colors.white,
                                                ),
                                                label: const Text(
                                                  'Add to List',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: primaryColor,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Prescription List
                                  if (prescriptionEntries.isNotEmpty) ...[
                                    const Text(
                                      'Added Prescriptions:',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: cardColor,
                                        border: Border.all(
                                          color: Colors.grey.shade300,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        children: prescriptionEntries.asMap().entries.map((entry) {
                                          final index = entry.key;
                                          final item = entry.value;
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 4),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '${item['prescription']} (Qty: ${item['quantity']}) - ${item['frequency']}',
                                                    style: const TextStyle(fontSize: 14),
                                                  ),
                                                ),
                                                IconButton(
                                                  onPressed: () {
                                                    setState(() {
                                                      prescriptionEntries.removeAt(index);
                                                      _markAsChanged();
                                                    });
                                                  },
                                                  icon: const Icon(
                                                    Icons.delete,
                                                    color: Colors.red,
                                                    size: 20,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                  ],

                                  // Checkbox Row
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildCheckboxField(
                                          label: 'For Referral',
                                          value: forReferral,
                                          onChanged: (v) => setState(() => forReferral = v!),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildCheckboxField(
                                          label: 'Active Cases',
                                          value: active,
                                          onChanged: (v) => setState(() => active = v!),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Date Row
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Follow-up Check up',
                                          hintText: 'Select follow-up date',
                                          hintStyle: const TextStyle(
                                            fontStyle: FontStyle.italic,
                                            color: Colors.grey,
                                            fontSize: 15,
                                          ),
                                          onSaved: (v) {},
                                          readOnly: true,
                                          controller: followUpController,
                                          onTap: () => _pickDate((d) => followUpDate = d, followUpController),
                                          suffixIcon: const Icon(Icons.calendar_today),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Validity Date',
                                          hintText: 'Select validity date',
                                          hintStyle: const TextStyle(
                                            fontStyle: FontStyle.italic,
                                            color: Colors.grey,
                                            fontSize: 15,
                                          ),
                                          onSaved: (v) {},
                                          readOnly: true,
                                          controller: validityController,
                                          onTap: () => _pickDate((d) => validityDate = d, validityController),
                                          suffixIcon: const Icon(Icons.calendar_today),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Diagnosis Information
                                  _buildDiagnosisDropdown(),
                                  const SizedBox(height: 20),

                                  // Doctor's Note
                                  _buildFormField(
                                    label: "Doctor's Note",
                                    hintText: 'Enter doctor\'s note',
                                    hintStyle: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey,
                                      fontSize: 15,
                                    ),
                                    controller: notesController,
                                    onSaved: (value) {
                                      notes = value;
                                    },
                                    maxLines: 3,
                                  ),
                                ],
                              ),
                            ),
                          ),

                         // Action Buttons
Container(
  padding: const EdgeInsets.all(24),
  decoration: BoxDecoration(
    color: Colors.grey.shade50,
    borderRadius: const BorderRadius.only(
      bottomLeft: Radius.circular(16),
      bottomRight: Radius.circular(16),
    ),
  ),
  child: Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () async {
            // ✅ Manually check for unsaved changes before popping
            bool shouldPop = await _onWillPop();
            if (shouldPop && mounted) {
              Navigator.pop(context);
            }
          },
          style: OutlinedButton.styleFrom(
                                      foregroundColor: primaryColor,
                                      side: const BorderSide(
                                        color: primaryColor,
                                        width: 2,
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Back',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      bool confirm = await _confirmSubmit();
                                      if (confirm) {
                                        _submit();
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      elevation: 2,
                                    ),
                                    child: const Text(
                                      'Submit',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}