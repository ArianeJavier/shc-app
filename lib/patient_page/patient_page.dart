import 'package:flutter/material.dart';
import 'package:shc/analytics/monthly_report_page.dart';
import 'package:shc/appointment_page/appointment_page.dart';
import 'package:shc/archive/archive_page.dart';
import 'package:shc/login_page/login_page.dart';
import 'package:shc/home_page/home_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shc/forms/add_patient.dart';
import 'package:intl/intl.dart';
import 'package:shc/patient_page/medical_history.dart';
import 'package:shc/login_page/admin_session.dart';
import 'package:shc/service/id_based_service.dart';

class PatientsPage extends StatefulWidget {
  final Map<String, dynamic>? searchPatient;

  const PatientsPage({super.key, this.searchPatient});

  @override
  _PatientListPageState createState() => _PatientListPageState();
}

class _PatientListPageState extends State<PatientsPage> {
  final supabase = Supabase.instance.client;
  List<dynamic> _allPatients = [];
  List<dynamic> _filteredPatients = [];
  String _searchQuery = '';

 @override
void initState() {
  super.initState();

  if (widget.searchPatient != null) {
    setState(() {
      _filteredPatients = [widget.searchPatient!];
    });
  } else {
    fetchAllPatients().then((_) {
      // Apply default sort by Patient ID ascending after data loads
      _applySortFilter('Patient ID');
    });
  }
}

  Future<void> _toggleRSWStatus(String patientId, bool currentValue) async {
    try {
      await supabase
          .from('patient')
          .update({'rsw': !currentValue})
          .eq('patient_id', patientId);

      // Refresh patient list from database
      await fetchAllPatients();

      // Sort list so RSW == true goes to top
      _sortPatients();

      setState(() {}); // Rebuild UI
    } catch (e) {
      debugPrint('Error updating RSW status: $e');
    }
  }

  Future<void> fetchAllPatients() async {
    try {
       final supabaseService = SupabaseServices();
      await supabaseService.updateExpiredTreatments();

      final response = await supabase
        .from('patient')
        .select('''
          *,
          work_address,
          medical_history(date),
          treatment_plan(active)
        ''')
        .order('patient_number', ascending: true);

      final data = response as List<dynamic>? ?? [];

      setState(() {
        _allPatients = data.map((p) {
          final histories = (p['medical_history'] as List<dynamic>? ?? []);

          // Sort histories by date (latest first), handling nulls
          histories.sort((a, b) {
            final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime(1900);
            final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime(1900);
            return dateB.compareTo(dateA);
          });

          // Pick latest visit if available
          final lastVisit = histories.isNotEmpty ? histories.first['date'] : null;

          return {
            ...p,
            'last_visit': lastVisit, // store null if no record
          };
        }).toList();

        _filteredPatients = _allPatients;
      });
    } catch (e) {
      debugPrint('Error fetching patients: $e');
      setState(() {
        _allPatients = [];
        _filteredPatients = [];
      });
    }
  }

  void _sortPatients() {
    _filteredPatients.sort((a, b) {
      final aRSW = a['rsw'] == true;
      final bRSW = b['rsw'] == true;

      if (aRSW && !bRSW) return -1;
      if (!aRSW && bRSW) return 1;

      // fall back to patient number
      final aNum = a['patient_number'] ?? '';
      final bNum = b['patient_number'] ?? '';
      return aNum.compareTo(bNum);
    });

    setState(() {}); // To refresh the UI after sorting
  }

  void _filterPatients(String query) {
    final filtered =
        _allPatients.where((patient) {
          final fullName = _formatFullName(patient).toLowerCase();
          final patientNumber = patient['patient_number']?.toLowerCase() ?? '';
          final search = query.toLowerCase();

          return fullName.contains(search) || patientNumber.contains(search);
        }).toList();

    setState(() {
      _searchQuery = query;
      _filteredPatients = filtered;
    });
  }

  String _selectedSortOption = 'All';
  String _selectedSortOrder = 'Ascending';

void _applySortFilter(String value) {
  List<dynamic> updatedList = List.from(_allPatients);

  switch (value) {
    case 'Active Only':
      updatedList = updatedList.where((p) {
        final treatmentPlans = p['treatment_plan'] as List<dynamic>? ?? [];
        return treatmentPlans.any((tp) {
          final activeRaw = tp['active'];
          if (activeRaw is String) {
            return activeRaw.toLowerCase() == 'true';
          } else if (activeRaw is bool) {
            return activeRaw == true;
          }
          return false;
        });
      }).toList();
      break;

    case 'Cleared':
      updatedList = updatedList.where((p) {
        final treatmentPlans = p['treatment_plan'] as List<dynamic>? ?? [];
        if (treatmentPlans.isEmpty) return false;

        return treatmentPlans.every((tp) {
          final active = tp['active'];
          if (active is bool) {
            return active == false;
          } else if (active is String) {
            return active.toLowerCase() == 'false';
          }
          return false;
        });
      }).toList();
      break;

    case 'No Record':
      updatedList = updatedList.where((patient) {
        final plans = patient['treatment_plan'] as List<dynamic>? ?? [];
        if (plans.isEmpty) return true;
        return plans.every((plan) {
          final active = plan['active'];
          if (active == null) return true;
          if (active is String) {
            return active.toLowerCase() != 'true' &&
                active.toLowerCase() != 'false';
          }
          if (active is bool) return false;
          return true;
        });
      }).toList();
      break;

    case 'RSW':
      updatedList = updatedList.where((p) => p['rsw'] == true).toList();
      updatedList.sort((a, b) {
        final nameA = _formatFullName(a).toLowerCase();
        final nameB = _formatFullName(b).toLowerCase();
        return _selectedSortOrder == 'Ascending'
            ? nameA.compareTo(nameB)
            : nameB.compareTo(nameA);
      });
      break;

    case 'All':
    case 'Patient ID':
      updatedList.sort((a, b) {
        final aNum = a['patient_number'] ?? '';
        final bNum = b['patient_number'] ?? '';
        return _selectedSortOrder == 'Ascending'
            ? aNum.compareTo(bNum)
            : bNum.compareTo(aNum);
      });
      break;

    case 'Name':
      updatedList.sort((a, b) {
        final nameA = _formatFullName(a).toLowerCase();
        final nameB = _formatFullName(b).toLowerCase();
        return _selectedSortOrder == 'Ascending'
            ? nameA.compareTo(nameB)
            : nameB.compareTo(nameA);
      });
      break;

    case 'Age':
      updatedList.sort((a, b) {
        final ageA = _calculateAge(a['birthday']);
        final ageB = _calculateAge(b['birthday']);
        return _selectedSortOrder == 'Ascending'
            ? ageA.compareTo(ageB)
            : ageB.compareTo(ageA);
      });
      break;
      
  }

  setState(() {
    _selectedSortOption = value;
    _filteredPatients = updatedList;
  });
}



String _formatFullName(Map patient) {
  final first = patient['first_name'] ?? '';
  final middle =
      patient['middle_name'] == 'N/A' ? '' : patient['middle_name'] ?? '';
  final last = patient['last_name'] ?? '';
  final suffix = patient['suffix'] == 'N/A' ? '' : patient['suffix'] ?? '';
  return '$first ${middle.isNotEmpty ? '$middle ' : ''}$last ${suffix.isNotEmpty ? suffix : ''}'
      .trim();
}

int _calculateAge(String? birthday) {
  if (birthday == null || birthday.isEmpty) return 0;
  try {
    final birthDate = DateTime.parse(birthday);
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  } catch (e) {
    return 0;
  }
}

String _getPatientStatus(Map patient) {
  final treatmentPlans = patient['treatment_plan'] as List<dynamic>?;
  
  // Check if there are NO treatment plans at all
  if (treatmentPlans == null || treatmentPlans.isEmpty) {
    return 'No Record';
  }

  // Check if ANY treatment plan is active
  bool hasActiveCase = false;
  
  for (var plan in treatmentPlans) {
    final activeRaw = plan['active'];
    
    if (activeRaw is bool && activeRaw == true) {
      hasActiveCase = true;
      break;
    } else if (activeRaw is String && activeRaw.toLowerCase() == 'true') {
      hasActiveCase = true;
      break;
    }
  }

  // If at least one active treatment plan exists
  if (hasActiveCase) {
    return 'Active';
  }

  // If there are treatment plans but none are active
  return 'Cleared';
}

  String _getRecentRecord(Map patient) {
    final rawDate = patient['last_visit'];

    if (rawDate == null) return 'No record';

    try {
      final date = DateTime.tryParse(rawDate);
      if (date == null) return 'No record';
      return DateFormat('MMMM dd, yyyy').format(date);
    } catch (_) {
      return 'No record';
    }
  }

Future<void> _fetchPatientsWithTreatmentPlans(List<Map<String, dynamic>> patients) async {
  final patientsWithPlans = await Future.wait(
    patients.map((patient) async {
      try {
        final treatmentPlans = await supabase
            .from('treatment_plan')
            .select('active')
            .eq('patient_id', patient['patient_id'])
            .order('date', ascending: false);
        
        final medicalHistory = await supabase
            .from('medical_history')
            .select('date')
            .eq('patient_id', patient['patient_id'])
            .order('date', ascending: false)
            .limit(1);
        
        return {
          ...patient,
          'treatment_plan': treatmentPlans,
          'last_visit': medicalHistory.isNotEmpty ? medicalHistory.first['date'] : null,
          'rsw': patient['rsw'], // ✅ Explicitly include RSW status
          'work_address': patient['work_address'], // ✅ Include work address
          'last_rsw_visit_date': patient['last_rsw_visit_date'], // ✅ Include RSW visit date
        };
      } catch (e) {
        return {
          ...patient,
          'treatment_plan': [],
          'last_visit': null,
        };
      }
    }),
  );

 if (mounted) {
  setState(() {
    _allPatients = patientsWithPlans;
    _applySortFilter(_selectedSortOption); // Always reapply current sort/filter
  });
}
}

  Widget _buildSidebarButton({
    required String title,
    required VoidCallback onPressed,
    bool isActive = false,
    IconData? icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color:
                  isActive
                      ? const Color(0xFFB60825).withOpacity(0.1)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border:
                  isActive
                      ? Border.all(
                        color: const Color(0xFFB60825).withOpacity(0.2),
                      )
                      : null,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 20,
                    color:
                        isActive ? const Color(0xFFB60825) : Colors.grey[600],
                  ),
                  const SizedBox(width: 12),
                ],
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    color:
                        isActive ? const Color(0xFFB60825) : Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

@override
Widget build(BuildContext context) {
  final screenHeight = MediaQuery.of(context).size.height;

  return Scaffold(
    body: SafeArea(
      child: StreamBuilder(
        stream: supabase
            .from('patient')
            .stream(primaryKey: ['patient_id']),
        builder: (context, AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _allPatients.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          if (snapshot.hasData && snapshot.data != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _fetchPatientsWithTreatmentPlans(snapshot.data!).then((_) {
                  if (_searchQuery.isNotEmpty) {
                    _filterPatients(_searchQuery);
                  }
                });
              }
            });
          }
              
          return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sidebar - Matching home page style
            Container(
              width: 280,
              height: screenHeight,
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 8,
                    offset: Offset(2, 0),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: const Color(0xFFB60825).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_hospital,
                            size: 40,
                            color: Color(0xFFB60825),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'San Pablo Social Hygiene Clinic',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB60825),
                          ),
                        ),
                      ],
                    ),
                  ),



                  // Navigation
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          _buildSidebarButton(
                            title: 'Dashboard',
                            icon: Icons.dashboard,
                            isActive: false,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => Dashboard(),
                                ),
                              );
                            },
                          ),
                          _buildSidebarButton(
                            title: 'Patients',
                            icon: Icons.people,
                            isActive: true,
                            onPressed: () {},
                          ),
                          _buildSidebarButton(
                            title: 'Appointments',
                            icon: Icons.calendar_today,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AppointmentPage(),
                                ),
                              );
                            },
                          ),
                          _buildSidebarButton(
                            title: 'Report',
                            icon: Icons.pie_chart,
                            isActive: false,
                            onPressed: () {
                              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => MonthlyReportPage()));
                            },
                          ),
                          _buildSidebarButton(
                            title: 'Archive',
                            icon: Icons.archive,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => ArchivePage()),
                              );
                            },
                          ),
                          const Spacer(),
                          _buildSidebarButton(
                            title: 'Log Out',
                            icon: Icons.logout,
                            onPressed: () async {
                              final shouldLogout = await showDialog<bool>(
                                context: context,
                                barrierDismissible: false,
                                builder: (BuildContext context) {
                                  return AlertDialog(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    title: const Text(
                                      'Confirm Logout',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFB60825),
                                      ),
                                    ),
                                    content: const Text(
                                      'Are you sure you want to log out?',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Color(0xFF2D3748),
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.of(context).pop(false),
                                        child: const Text(
                                          'Cancel',
                                          style: TextStyle(color: Color.fromARGB(255, 53, 53, 53)),
                                        ),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFFB60825),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                        onPressed: () => Navigator.of(context).pop(true),
                                        child: const Text(
                                          'Confirm',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: Color.fromARGB(255, 247, 247, 247),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );

                              if (shouldLogout == true) {
                                // Update Supabase is_logged_in column
                                try {
                                  await Supabase.instance.client
                                  .from('admin')
                                  .update({'is_logged_in': false})
                                  .eq('email', AdminSession.email);

                                  AdminSession.email = null; // clear session
                                } catch (e) {
                                  print('Logout failed: $e');
                                }

                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (context) => const AdminLoginPage()),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Main Content - Matching home page style
            Expanded(
              child: Container(
                color: const Color(0xFFF7FAFC),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Section - Matching home page style
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Patients',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2D3748),
                                ),
                              ),
                              Text(
                                'Manage patient records and information',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Color(0xFF718096),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 300,
                            child: TextField(
                              decoration: InputDecoration(
                                hintText: 'Search patients...',
                                prefixIcon: const Icon(
                                  Icons.search,
                                  color: Color(0xFF718096),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              onChanged: _filterPatients,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Sort / Filter Dropdown on the left
                          Row(
                            children: [
                              // Order dropdown (Ascending / Descending)
                              Container(
  padding: const EdgeInsets.symmetric(horizontal: 12),
  margin: const EdgeInsets.only(right: 12),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: Colors.grey.withOpacity(0.3),
      width: 1,
    ),
  ),
                                child: DropdownButtonHideUnderline(
  child: DropdownButton<String>(
    value: _selectedSortOrder,
    menuMaxHeight: 300,
    items: ['Ascending', 'Descending'].map((String value) {
                                      return DropdownMenuItem<String>(
                                        value: value,
                                        child: Text(value),
                                      );
                                    }).toList(),
                                    onChanged: (['Active Only', 'Cleared', 'No Record'].contains(_selectedSortOption))
                                        ? null  // Disable dropdown by setting onChanged to null
                                        : (value) {
                                            if (value != null) {
                                              setState(() {
                                                _selectedSortOrder = value;
                                                _applySortFilter(_selectedSortOption);
                                              });
                                            }
                                          },
                                    iconEnabledColor: (['Active Only', 'Cleared', 'No Record'].contains(_selectedSortOption))
                                        ? Colors.grey // visually indicate disabled
                                        : const Color(0xFF3182CE),
                                    dropdownColor: Colors.white,
                                    style: TextStyle(
                                      color: (['Active Only', 'Cleared', 'No Record'].contains(_selectedSortOption))
                                          ? Colors.grey
                                          : const Color(0xFF2D3748),
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),

                              // Sort By dropdown
                             Container(
  padding: const EdgeInsets.symmetric(horizontal: 12),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: Colors.grey.withOpacity(0.3),
      width: 1,
    ),
  ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _selectedSortOption,
                                    hint: const Text(
                                      "Sort by ...",
                                      style: TextStyle(color: Color(0xFF718096)),
                                    ),
                                    items: [
                                      'All',
                                      'Patient ID',
                                      'Name',
                                      'Age',
                                      'RSW',
                                      'Active Only',
                                      'Cleared',
                                      'No Record',
                                    ].map((String value) {
                                      return DropdownMenuItem<String>(
                                        value: value,
                                        child: Text(value),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        setState(() {
                                          _selectedSortOption = value;
                                        });
                                        _applySortFilter(value);
                                      }
                                    },
                                    iconEnabledColor: const Color(0xFF38A169),
                                    dropdownColor: Colors.white,
                                    style: const TextStyle(
                                      color: Color(0xFF2D3748),
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              // New Patient Button
                              Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFB60825), Color(0xFFD63384)],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFB60825).withOpacity(0.3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton.icon(

   onPressed: () async {
  final result = await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => PatientFormPage(
        formData: {},
        patientId: null,
      ),
    ),
  );
  
  // Refresh when returning from form
  if (result == true && mounted) {
    await fetchAllPatients();
  }
},
                                  icon: const Icon(Icons.add, color: Colors.white),
                                  label: const Text(
                                    'Add New Patient',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      // Patients Table - Updated styling
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              spreadRadius: 1,
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Table Header
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7FAFC),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                                border: Border(
                                  bottom: BorderSide(
                                    color: Colors.grey.withOpacity(0.1),
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  _buildTableHeader('Patient ID', flex: 2),
                                  Spacer(),
                                  _buildTableHeader('Name', flex: 3),
                                  Spacer(),
                                  _buildTableHeader('Age', flex: 2),
                                  _buildTableHeader('Status', flex: 3),
                                  _buildTableHeader('Action', flex: 3),
                                  _buildTableHeader('RSW', flex: 2),
                                ],
                              ),
                            ),

                            // Table Body
                            Container(
                              height: 400,
                              child: ListView.builder(
                                itemCount: _filteredPatients.length,
                                itemBuilder: (context, index) {
                                  final patient = _filteredPatients[index];
                                  return _buildPatientRow(patient, index);
                                },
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
          ],
        );
        }
      ),
    )
    );
  }

  Widget _buildTableHeader(String title, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF2D3748),
        ),
      ),
    );
  }

  Widget _buildPatientRow(Map patient, int index) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.withOpacity(0.1), width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [

        Expanded(
          flex: 1,
          child: Text(
            patient['patient_number'] ?? '',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2D3748),
            ),
          ),
        ),

        Spacer(),

          // Name
          Expanded(
            flex: 2,
            child: Text(
              _formatFullName(patient),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3748),
              ),
            ),
          ),

          Spacer(),

          // Age
          Expanded(
            flex: 1,
            child: Text(
              _calculateAge(patient['birthday']).toString(),
              style: const TextStyle(fontSize: 14, color: Color(0xFF718096)),
            ),
          ),

// Status
Expanded(
  flex: 2,
  child: Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 6),
      decoration: BoxDecoration(
        color: _getPatientStatus(patient) == 'Active'
            ? const Color(0xFF38A169).withOpacity(0.1) // 🟢 Green
            : _getPatientStatus(patient) == 'Cleared'
                ? const Color(0xFF3182CE).withOpacity(0.1) // 🔵 Blue
                : const Color(0xFF718096).withOpacity(0.1), // ⚪ Grey for No Record
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _getPatientStatus(patient) == 'Active'
              ? const Color(0xFF38A169)
              : _getPatientStatus(patient) == 'Cleared'
                  ? const Color(0xFF3182CE)
                  : const Color(0xFF718096), // ⚪ Grey border
          width: 1,
        ),
      ),
      child: Text(
        _getPatientStatus(patient),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _getPatientStatus(patient) == 'Active'
              ? const Color(0xFF38A169)
              : _getPatientStatus(patient) == 'Cleared'
                  ? const Color(0xFF3182CE)
                  : const Color(0xFF718096), // ⚪ Grey text
        ),
      ),
    ),
  ),
),

// Action
Expanded(
            flex: 2,
            child: Container(
              height: 36,
              child: ElevatedButton(
                onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => MedicalHistoryPage(
                            patientId: patient['patient_id'].toString(),
                          ),
                        ),
                      );
                      
                      // Refresh the page when returning from medical history
                      if (result == true && mounted) {
                        await fetchAllPatients();
                      }
                    },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFFB60825),
                  side: const BorderSide(color: Color(0xFFB60825)),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'View Details',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),

          Expanded(
            flex: 2,
            child: Center(
              child: Icon(
                patient['rsw'] == true ? Icons.star : Icons.star_border,
                color: patient['rsw'] == true ? Colors.amber : Colors.grey,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
