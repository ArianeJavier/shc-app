import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shc/service/id_based_service.dart';
import 'package:shc/patient_page/id_based_form/add_symptoms.dart';

class SexualHealthPage extends StatefulWidget {
  final String patientId;
  final Map<String, dynamic> formData; // shared data
  final String patientGender;

  const SexualHealthPage({
    super.key,
    required this.patientId,
    required this.formData,
    required this.patientGender, // NEW
  });

  @override
  State<SexualHealthPage> createState() => _SexualHealthPageState();
}


class _SexualHealthPageState extends State<SexualHealthPage> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> data = {};
  final service = SupabaseServices();
  bool get isMale => widget.patientGender.toLowerCase() == 'male';

  TextEditingController dateController = TextEditingController();
  List<TextEditingController> contraceptiveControllers = [];

  // Theme colors
  static const Color primaryColor = Color(0xFFB60825);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color cardColor = Colors.white;

  @override
  void dispose() {
    dateController.dispose();
    for (var controller in contraceptiveControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addContraceptiveField() {
    setState(() {
      contraceptiveControllers.add(TextEditingController());
    });
  }

  void _removeContraceptiveField(int index) {
    setState(() {
      contraceptiveControllers[index].dispose();
      contraceptiveControllers.removeAt(index);
    });
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      // Collect contraceptives
      List<String> contraceptives = contraceptiveControllers
          .map((controller) => controller.text.trim())
          .where((text) => text.isNotEmpty)
          .toList();

      // If no contraceptives added, set default value
      final contraceptivesValue =
          contraceptives.isNotEmpty ? contraceptives.join(', ') : 'No Contraceptives';

      // Gender check - use the class-level isMale getter
      if (isMale) {
      data['menstrual_history'] = 'Not Applicable';
      data['pregnancy_history'] = 'Not Applicable';
      }


      // Build map for DB insert
      final sexualData = {
        ...data, // includes all form fields
        'use_of_contraceptives': contraceptivesValue,
        'patient_id': widget.patientId,
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'date_of_last_sexual_encounter': dateController.text,
      };

      // Merge into formData for continuity
      widget.formData.addAll(sexualData);

      // Navigate forward
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SymptomsPage(
            patientId: widget.patientId,
            formData: widget.formData,
          ),
        ),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      dateController.text = DateFormat('yyyy-MM-dd').format(picked);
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
          controller: controller,
          enabled: enabled,
          readOnly: readOnly,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          onSaved: onSaved,
          onTap: onTap,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: hintStyle,
            suffixIcon: suffixIcon,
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

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Date of Last Sexual Encounter',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: dateController,
          readOnly: true,
          onTap: _pickDate,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select a date';
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: 'Select date',
            suffixIcon: const Icon(Icons.calendar_today, color: primaryColor),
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
        ),
      ],
    );
  }

  Widget _buildContraceptiveSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Use of Contraceptives',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Note: Skipping this part will automatically No Contraceptives.',
          style: const TextStyle(
            fontSize: 15,
            color: Colors.grey,
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 12),

        // Dynamically added TextFormFields
        ...contraceptiveControllers.asMap().entries.map((entry) {
          int index = entry.key;
          TextEditingController controller = entry.value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: 'Contraceptive ${index + 1}',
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
                  ),
                ),
                const SizedBox(width: 8),
                if (contraceptiveControllers.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        contraceptiveControllers[index].dispose();
                        contraceptiveControllers.removeAt(index);
                      });
                    },
                  ),
              ],
            ),
          );
        }).toList(),

        // Add button
        ElevatedButton.icon(
          onPressed: () {
            setState(() {
              contraceptiveControllers.add(TextEditingController());
            });
          },
          icon: const Icon(Icons.add),
          label: const Text('Add'),
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Determine gender from formData

    return Scaffold(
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
                    'Sexual and Reproductive Form',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '3 of 5',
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
                                    'III. Sexual and Reproductive Health',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // First row - Number of Partners and Unprotected Sex History
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Number of Sexual Partners',
                                          maxLines: 3,
                                          hintText: 'Enter number',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          keyboardType: TextInputType.number,
                                          onSaved: (v) => data['number_of_sex_partner'] =
                                              int.tryParse(v ?? '0') ?? 0,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'History of Unprotected Sex',
                                          hintText: 'Describe history',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                          maxLines: 3,
                                          onSaved: (v) =>
                                              data['history_of_unprotected_sex'] = v,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Second row - Date of Last Sexual Encounter
                                  _buildDateField(),
                                  const SizedBox(height: 20),

                                  // Third row - Menstrual History (only for females)
                                  if (!isMale) ...[
                                    _buildFormField(
                                      label: 'Menstrual History',
                                      hintText: 'Menstrual cycle details',
                                      hintStyle: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                        fontStyle: FontStyle.italic,
                                      ),
                                      validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                      maxLines: 3,
                                      onSaved: (v) => data['menstrual_history'] = v,
                                    ),
                                    const SizedBox(height: 20),
                                  ],

                                  // Fourth row - Pregnancy History (only for females)
                                  if (!isMale) ...[
                                    _buildFormField(
                                      label: 'Pregnancy History',
                                      hintText: 'Previous pregnancies',
                                      hintStyle: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                        fontStyle: FontStyle.italic,
                                      ),
                                      validator: (v) => v == null || v.trim().isEmpty ? 'This field is required' : null,
                                      maxLines: 3,
                                      onSaved: (v) => data['pregnancy_history'] = v,
                                    ),
                                    const SizedBox(height: 24),
                                  ],

                                  // Contraceptives Section
                                  _buildContraceptiveSection(),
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
                                  onPressed: () => Navigator.pop(context),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: primaryColor,
                                    side: const BorderSide(
                                      color: primaryColor,
                                      width: 2,
                                    ),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 16),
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
                                  onPressed: () {
                                    // If male, auto-set hidden fields
                                    if (isMale) {
                                      data['menstrual_history'] = 'Not Applicable';
                                      data['pregnancy_history'] = 'Not Applicable';
                                    }
                                    _submitForm();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 16),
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
    );
  }
}
