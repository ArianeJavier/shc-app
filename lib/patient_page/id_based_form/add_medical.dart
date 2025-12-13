import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shc/service/id_based_service.dart';
import 'package:shc/patient_page/id_based_form/add_laboratory.dart';

class AddMedical extends StatefulWidget {
  final String patientId;
  final Map<String, dynamic> formData;
  final String patientGender;

  const AddMedical({
    super.key,
    required this.patientId,
    required this.formData,
    required this.patientGender,
  });

  @override
  State<AddMedical> createState() => _MedicalHistoryPageState();
}

class _MedicalHistoryPageState extends State<AddMedical> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> historyData = {};
  final service = SupabaseServices();
  bool stiYes = false;
  bool stiNo = false;

  // Track if any changes have been made
  bool _hasUnsavedChanges = false;

  // Controllers to track text changes
  final TextEditingController _knownAllergiesController = TextEditingController();
  final TextEditingController _pastMedConditionController = TextEditingController();
  final TextEditingController _hospitalizationController = TextEditingController();
  final TextEditingController _currentMedicationController = TextEditingController();
  final TextEditingController _familyMedHistoryController = TextEditingController();

  // Theme colors
  static const Color primaryColor = Color(0xFFB60825);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color cardColor = Colors.white;

  @override
  void initState() {
    super.initState();
    // Add listeners to all text controllers
    _knownAllergiesController.addListener(_markAsChanged);
    _pastMedConditionController.addListener(_markAsChanged);
    _hospitalizationController.addListener(_markAsChanged);
    _currentMedicationController.addListener(_markAsChanged);
    _familyMedHistoryController.addListener(_markAsChanged);
  }

  @override
  void dispose() {
    _knownAllergiesController.dispose();
    _pastMedConditionController.dispose();
    _hospitalizationController.dispose();
    _currentMedicationController.dispose();
    _familyMedHistoryController.dispose();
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
    bool hasContent = _knownAllergiesController.text.trim().isNotEmpty ||
        _pastMedConditionController.text.trim().isNotEmpty ||
        _hospitalizationController.text.trim().isNotEmpty ||
        _currentMedicationController.text.trim().isNotEmpty ||
        _familyMedHistoryController.text.trim().isNotEmpty ||
        stiYes || stiNo;
    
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
          'You haven\'t finished filling out the medical form. All entered data will be lost if you go back. Are you sure you want to leave?',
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

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      // Handle STI history
      historyData['sti_history'] = stiYes ? 'Yes' : (stiNo ? 'No' : '');

      // Optional: add current date if you want to track locally
      historyData['date'] = DateFormat('yyyy-MM-dd').format(DateTime.now());

      // Merge this form's data into the global formData
      widget.formData.addAll(historyData);

      // Mark as saved before navigating
      setState(() {
        _hasUnsavedChanges = false;
      });

      // Navigate to the next form and pass the data along
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LaboratoryTestPage(
            formData: widget.formData,
            patientId: widget.patientId,
            patientGender: widget.patientGender,
          ),
        ),
      );
    }
  }

  Widget _buildFormField({
    required String label,
    required Function(String?) onSaved,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool enabled = true,
    int maxLines = 1,
    String? hintText,
    TextStyle? hintStyle,
    TextEditingController? controller,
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
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: hintStyle,
            filled: true,
            fillColor: enabled ? cardColor : Colors.grey.shade100,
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

  Widget _buildSTIHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'STI History',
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
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Row(
                children: [
                  Radio<bool>(
                    value: true,
                    groupValue: stiYes ? true : (stiNo ? false : null),
                    onChanged: (value) {
                      setState(() {
                        stiYes = value!;
                        stiNo = !value;
                        _markAsChanged();
                      });
                    },
                    activeColor: primaryColor,
                  ),
                  const Text(
                    'Yes',
                    style: TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              Row(
                children: [
                  Radio<bool>(
                    value: false,
                    groupValue: stiYes ? true : (stiNo ? false : null),
                    onChanged: (value) {
                      setState(() {
                        stiNo = !value!;
                        stiYes = value;
                        _markAsChanged();
                      });
                    },
                    activeColor: primaryColor,
                  ),
                  const Text(
                    'No',
                    style: TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                ],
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
                      'Add Medical Form',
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
                        '1 of 5',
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
                                    'I. Medical History',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // First row - Known Allergies and Past Medical Conditions
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Known Allergies',
                                          hintText: 'List any known allergies',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          onSaved: (v) => historyData['known_allergies'] = v,
                                          maxLines: 3,
                                          controller: _knownAllergiesController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Past/Current Medical Condition',
                                          hintText: 'Describe medical conditions',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          onSaved: (v) => historyData['past_current_med_condition'] = v,
                                          maxLines: 3,
                                          controller: _pastMedConditionController,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Second row - STI History and Hospitalization History
                                  Row(
                                    children: [
                                      Expanded(child: _buildSTIHistorySection()),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Hospitalization History',
                                          hintText: 'Previous hospitalizations',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          onSaved: (v) => historyData['hospitalization_history'] = v,
                                          maxLines: 3,
                                          controller: _hospitalizationController,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Third row - Current Medication and Family Medical History
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Current Medication',
                                          hintText: 'Current medications',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          onSaved: (v) => historyData['current_medication'] = v,
                                          maxLines: 3,
                                          controller: _currentMedicationController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Family Medical History',
                                          hintText: 'Family medical history',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          onSaved: (v) => historyData['family_med_history'] = v,
                                          maxLines: 3,
                                          controller: _familyMedHistoryController,
                                        ),
                                      ),
                                    ],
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
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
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
                                    onPressed: _submitForm,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      elevation: 2,
                                    ),
                                    child: const Text(
                                      'Continue',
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