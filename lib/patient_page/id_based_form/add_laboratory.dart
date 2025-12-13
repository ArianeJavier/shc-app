import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shc/service/id_based_service.dart';
import 'package:shc/patient_page/id_based_form/add_sexual.dart';

class LaboratoryTestPage extends StatefulWidget {
  final String patientId;
  final Map<String, dynamic> formData; 
  final String patientGender;

  const LaboratoryTestPage({
    super.key,
    required this.patientId,
    required this.formData,
    required this.patientGender,
  });

  @override
  State<LaboratoryTestPage> createState() => _LaboratoryTestPageState();
}

class _LaboratoryTestPageState extends State<LaboratoryTestPage> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> labData = {};
  final service = SupabaseServices();

  static const Color primaryColor = Color(0xFFB60825);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color cardColor = Colors.white;

  // Track unsaved changes
  bool _hasUnsavedChanges = false;

  // Controllers for text fields
  final TextEditingController _bloodTestsController = TextEditingController();
  final TextEditingController _urinalTestsController = TextEditingController();
  final TextEditingController _swabTestsController = TextEditingController();
  final TextEditingController _smearTestController = TextEditingController();
  final TextEditingController _physicalExamController = TextEditingController();
  final TextEditingController _semenAnalysisController = TextEditingController();
  final TextEditingController _infectionStatusController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Set default values based on gender
    if (widget.patientGender.toLowerCase() == 'male') {
      labData['pap_smear'] = 'Not Applicable';
    } else if (widget.patientGender.toLowerCase() == 'female') {
      labData['semenalysis'] = 'Not Applicable';
    }
    
    // Add listeners to all controllers
    _bloodTestsController.addListener(_markAsChanged);
    _urinalTestsController.addListener(_markAsChanged);
    _swabTestsController.addListener(_markAsChanged);
    _smearTestController.addListener(_markAsChanged);
    _physicalExamController.addListener(_markAsChanged);
    _semenAnalysisController.addListener(_markAsChanged);
    _infectionStatusController.addListener(_markAsChanged);
  }

  @override
  void dispose() {
    _bloodTestsController.dispose();
    _urinalTestsController.dispose();
    _swabTestsController.dispose();
    _smearTestController.dispose();
    _physicalExamController.dispose();
    _semenAnalysisController.dispose();
    _infectionStatusController.dispose();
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
    bool hasContent = _bloodTestsController.text.trim().isNotEmpty ||
        _urinalTestsController.text.trim().isNotEmpty ||
        _swabTestsController.text.trim().isNotEmpty ||
        _smearTestController.text.trim().isNotEmpty ||
        _physicalExamController.text.trim().isNotEmpty ||
        _semenAnalysisController.text.trim().isNotEmpty ||
        _infectionStatusController.text.trim().isNotEmpty;
    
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
          'You have unsaved changes in the laboratory test form. All entered data will be lost if you go back. Are you sure you want to leave?',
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

      labData['date'] = DateFormat('yyyy-MM-dd').format(DateTime.now());
      widget.formData.addAll(labData);

      // Mark as saved before navigating
      setState(() {
        _hasUnsavedChanges = false;
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SexualHealthPage(
            patientId: widget.patientId,
            formData: widget.formData,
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

  @override
  Widget build(BuildContext context) {
    final isMale = widget.patientGender.toLowerCase() == 'male';
    final isFemale = widget.patientGender.toLowerCase() == 'female';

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
                      'Laboratory Test Form',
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
                        '2 of 5',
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
                                    'II. Laboratory Tests & Diagnostic',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // First row - Blood Tests and Urinal Tests
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Blood Tests',
                                          hintText: 'Blood test results and findings',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty 
                                              ? 'This field is required' 
                                              : null,
                                          maxLines: 3,
                                          onSaved: (v) => labData['blood_tests'] = v,
                                          controller: _bloodTestsController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Urinal Tests',
                                          hintText: 'Urine test results and findings',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty 
                                              ? 'This field is required' 
                                              : null,
                                          maxLines: 3,
                                          onSaved: (v) => labData['urinal_tests'] = v,
                                          controller: _urinalTestsController,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Second row - Swab Tests and Smear Test
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Swab Tests',
                                          hintText: 'Swab test results and findings',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty 
                                              ? 'This field is required' 
                                              : null,
                                          maxLines: 3,
                                          onSaved: (v) => labData['swab_tests'] = v,
                                          controller: _swabTestsController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      if (isFemale)
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Smear Test',
                                            hintText: 'Smear test results and findings',
                                            hintStyle: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                              fontStyle: FontStyle.italic,
                                            ),
                                            validator: (v) => v == null || v.trim().isEmpty 
                                                ? 'This field is required' 
                                                : null,
                                            maxLines: 3,
                                            onSaved: (v) => labData['pap_smear'] = v,
                                            controller: _smearTestController,
                                          ),
                                        )
                                      else
                                        const Expanded(child: SizedBox()),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Third row - Physical Examination and Semen Analysis
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Physical Examination Findings',
                                          hintText: 'Physical examination results',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty 
                                              ? 'This field is required' 
                                              : null,
                                          maxLines: 3,
                                          onSaved: (v) =>
                                              labData['physical_examination_findings'] = v,
                                          controller: _physicalExamController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      if (isMale)
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Semen Analysis',
                                            hintText: 'Semen analysis results',
                                            hintStyle: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                              fontStyle: FontStyle.italic,
                                            ),
                                            validator: (v) => v == null || v.trim().isEmpty 
                                                ? 'This field is required' 
                                                : null,
                                            maxLines: 3,
                                            onSaved: (v) => labData['semenalysis'] = v,
                                            controller: _semenAnalysisController,
                                          ),
                                        )
                                      else
                                        const Expanded(child: SizedBox()),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Fourth row - Infection Status
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Infection Status',
                                          hintText: 'Current infection status and findings',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty 
                                              ? 'This field is required' 
                                              : null,
                                          maxLines: 3,
                                          onSaved: (v) => labData['infection_status'] = v,
                                          controller: _infectionStatusController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      const Expanded(child: SizedBox()),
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