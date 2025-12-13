import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shc/service/id_based_service.dart';
import 'package:shc/patient_page/id_based_form/add_treatment.dart';

class SymptomsPage extends StatefulWidget {
  final String patientId;
  final Map<String, dynamic> formData;

  const SymptomsPage({
    super.key,
    required this.patientId,
    required this.formData,
  });

  @override
  State<SymptomsPage> createState() => _SymptomsPageState();
}

class _SymptomsPageState extends State<SymptomsPage> {
  final _formKey = GlobalKey<FormState>();
  final service = SupabaseServices();
  final Map<String, dynamic> symptomData = {};
  List<String> _selectedSymptoms = [];

  // Track unsaved changes
  bool _hasUnsavedChanges = false;

  // Controllers for text fields
  final TextEditingController _painController = TextEditingController();
  final TextEditingController _dischargeController = TextEditingController();
  final TextEditingController _urinaryController = TextEditingController();
  final TextEditingController _otherSymptomController = TextEditingController();

  final List<String> allSymptoms = [
    'Skin Lesions',
    'Fever',
    'Body Ache',
    'Itching',
    'Painful Intercourse',
    'Swollen Lymph Nodes',
    'Skin Rashes',
    'Fatigue',
    'Genital Sores',
    'Inflammation',
    'Abnormal Bleeding',
    'Sore Throat',
    'Change of Skin Color',
    'Swelling in Genital Area',
    'Others',
  ];

  String? _otherSymptomText;

  // Theme colors
  static const Color primaryColor = Color(0xFFB60825);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color cardColor = Colors.white;

  @override
  void initState() {
    super.initState();
    // Add listeners to controllers
    _painController.addListener(_markAsChanged);
    _dischargeController.addListener(_markAsChanged);
    _urinaryController.addListener(_markAsChanged);
    _otherSymptomController.addListener(_markAsChanged);

    // Initialize controllers with existing data if any
    _painController.text = widget.formData['pain_or_discomfort'] ?? '';
    _dischargeController.text = widget.formData['abnormal_discharge'] ?? '';
    _urinaryController.text = widget.formData['urinary_problems'] ?? '';

    // Reset the change flag after initialization
    _hasUnsavedChanges = false;
  }

  @override
  void dispose() {
    _painController.dispose();
    _dischargeController.dispose();
    _urinaryController.dispose();
    _otherSymptomController.dispose();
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
    bool hasContent = _painController.text.trim().isNotEmpty ||
        _dischargeController.text.trim().isNotEmpty ||
        _urinaryController.text.trim().isNotEmpty ||
        _otherSymptomController.text.trim().isNotEmpty ||
        _selectedSymptoms.isNotEmpty;
    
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
          'You have unsaved changes in the symptoms form. All entered data will be lost if you go back. Are you sure you want to leave?',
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

      // Combine selected symptoms, including 'Others'
      final symptomsList = List<String>.from(_selectedSymptoms);
      if (_selectedSymptoms.contains('Others') && _otherSymptomText != null && _otherSymptomText!.trim().isNotEmpty) {
        symptomsList.remove('Others');
        symptomsList.add(_otherSymptomText!.trim());
      }

      // Merge into widget.formData
      widget.formData.addAll({
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'pain_or_discomfort': widget.formData['pain_or_discomfort'] ?? '',
        'abnormal_discharge': widget.formData['abnormal_discharge'] ?? '',
        'urinary_problems': widget.formData['urinary_problems'] ?? '',
        'symptoms': symptomsList.join(', '),
      });

      // Mark as saved before navigating
      setState(() {
        _hasUnsavedChanges = false;
      });

      // Navigate to next form
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TreatmentAndDiagnosisPage(
            patientId: widget.patientId,
            formData: widget.formData,
          ),
        ),
      );
    }
  }

  Widget _buildFormField({
    required String label,
    required String fieldKey,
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
          controller: controller,
          validator: validator,
          onChanged: (val) {
            setState(() {
              widget.formData[fieldKey] = val;
            });
          },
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

  Widget _buildSymptomSection() {
    final bool isOthersSelected = _selectedSymptoms.contains('Others');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Symptoms',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),

        // Wrap only for the chips
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allSymptoms.map(
              (symptom) => FilterChip(
                label: Text(symptom),
                selected: _selectedSymptoms.contains(symptom),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedSymptoms.add(symptom);
                    } else {
                      _selectedSymptoms.remove(symptom);
                      if (symptom == 'Others') {
                        _otherSymptomText = null;
                        _otherSymptomController.clear();
                      }
                    }
                    _markAsChanged();
                  });
                },
                selectedColor: primaryColor.withOpacity(0.2),
                checkmarkColor: primaryColor,
                backgroundColor: Colors.grey.shade100,
              ),
            ).toList(),
          ),
        ),

        // Add spacing and show TextFormField below the chips
        if (isOthersSelected) ...[
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Please specify the symptoms",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),

              TextFormField(
                controller: _otherSymptomController,
                onChanged: (val) {
                  _otherSymptomText = val;
                  _markAsChanged();
                },
                maxLines: 1,
                decoration: InputDecoration(
                  hintText: "Type symptoms here...",
                  hintStyle: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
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
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: primaryColor, width: 2),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.red),
                  ),
                ),
                validator: (value) {
                  if (isOthersSelected && (value == null || value.trim().isEmpty)) {
                    return 'Please specify the other symptoms';
                  }
                  return null;
                },
              ),
            ],
          ),
        ],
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
                      'Symptoms Form',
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
                        '4 of 5',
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
                                    'IV. Symptoms and Current Complaints',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // First row - Pain or Discomfort and Abnormal Discharge
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Pain or Discomfort',
                                          hintText: 'Describe pain or discomfort',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          fieldKey: 'pain_or_discomfort',
                                          maxLines: 3,
                                          controller: _painController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Abnormal Discharge',
                                          hintText: 'Describe abnormal discharge',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          fieldKey: 'abnormal_discharge',
                                          maxLines: 3,
                                          controller: _dischargeController,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Second row - Urinary Problem
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Urinary Problem',
                                          hintText: 'Describe urinary problems',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          fieldKey: 'urinary_problems',
                                          maxLines: 3,
                                          controller: _urinaryController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      const Expanded(
                                        child: SizedBox(),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Symptoms section
                                  _buildSymptomSection(),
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