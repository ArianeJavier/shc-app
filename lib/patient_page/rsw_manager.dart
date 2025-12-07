import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:philippines_rpcmb/philippines_rpcmb.dart';

class RSWManager {
  final supabase = Supabase.instance.client;

  /// Shows dialog to edit RSW details
  Future<bool> showEditRSWDialog({
    required BuildContext context,
    required String patientId,
    required String currentWorkAddress,
    required String currentBarangay,
    required String currentCity,
    String? currentLastVisit,
  }) async {
    final TextEditingController workAddressController =
        TextEditingController(text: currentWorkAddress);
    final TextEditingController barangayController =
        TextEditingController(text: currentBarangay);
    final TextEditingController cityController =
        TextEditingController(text: 'SAN PABLO CITY');

    DateTime? selectedDate =
        currentLastVisit != null ? DateTime.tryParse(currentLastVisit) : null;

    bool? result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // ✅ Declare error variables at the top of StatefulBuilder
          String? workAddressError;
          String? barangayError;
          String? dateError;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.edit, color: Color(0xFFB60825)),
                SizedBox(width: 8),
                Text(
                  'Edit RSW Details',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB60825),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      label: 'Building No/Street/Purok',
                      controller: workAddressController,
                      hintText: 'Enter work address',
                      errorText: workAddressError,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildBarangayDropdown(
                            label: 'Barangay',
                            selectedBarangay: barangayController.text.isNotEmpty
                                ? barangayController.text
                                : null,
                            onChanged: (value) {
                              setDialogState(() {
                                barangayController.text = value ?? '';
                              });
                            },
                            errorText: barangayError,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildCityMunicipalityField(
                            label: 'City/Municipality',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildDatePicker(
                      context: context,
                      label: 'Last Visitation Date',
                      selectedDate: selectedDate,
                      onDateSelected: (date) {
                        setDialogState(() {
                          selectedDate = date;
                        });
                      },
                      errorText: dateError,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB60825),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () async {
                  // Validate fields
                  workAddressError = null;
                  barangayError = null;
                  dateError = null;

                  if (workAddressController.text.trim().isEmpty) {
                    workAddressError = 'Work address is required';
                  }
                  if (barangayController.text.trim().isEmpty) {
                    barangayError = 'Barangay is required';
                  }
                  if (selectedDate == null) {
                    dateError = 'Last visitation date is required';
                  }

                  if (workAddressError != null || barangayError != null || dateError != null) {
                    setDialogState(() {
                      // Trigger rebuild to show errors
                    });
                    return;
                  }

                  try {
                    await supabase.from('patient').update({
                      'rsw': true,
                      'work_address': workAddressController.text.toUpperCase(),
                      'barangay': barangayController.text.toUpperCase(),
                      'city': 'SAN PABLO CITY',
                      'last_rsw_visit_date':
                          selectedDate?.toIso8601String().split('T').first,
                    }).eq('patient_id', patientId);

                    if (context.mounted) {
                      Navigator.pop(context, true);
                      _showSuccessDialog(
                        context,
                        'RSW details updated successfully',
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      _showErrorDialog(context, e.toString());
                    }
                  }
                },
                child: const Text(
                  'Save Changes',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );

    return result ?? false;
  }

  /// Shows dialog to toggle RSW status
  Future<bool> showRSWToggleDialog({
    required BuildContext context,
    required String patientId,
    required bool currentRSWStatus,
    required String patientName,
  }) async {
    final TextEditingController workAddressController =
        TextEditingController();
    final TextEditingController barangayController = TextEditingController();
    final TextEditingController cityController =
        TextEditingController(text: 'SAN PABLO CITY');
    DateTime? selectedDate;

    bool? result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // ✅ Declare error variables at the top of StatefulBuilder
          String? workAddressError;
          String? barangayError;
          String? dateError;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(
                  currentRSWStatus ? Icons.remove_circle : Icons.add_circle,
                  color: const Color(0xFFB60825),
                ),
                const SizedBox(width: 8),
                Text(
                  currentRSWStatus ? 'Remove RSW Status' : 'Mark as RSW Patient',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB60825),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Patient: $patientName',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!currentRSWStatus) ...[
                      _buildTextField(
                        label: 'Building No/Street/Purok',
                        controller: workAddressController,
                        hintText: 'Enter work address',
                        errorText: workAddressError,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildBarangayDropdown(
                              label: 'Barangay',
                              selectedBarangay: null,
                              onChanged: (value) {
                                setDialogState(() {
                                  barangayController.text = value ?? '';
                                });
                              },
                              errorText: barangayError,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildCityMunicipalityField(
                              label: 'City/Municipality',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildDatePicker(
                        context: context,
                        label: 'Last Visitation Date',
                        selectedDate: selectedDate,
                        onDateSelected: (date) {
                          setDialogState(() {
                            selectedDate = date;
                          });
                        },
                        errorText: dateError,
                      ),
                    ] else ...[
                      const Text(
                        'Are you sure you want to remove RSW status from this patient?',
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB60825),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () async {
                  try {
                    if (currentRSWStatus) {
                      // Remove RSW status
                      await supabase.from('patient').update({
                        'rsw': false,
                        'work_address': null,
                        'last_rsw_visit_date': null,
                      }).eq('patient_id', patientId);
                    } else {
                      // Validate required fields
                      workAddressError = null;
                      barangayError = null;
                      dateError = null;

                      if (workAddressController.text.trim().isEmpty) {
                        workAddressError = 'Work address is required';
                      }
                      if (barangayController.text.trim().isEmpty) {
                        barangayError = 'Barangay is required';
                      }
                      if (selectedDate == null) {
                        dateError = 'Last visitation date is required';
                      }

                      if (workAddressError != null || barangayError != null || dateError != null) {
                        setDialogState(() {
                          // Trigger rebuild to show errors
                        });
                        return;
                      }

                      // Add RSW status
                      await supabase.from('patient').update({
                        'rsw': true,
                        'work_address': workAddressController.text.toUpperCase(),
                        'barangay': barangayController.text.toUpperCase(),
                        'city': cityController.text.toUpperCase(),
                        'last_rsw_visit_date':
                            selectedDate?.toIso8601String().split('T').first,
                      }).eq('patient_id', patientId);
                    }

                    if (context.mounted) {
                      Navigator.pop(context, true);
                      _showSuccessDialog(
                        context,
                        currentRSWStatus
                            ? 'RSW status removed successfully'
                            : 'Patient marked as RSW successfully',
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      _showErrorDialog(context, e.toString());
                    }
                  }
                },
                child: Text(
                  currentRSWStatus ? 'Remove RSW' : 'Mark as RSW',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );

    return result ?? false;
  }

  /// Builds RSW toggle widget for AppBar
  Widget buildRSWToggle({
    required bool isRSW,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'RSW',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
              fontFamily: 'OpenSansSB',
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 60,
            height: 32,
            decoration: BoxDecoration(
              color: isRSW ? Colors.green : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.grey.shade400,
                width: 1.5,
              ),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              alignment: isRSW ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 26,
                height: 26,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds RSW information section card
  Widget buildRSWInfoSection({
    required Map<String, dynamic> patient,
    required VoidCallback onEdit,
  }) {
    if (patient['rsw'] != true) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            spreadRadius: 0,
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Edit Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.work, color: Color(0xFFB60825), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'RSW PATIENT INFORMATION',
                    style: TextStyle(
                      fontSize: 16,
                      fontFamily: 'OpenSansEB',
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB60825),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              _buildEditButton(onEdit),
            ],
          ),
          const SizedBox(height: 16),
          _buildDivider(),
          const SizedBox(height: 20),
          // Row 1: Work Address and Last Visitation
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildInfoBox(
                  icon: Icons.work_outline,
                  label: 'Work Address',
                  value: patient['work_address']?.toString() ?? '',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInfoBox(
                  icon: Icons.calendar_today,
                  label: 'Last Visitation',
                  value: patient['last_rsw_visit_date'] != null
                      ? DateFormat('MMMM dd, yyyy')
                          .format(DateTime.parse(patient['last_rsw_visit_date']))
                      : '',
                  emptyText: 'No visits recorded',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Row 2: Barangay and City
          Row(
            children: [
              Expanded(
                child: _buildInfoBox(
                  icon: Icons.location_on_outlined,
                  label: 'Barangay',
                  value: patient['barangay']?.toString() ?? '',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInfoBox(
                  icon: Icons.location_city_outlined,
                  label: 'City/Municipality',
                  value: patient['city']?.toString() ?? '',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ========== PART 1 ENDS HERE ==========
  // Continue to Part 2 for remaining helper methods
}

// ========== PART 2: PRIVATE HELPER METHODS ==========

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    String? errorText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            hintText: hintText,
            errorText: errorText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBarangayDropdown({
    required String label,
    required String? selectedBarangay,
    required Function(String?) onChanged,
    String? errorText,
  }) {
    List<String> barangays = [];
    
    try {
      // Get barangays for San Pablo City in Laguna
      final region = philippineRegions.firstWhere(
        (region) => region.regionName == 'REGION IV-A',
        orElse: () => throw Exception('Region not found'),
      );
      
      final province = region.provinces.firstWhere(
        (province) => province.name == 'LAGUNA',
        orElse: () => throw Exception('Province not found'),
      );
      
      final municipality = province.municipalities.firstWhere(
        (municipality) => municipality.name == 'SAN PABLO CITY',
        orElse: () => throw Exception('Municipality not found'),
      );
      
      barangays = municipality.barangays
          .map((b) => b.toUpperCase())
          .toList()
        ..sort();
    } catch (e) {
      // Fallback: provide a default list in case of error
      print('Error loading barangays: $e');
      barangays = ['Error loading barangays'];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: selectedBarangay,
          hint: const Text('Select Barangay'),
          isExpanded: true,
          decoration: InputDecoration(
            errorText: errorText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
          items: barangays
              .map((brgy) => DropdownMenuItem<String>(
                    value: brgy,
                    child: Text(brgy),
                  ))
              .toList(),
          onChanged: barangays.first == 'Error loading barangays' ? null : onChanged,
        ),
      ],
    );
  }

  Widget _buildCityMunicipalityField({
    required String label,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: 'SAN PABLO CITY',
          isExpanded: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
          items: const [
            DropdownMenuItem<String>(
              value: 'SAN PABLO CITY',
              child: Text('SAN PABLO CITY'),
            ),
          ],
          onChanged: null, // Disabled dropdown since there's only one option
        ),
      ],
    );
  }

  Widget _buildDatePicker({
    required BuildContext context,
    required String label,
    required DateTime? selectedDate,
    required Function(DateTime) onDateSelected,
    String? errorText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: selectedDate ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              onDateSelected(picked);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              border: Border.all(
                color: errorText != null ? const Color(0xFFD32F2F) : Colors.grey,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  selectedDate != null
                      ? DateFormat('MMMM dd, yyyy').format(selectedDate)
                      : 'Select date',
                  style: TextStyle(
                    color: selectedDate != null ? Colors.black : Colors.grey,
                  ),
                ),
                const Icon(Icons.calendar_today, size: 20),
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 12),
            child: Text(
              errorText,
              style: const TextStyle(
                color: Color(0xFFD32F2F),
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEditButton(VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFB60825), width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit, color: Color(0xFFB60825), size: 16),
                SizedBox(width: 8),
                Text(
                  'Edit Details',
                  style: TextStyle(
                    color: Color(0xFFB60825),
                    fontFamily: 'OpenSansSB',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Colors.grey.shade300,
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBox({
    required IconData icon,
    required String label,
    required String value,
    String emptyText = 'Not specified',
  }) {
    final isEmpty = value.isEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontFamily: 'OpenSansEB',
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF666666),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isEmpty ? emptyText : value,
            style: TextStyle(
              fontSize: 14,
              fontFamily: 'OpenSansSB',
              fontWeight: FontWeight.w500,
              color: isEmpty ? Colors.grey.shade500 : const Color(0xFF2D2D2D),
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(BuildContext context, String message) {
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
          content: Text(message),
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

  void _showErrorDialog(BuildContext context, String error) {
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
          content: Text('Error: $error'),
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