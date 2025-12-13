import 'package:flutter/material.dart';
import 'package:shc/patient_page/medical_history.dart';
import 'package:uuid/uuid.dart';
import 'package:shc/service/supabase_service.dart';

import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'dart:convert';

class PatientFormPage extends StatefulWidget {
  final Map<String, dynamic> formData; // shared data
  final String? patientId; // nullable for new patient

  const PatientFormPage({
    super.key,
    required this.formData,
    this.patientId,
  });

  @override
  State<PatientFormPage> createState() => _PatientFormPageState();
}

class _PatientFormPageState extends State<PatientFormPage> {
  final _formKey = GlobalKey<FormState>();
  final service = SupabaseService();
  final uuid = Uuid();
  String? selectedBirthday;
  final TextEditingController middleNameController = TextEditingController();
  final TextEditingController suffixController = TextEditingController();
  final TextEditingController provinceController = TextEditingController();

  // Track unsaved changes
  bool _hasUnsavedChanges = false;

  @override
  void dispose() {
    middleNameController.dispose();
    suffixController.dispose();
    provinceController.dispose();
    barangayController.dispose();
    zipCodeController.dispose();
    otherMunicipalityController.dispose();
    otherProvinceController.dispose();
    otherZipController.dispose();
    otherBarangayController.dispose();
    super.dispose();
  }

  final Map<String, dynamic> patientData = {};
  bool noMiddle = false;
  bool noSuffix = false;

  List<String> civilStatuses = [
    'Single',
    'Married',
    'Annulled',
    'Widowed',
    'Divorced',
    'Others',
  ];
  List<String> sexes = ['Male', 'Female'];

  List<String> municipalities = [];
  String? selectedMunicipality;
  String? selectedBarangay;
  List<String> barangayOptions = [];
  List<Map<String, dynamic>> barangayList = [];

  bool isOtherMunicipality = false;
  bool isOtherBarangay = false;

  TextEditingController otherMunicipalityController = TextEditingController();
  TextEditingController otherProvinceController = TextEditingController();
  TextEditingController otherZipController = TextEditingController();
  TextEditingController otherBarangayController = TextEditingController();

  void updateBarangayOptions(String? municipality) {
    if (municipality == null) return;

    if (municipality == 'Others') {
      setState(() {
        isOtherMunicipality = true;
        barangayOptions = [];
        selectedBarangay = null;
        provinceController.clear();
        zipCodeController.clear();
      });
    } else {
      setState(() {
        isOtherMunicipality = false;
        final selectedMunicipalityData = locationData['municipalities']
            .firstWhere((m) => m['name'] == municipality);
        barangayOptions = List<String>.from(selectedMunicipalityData['barangays']);
        selectedBarangay = null;
        provinceController.text = selectedMunicipalityData['province'];
        zipCodeController.text = selectedMunicipalityData['zip'];
      });
    }
  }

  Map<String, dynamic> locationData = {};

  final TextEditingController barangayController = TextEditingController();
  final TextEditingController zipCodeController = TextEditingController();

  // Theme colors
  static const Color primaryColor = Color(0xFFB60825);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color cardColor = Colors.white;

  @override
  void initState() {
    super.initState();
    loadLocationData();
    _setupChangeListeners();
  }

  // Setup listeners for text controllers
  void _setupChangeListeners() {
    middleNameController.addListener(() => _markAsChanged());
    suffixController.addListener(() => _markAsChanged());
    provinceController.addListener(() => _markAsChanged());
    barangayController.addListener(() => _markAsChanged());
    zipCodeController.addListener(() => _markAsChanged());
    otherMunicipalityController.addListener(() => _markAsChanged());
    otherProvinceController.addListener(() => _markAsChanged());
    otherZipController.addListener(() => _markAsChanged());
    otherBarangayController.addListener(() => _markAsChanged());
  }

  void _markAsChanged() {
    if (!_hasUnsavedChanges) {
      setState(() => _hasUnsavedChanges = true);
    }
  }
  
  Future<void> loadLocationData() async {
    final jsonString = await rootBundle.loadString(
      'assets/data/locations.json',
    );
    final data = jsonDecode(jsonString);

    setState(() {
      locationData = data;
      municipalities = List<String>.from(
        data['municipalities'].map((m) => m['name']),
      );
    });
  }

  Widget _buildFormField({
    required String label,
    required Function(String?) onSaved,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool enabled = true,
    String? hintText,
    TextStyle? hintStyle,
    Function(String)? onChanged, // ADDED
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            )),
        const SizedBox(height: 8),
        TextFormField(
          enabled: enabled,
          keyboardType: keyboardType,
          validator: validator ??
              (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'This field is required';
                }
                return null;
              },
          onSaved: onSaved,
          onChanged: (value) { // ADDED
            _markAsChanged();
            if (onChanged != null) onChanged(value);
          },
          decoration: InputDecoration(
            filled: true,
            fillColor: enabled ? cardColor : Colors.grey.shade100,
            hintText: hintText,
            hintStyle: hintStyle ??
                const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required List<String> items,
    required String hintText,
    String? value,
    required Function(String?) onChanged,
    String? Function(String?)? validator,
    Function(String?)? onSaved,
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
        DropdownButtonFormField<String>(
          value: value,
          items: items
              .map((item) => DropdownMenuItem<String>(
                    value: item,
                    child: Text(item),
                  ))
              .toList(),
          onChanged: (v) { // MODIFIED
            _markAsChanged();
            onChanged(v);
          },
          validator: validator ??
            (v) {
              if (v == null || v.isEmpty) return 'This field is required';
              return null;
            },
          onSaved: onSaved,
          hint: Text(
            hintText,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: cardColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey).copyWith(width: 0.8),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: primaryColor, width: 2),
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
          'Birthday',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            final pickedDate = await showDatePicker(
              context: context,
              initialDate: DateTime(2000),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
            );
            if (pickedDate != null) {
              setState(() {
                selectedBirthday = DateFormat('yyyy-MM-dd').format(pickedDate);
                _markAsChanged(); // ADDED
              });
            }
          },
          child: AbsorbPointer(
            child: TextFormField(
              controller: TextEditingController(text: selectedBirthday ?? ''),
              validator:
                  (value) =>
                      (selectedBirthday == null)
                          ? 'Please select birthday'
                          : null,
              onSaved: (_) => patientData['birthday'] = selectedBirthday,
              decoration: InputDecoration(
                filled: true,
                fillColor: cardColor,
                suffixIcon: const Icon(
                  Icons.calendar_today,
                  color: primaryColor,
                ),
                hintText: 'Select birthday',
                hintStyle: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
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
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckboxField({
    required String label,
    required bool value,
    required Function(bool?) onChanged,
    required TextEditingController controller,
    required String dataKey,
    String? hintText,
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
          readOnly: value,
          onSaved: (v) => patientData[dataKey] = v,
          decoration: InputDecoration(
            hintText: value ? (hintText ?? 'N/A') : hintText,
            hintStyle: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
            filled: true,
            fillColor: value ? Colors.grey.shade100 : cardColor,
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
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Checkbox(
              value: value,
              onChanged: (v) { // MODIFIED
                _markAsChanged();
                onChanged(v);
              },
              activeColor: primaryColor,
            ),
            const Expanded(
              child: Text(
                'Toggle if not applicable',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (municipalities.isEmpty) {
      return const Scaffold(
        backgroundColor: backgroundColor,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        if (!_hasUnsavedChanges) return true;
        
        return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Unsaved Changes'),
            content: const Text('You have unsaved changes. Are you sure you want to leave?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Leave'),
              ),
            ],
          ),
        ) ?? false;
      },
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
                child: const Center(
                  child: Text(
                    'Add Patient Form',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                      color: Colors.white,
                    ),
                  ),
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
                                    'I. Profile',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Name Section
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Last Name',
                                          hintText: 'Enter Last Name',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          onSaved: (v) => patientData['last_name'] = v,
                                          validator: (v) => v?.isEmpty == true ? 'Required' : null,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'First Name',
                                          hintText: 'Enter First Name',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          onSaved: (v) => patientData['first_name'] = v,
                                          validator: (v) => v?.isEmpty == true ? 'Required' : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildCheckboxField(
                                          label: 'Middle Name',
                                          dataKey: 'middle_name',
                                          value: noMiddle,
                                          hintText: 'Enter Middle Name',
                                          onChanged: (v) {
                                            _markAsChanged(); // ADDED
                                            setState(() => noMiddle = v!);
                                          },
                                          controller: middleNameController,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildCheckboxField(
                                          label: 'Suffix',
                                          dataKey: 'suffix',
                                          value: noSuffix,
                                          hintText: 'Enter Suffix',
                                          onChanged: (v) {
                                            _markAsChanged(); // ADDED
                                            setState(() => noSuffix = v!);
                                          },
                                          controller: suffixController,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Birthday and Place of Birth
                                  Row(
                                    children: [
                                      Expanded(child: _buildDateField()),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Place of Birth',
                                          hintText: 'Enter Place of Birth',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          onSaved: (v) => patientData['place_of_birth'] = v,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Address Section
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'House No.',
                                          hintText: 'Enter House Number',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          onSaved: (v) => patientData['house_number'] = v,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Street',
                                          hintText: 'Enter Street you Live',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          onSaved: (v) => patientData['street'] = v,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  Row(
                                    children: [
                                      // MUNICIPALITY / CITY
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Municipality / City',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 8),

                                            DropdownButtonFormField<String>(
                                              value: selectedMunicipality,
                                              hint: const Text(
                                                'Enter Municipality',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                              ),
                                              decoration: InputDecoration(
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
                                                errorBorder: const OutlineInputBorder(
                                                  borderRadius: BorderRadius.all(Radius.circular(8)),
                                                  borderSide: BorderSide(color: Colors.red),
                                                ),
                                              ),
                                              items: [
                                                ...List<Map<String, dynamic>>.from(locationData['municipalities'] ?? [])
                                                    .map<DropdownMenuItem<String>>(
                                                      (m) => DropdownMenuItem<String>(
                                                        value: m['name']?.toString().toUpperCase() ?? '',
                                                        child: Text(m['name']?.toString().toUpperCase() ?? ''),
                                                      ),
                                                    )
                                                    .toList(),
                                                const DropdownMenuItem<String>(
                                                  value: 'Others',
                                                  child: Text('Others'),
                                                ),
                                              ],
                                              onChanged: (value) {
                                                _markAsChanged(); // ADDED
                                                setState(() {
                                                  selectedMunicipality = value;
                                                  isOtherMunicipality = value == 'Others';

                                                  if (isOtherMunicipality) {
                                                    barangayList = [];
                                                    selectedBarangay = 'Others';
                                                    isOtherBarangay = true;
                                                    provinceController.clear();
                                                    zipCodeController.clear();
                                                  } else {
                                                    final muniList = List<Map<String, dynamic>>.from(locationData['municipalities'] ?? []);
                                                    final selectedMuni = muniList.firstWhere(
                                                      (m) => m['name'] == value,
                                                      orElse: () => {},
                                                    );

                                                    if (selectedMuni.isNotEmpty && selectedMuni['barangays'] is List) {
                                                      barangayList = (selectedMuni['barangays'] as List)
                                                          .map((b) => {'name': b.toString().toUpperCase()})
                                                          .toList();
                                                    } else {
                                                      barangayList = [];
                                                    }

                                                    selectedBarangay = null;
                                                    isOtherBarangay = false;
                                                    provinceController.text = selectedMuni['province'] ?? ''.toUpperCase();
                                                    zipCodeController.text = selectedMuni['zip'] ?? '';
                                                  }
                                                });
                                              },
                                              validator: (v) => v == null || v.isEmpty ? 'Please specify municipality' : null,
                                              onSaved: (v) {
                                                patientData['city'] = isOtherMunicipality ? otherMunicipalityController.text : v;
                                              },
                                            ),

                                            if (isOtherMunicipality) ...[
                                              const SizedBox(height: 12),
                                              TextFormField(
                                                controller: otherMunicipalityController,
                                                decoration: InputDecoration(
                                                  filled: true,
                                                  fillColor: cardColor,
                                                  hintText: 'Specify Municipality',
                                                  hintStyle: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey,
                                                    fontStyle: FontStyle.italic,
                                                  ),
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
                                                validator: (v) => isOtherMunicipality && (v == null || v.isEmpty)
                                                    ? 'Please enter municipality'
                                                    : null,
                                                onSaved: (v) => patientData['city'] = v,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),

                                      const SizedBox(width: 16),

                                      // BARANGAY
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Barangay',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 8),

                                            DropdownButtonFormField<String>(
                                              value: (barangayList.any((b) => b['name'] == selectedBarangay) || selectedBarangay == 'Others')
                                                  ? selectedBarangay
                                                  : null,
                                              hint: const Text(
                                                'Enter Barangay',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                              ),
                                              decoration: InputDecoration(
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
                                              items: [
                                                ...List<Map<String, dynamic>>.from(barangayList ?? [])
                                                    .map<DropdownMenuItem<String>>(
                                                      (b) => DropdownMenuItem<String>(
                                                        value: b['name']?.toString().toUpperCase() ?? '',
                                                        child: Text(b['name']?.toString().toUpperCase() ?? ''),
                                                      ),
                                                    )
                                                    .toList(),
                                                const DropdownMenuItem<String>(
                                                  value: 'Others',
                                                  child: Text('Others'),
                                                ),
                                              ],
                                              onChanged: isOtherMunicipality
                                                  ? null
                                                  : (value) {
                                                      _markAsChanged(); // ADDED
                                                      setState(() {
                                                        selectedBarangay = value;
                                                        isOtherBarangay = value == 'Others';
                                                      });
                                                    },
                                              validator: (v) => v == null || v.isEmpty ? 'Please select barangay' : null,
                                              onSaved: (v) {
                                                patientData['barangay'] = isOtherBarangay ? otherBarangayController.text : v;
                                              },
                                            ),

                                            if (isOtherBarangay) ...[
                                              const SizedBox(height: 12),
                                              TextFormField(
                                                controller: otherBarangayController,
                                                decoration: InputDecoration(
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
                                                validator: (v) => isOtherBarangay && (v == null || v.isEmpty)
                                                    ? 'Please enter barangay'
                                                    : null,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                                onSaved: (v) => patientData['barangay'] = v,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 20),

                                  // Province + ZIP Code
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Province',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            TextFormField(
                                              controller: isOtherMunicipality
                                                  ? otherProvinceController
                                                  : provinceController,
                                              readOnly: !isOtherMunicipality,
                                              onSaved: (v) => patientData['province'] = v?.trim() ?? '',
                                              validator: (v) => v == null || v.isEmpty ? 'Please enter province' : null,
                                              decoration: InputDecoration(
                                                filled: true,
                                                fillColor: cardColor,
                                                hintText: 'Enter Province (Auto-filled depends on Municipality)',
                                                hintStyle: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  fontStyle: FontStyle.italic,
                                                ),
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
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'ZIP Code',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            TextFormField(
                                              controller: isOtherMunicipality ? otherZipController : zipCodeController,
                                              readOnly: !isOtherMunicipality,
                                              keyboardType: TextInputType.number,
                                              onSaved: (v) => patientData['zip_code'] = v?.trim() ?? '',
                                              validator: (v) => v == null || v.isEmpty ? 'Please enter ZIP code' : null,
                                              decoration: InputDecoration(
                                                filled: true,
                                                fillColor: cardColor,
                                                hintText: 'Enter Zip-Code (Auto-filled depends on Municipality)',
                                                hintStyle: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  fontStyle: FontStyle.italic,
                                                ),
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
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 20),

                                  // Contact Information
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Email',
                                          hintText: 'Enter Email',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          keyboardType: TextInputType.emailAddress,
                                          onSaved: (v) => patientData['email'] = v,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildFormField(
                                          label: 'Contact No.',
                                          hintText: 'Enter Contact Number',
                                          hintStyle: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                          keyboardType: TextInputType.phone,
                                          onSaved: (v) => patientData['contact_number'] = v,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Personal Information
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildDropdownField(
                                          label: 'Civil Status',
                                          hintText: 'Select Status',
                                          items: civilStatuses,
                                          value: null,
                                          onChanged: (v) => patientData['civil_status'] = v,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildDropdownField(
                                          label: 'Sex',
                                          hintText: 'Select Sex/Gender',
                                          items: sexes,
                                          value: null,
                                          onChanged: (v) => patientData['sex'] = v,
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
                                      if (!_hasUnsavedChanges) {
                                        Navigator.pop(context);
                                        return;
                                      }

                                      final shouldLeave = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Unsaved Changes'),
                                          content: const Text('You have unsaved changes. Are you sure you want to leave?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.of(context).pop(false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () => Navigator.of(context).pop(true),
                                              style: TextButton.styleFrom(foregroundColor: Colors.red),
                                              child: const Text('Leave'),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (shouldLeave == true && mounted) {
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
                                    onPressed: () async {
                                      if (_formKey.currentState!.validate()) {
                                        _formKey.currentState!.save();

                                        // Show confirmation dialog
                                        bool? confirmed = await showDialog<bool>(
                                          context: context,
                                          barrierDismissible: false,
                                          builder: (BuildContext context) {
                                            bool isChecked = false;
                                            return StatefulBuilder(
                                              builder: (context, setState) {
                                                return Dialog(
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(16),
                                                  ),
                                                  backgroundColor: Colors.white,
                                                  child: Container(
                                                    width: MediaQuery.of(context).size.width * 0.5,
                                                    constraints: const BoxConstraints(maxWidth: 600),
                                                    padding: const EdgeInsets.all(24),
                                                    child: Column(
                                                      mainAxisSize: MainAxisSize.min,
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        const Text(
                                                          'Confirm Submission',
                                                          style: TextStyle(
                                                            fontSize: 20,
                                                            fontWeight: FontWeight.bold,
                                                            color: Colors.black,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 20),
                                                        const Text(
                                                          'Are you sure you want to submit?',
                                                          style: TextStyle(
                                                            fontSize: 16,
                                                            fontWeight: FontWeight.w500,
                                                            color: Colors.black87,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 20),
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
                                                        Expanded(
                                                          child: Padding(
                                                            padding: const EdgeInsets.only(top: 12),
                                                            child: RichText(
                                                              text: const TextSpan(
                                                                style: TextStyle(
                                                                  fontSize: 15,
                                                                  height: 1.4,
                                                                  color: Colors.black,
                                                                ),
                                                                children: [
                                                                  TextSpan(
                                                                    text: 'I certify that I have been authorized by the patient to create and encode their information in this system on their behalf, as they are unable to register on their own. I confirm that the information provided is based on factual and verified details from the patient or their legal representative.\n\n',
                                                                  ),
                                                                  TextSpan(
                                                                    text: 'By submitting this form, you confirm that the patient has given verbal or written consent for their information to be recorded in the system. You also affirm that all data entered is accurate and will be handled in compliance with the Data Privacy Act of 2012 (RA 10173).',
                                                                    style: TextStyle(
                                                                      fontStyle: FontStyle.italic,
                                                                      color: Colors.grey,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 24),
                                                    Row(
                                                      mainAxisAlignment: MainAxisAlignment.end,
                                                      children: [
                                                        TextButton(
                                                          onPressed: () => Navigator.of(context).pop(false),
                                                          style: TextButton.styleFrom(
                                                            padding: const EdgeInsets.symmetric(
                                                              horizontal: 24,
                                                              vertical: 12,
                                                            ),
                                                          ),
                                                          child: const Text(
                                                            'Cancel',
                                                            style: TextStyle(
                                                              color: Colors.grey,
                                                              fontSize: 16,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(width: 12),
                                                        ElevatedButton(
                                                          onPressed: isChecked ? () => Navigator.of(context).pop(true) : null,
                                                          style: ElevatedButton.styleFrom(
                                                            backgroundColor: primaryColor,
                                                            disabledBackgroundColor: const Color.fromARGB(255, 224, 224, 224),
                                                            padding: const EdgeInsets.symmetric(
                                                              horizontal: 24,
                                                              vertical: 12,
                                                            ),
                                                            shape: RoundedRectangleBorder(
                                                              borderRadius: BorderRadius.circular(8),
                                                            ),
                                                          ),
                                                          child: const Text(
                                                            'Confirm',
                                                            style: TextStyle(color: Colors.white, fontSize: 16),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    );

                                    // If user confirmed, proceed with submission
                                    if (confirmed == true) {
                                      // Generate patientId if not already set
                                      if (!patientData.containsKey('patient_id')) {
                                        patientData['patient_id'] = const Uuid().v4();
                                      }

                                      // Auto-generate patient number
                                      if (!patientData.containsKey('patient_number')) {
                                        patientData['patient_number'] = await service.generatePatientNumber();
                                      }

                                      try {
                                        await service.insertPatientProfile(patientData);

                                        if (mounted) {
                                          _hasUnsavedChanges = false; // ADDED

                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text("Patient profile created successfully!"),
                                              backgroundColor: Colors.green,
                                            ),
                                          );

                                          // Pop and return true to signal refresh
                                          Navigator.pop(context, true);
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Failed to save: $e'),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      }
                                    }
                                  }
                                },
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

                                                              