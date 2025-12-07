import 'package:flutter/material.dart';
import 'package:shc/analytics/monthly_report_page.dart';
import 'package:shc/archive/archive_page.dart';

import 'package:shc/login_page/login_page.dart';
import 'package:shc/patient_page/medical_history.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shc/patient_page/patient_page.dart';
import 'package:shc/appointment_page/appointment_page.dart';
import 'package:shc/heat_map/heat_map.dart';
import 'package:shc/login_page/admin_session.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  _DashboardPageState createState() => _DashboardPageState();
}

class _DashboardPageState extends State<Dashboard> {
  String _searchQuery = '';
  List<Map<String, dynamic>> _searchResults = [];

  final supabase = Supabase.instance.client;
  int maleCount = 0;
  int femaleCount = 0;
  int childrenCount = 0;
  int youthCount = 0;
  int adultCount = 0;
  int seniorCount = 0;
  
  int _activeCount = 0;
  bool isLoading = true;
  String? errorMessage;

  List<Map<String, dynamic>> _diagnosisCounts = [];

  // Civil status counts - MOVED HERE (this was your issue!)
  int singleCount = 0;
  int marriedCount = 0;
  int annulledCount = 0;
  int widowedCount = 0;
  int liveInCount = 0;
  int separatedCount = 0;
  int otherCount = 0;

  @override
  void initState() {
    super.initState();
    fetchSexDistribution();
    fetchCivilStatusCounts();
    fetchAndCategorizePatients();
    fetchActiveCount();
    _fetchAllData();
  }

  Future<void> _searchPatients(String query) async {
    setState(() {
      _searchQuery = query;
      _searchResults = [];
    });

    if (query.isEmpty) return;

    final response = await supabase
        .from('patient')
        .select('*')
        .or('patient_number.ilike.%$query%,first_name.ilike.%$query%,last_name.ilike.%$query%');

    setState(() {
      _searchResults = List<Map<String, dynamic>>.from(response);
    });
  }

  Future<void> _fetchAllData() async {
    setState(() {
      isLoading = true;
    });

    try {
      await _fetchDiagnosisData();
    } catch (error) {
      print('Error fetching dashboard data: $error');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

Future<void> _fetchDiagnosisData() async {
  try {
    final response = await supabase
        .from('diagnosis')
        .select('''
          diagnosis_inf,
          treatment_id,
          patient_id,
          date,
          time_stored,
          treatment_plan!inner(active)
        ''')
        .eq('treatment_plan.active', true)
        .order('date', ascending: false)
        .order('time_stored', ascending: false);

    final clinicDiagnoses = [
      'Gonorrhea',
      'Non-Gonococcal Infection (NGI / NGU)',
      'Bacterial Vaginitis (Bacterial Vaginosis / BV)',
      'HIV'
    ];
    
    Map<String, Set<String>> patientsByDiagnosis = {
      'Gonorrhea': {},
      'Non-Gonococcal Infection (NGI / NGU)': {},
      'Bacterial Vaginitis (Bacterial Vaginosis / BV)': {},
      'HIV': {},
      'Others': {},
    };

    // ✅ Track which patients we've already processed (to get only latest)
    Set<String> processedPatients = {};

    for (var record in response) {
      final diagnosis = record['diagnosis_inf']?.toString() ?? '';
      final patientId = record['patient_id']?.toString() ?? '';
      
      if (patientId.isEmpty) continue;
      
      // ✅ Skip if we already have this patient's latest diagnosis
      if (processedPatients.contains(patientId)) continue;
      processedPatients.add(patientId);
      
      if (clinicDiagnoses.contains(diagnosis)) {
        patientsByDiagnosis[diagnosis]!.add(patientId);
      } else if (diagnosis.isNotEmpty) {
        patientsByDiagnosis['Others']!.add(patientId);
      }
    }
Map<String, int> counts = {};
patientsByDiagnosis.forEach((key, value) {
  if (value.isNotEmpty) {  // ✅ Only add if has patients
    counts[key] = value.length;
  }
});

final diagnosisList = counts.entries
    .map((e) => {'diagnosis_inf': e.key, 'patient_count': e.value})
    .toList()
    ..sort((a, b) => (b['patient_count'] as int).compareTo(a['patient_count'] as int));

setState(() {
  _diagnosisCounts = diagnosisList;
});
    } catch (e) {
      print('Error fetching diagnosis counts: $e');
    }
  }

  Color _getCaseColor(int count) {
    if (count > 20) {
      return const Color(0xFFF04143);
    } else if (count >= 15) {
      return const Color(0xFFFF8C00);
    } else if (count >= 10) {
      return const Color(0xFFFFD700);
    } else if (count >= 5) {
      return const Color(0xFF7CFC00);
    } else {
      return const Color(0xFF5ECC62);
    }
  }

  Future<void> fetchCivilStatusCounts() async {
    try {
      final response = await supabase
          .from('patient')
          .select('civil_status');

      // Reset counts
      int tempSingle = 0;
      int tempMarried = 0;
      int tempAnnulled = 0;
      int tempWidowed = 0;
      int tempLiveIn = 0;
      int tempSeparated = 0;
      int tempOther = 0;

      for (var record in response) {
        final status = (record['civil_status'] ?? '').toString().toLowerCase();

        switch (status) {
          case 'single':
            tempSingle++;
            break;
          case 'married':
            tempMarried++;
            break;
          case 'annulled':
            tempAnnulled++;
            break;
          case 'widowed':
            tempWidowed++;
            break;
          case 'live-in':
            tempLiveIn++;
            break;
          case 'separated':
            tempSeparated++;
            break;
          default:
            tempOther++;
            break;
        }
      }

      setState(() {
        singleCount = tempSingle;
        marriedCount = tempMarried;
        annulledCount = tempAnnulled;
        widowedCount = tempWidowed;
        liveInCount = tempLiveIn;
        separatedCount = tempSeparated;
        otherCount = tempOther;
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching civil status: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> fetchAndCategorizePatients() async {
    final supabase = Supabase.instance.client;

    try {
      final response = await supabase.from('patient').select('birthday');

      int children = 0;
      int youth = 0;
      int adult = 0;
      int senior = 0;

      final today = DateTime.now();

      for (final item in response) {
        if (item['birthday'] == null) continue;
        final birthday = DateTime.parse(item['birthday']);
        final age = today.year - birthday.year - ((today.month < birthday.month || (today.month == birthday.month && today.day < birthday.day)) ? 1 : 0);

        if (age <= 12) {
          children++;
        } else if (age <= 17) {
          youth++;
        } else if (age <= 59) {
          adult++;
        } else {
          senior++;
        }
      }

      setState(() {
        childrenCount = children;
        youthCount = youth;
        adultCount = adult;
        seniorCount = senior;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching patient data: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> fetchSexDistribution() async {
    final data = await supabase
        .from('patient')
        .select('sex');

    setState(() {
      maleCount = data.where((item) => item['sex'] == 'Male').length;
      femaleCount = data.where((item) => item['sex'] == 'Female').length;
      isLoading = false;
    });
  }

  Future<void> fetchActiveCount() async {
  try {
    final response = await supabase
        .from('treatment_plan')
        .select('patient_id')
        .eq('active', true);

    // Count unique patients with active treatment plans
    final uniquePatients = <String>{};
    for (var row in response) {
      final patientId = row['patient_id']?.toString();
      if (patientId != null) {
        uniquePatients.add(patientId);
      }
    }

    setState(() {
      _activeCount = uniquePatients.length;
    });

  } catch (e) {
    debugPrint('Error fetching active count: $e');
  }
}

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    Color? backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D3748),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedCard({
    required String title,
    required List<MapEntry<String, dynamic>> data,
    required IconData icon,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFB60825).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: const Color(0xFFB60825), size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3748),
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...data.map((entry) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  entry.key,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB60825).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    entry.value.toString(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB60825),
                    ),
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ),
    );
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
              color: isActive ? const Color(0xFFB60825).withOpacity(0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isActive ? Border.all(color: const Color(0xFFB60825).withOpacity(0.2)) : null,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 20,
                    color: isActive ? const Color(0xFFB60825) : Colors.grey[600],
                  ),
                  const SizedBox(width: 12),
                ],
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    color: isActive ? const Color(0xFFB60825) : Colors.grey[700],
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
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            // Sidebar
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
                            isActive: true,
                            onPressed: () {},
                          ),
                          _buildSidebarButton(
                            title: 'Patients',
                            icon: Icons.people,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => PatientsPage()),
                              );
                            },
                          ),
                          _buildSidebarButton(
                            title: 'Appointments',
                            icon: Icons.calendar_today,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => AppointmentPage()),
                              );
                            },
                          ),
                          _buildSidebarButton(
                            title: 'Report',
                            icon: Icons.pie_chart,
                            isActive: false,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => MonthlyReportPage()),
                              );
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
                                try {
                                  await Supabase.instance.client
                                  .from('admin')
                                  .update({'is_logged_in': false})
                                  .eq('email', AdminSession.email);

                                  AdminSession.email = null;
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
            
            // Main Content
            Expanded(
              child: Container(
                color: const Color(0xFFF7FAFC),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dashboard',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2D3748),
                                ),
                              ),
                              Text(
                                'Overview of your clinic statistics',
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
                              onChanged: (value) {
                                _searchPatients(value.trim());
                              },
                              decoration: InputDecoration(
                                hintText: 'Search...',
                                prefixIcon: const Icon(Icons.search, color: Color(0xFF718096)),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_searchResults.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 16, bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: _searchResults.length,
                            separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey[300]),
                            itemBuilder: (context, index) {
  final patient = _searchResults[index];
  final middleName = patient['middle_name'];
  final hasMiddleName = middleName != null && 
                        middleName.toString().trim().isNotEmpty && 
                        middleName.toString().toUpperCase() != 'N/A';
  
  final name = hasMiddleName
      ? '${patient['last_name']}, ${patient['first_name']} ${middleName}'.trim()
      : '${patient['last_name']}, ${patient['first_name']}'.trim();

  return ListTile(
    title: Text(name),
    subtitle: Text('Patient #: ${patient['patient_number']}'),
    onTap: () {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => MedicalHistoryPage(
        patientId: patient['patient_id'].toString(),
      ),
    ),
  );
},
                              );
                            },
                          ),
                        ),

                      
                      const SizedBox(height: 32),
                      
                      if (isLoading)
                        const Center(child: CircularProgressIndicator())
                      else ...[
                        // Top Stats Row
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                title: 'Active STD Cases',
                                value: '$_activeCount',
                                icon: Icons.warning,
                                color: const Color(0xFFE53E3E),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _buildStatCard(
                                title: 'Total Patients',
                                value: '${maleCount + femaleCount}',
                                icon: Icons.people,
                                color: const Color(0xFF3182CE),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _buildStatCard(
                                title: 'Male Patients',
                                value: '$maleCount',
                                icon: Icons.person,
                                color: const Color(0xFF38A169),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _buildStatCard(
                                title: 'Female Patients',
                                value: '$femaleCount',
                                icon: Icons.person,
                                color: const Color(0xFFD69E2E),
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 24),
                        
                        // Main Content Row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left Column
                            Expanded(
                              flex: 2,
                              child: Column(
                                children: [
                                  _buildDetailedCard(
                                    title: 'Age Distribution',
                                    icon: Icons.groups,
                                    subtitle: 'Patient demographics by age group',
                                    data: [
                                      MapEntry('Children (0-12)', childrenCount),
                                      MapEntry('Youth (13-17)', youthCount),
                                      MapEntry('Adults (18-59)', adultCount),
                                      MapEntry('Senior Citizens (60+)', seniorCount),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  _buildDetailedCard(
                                    title: 'Civil Status',
                                    icon: Icons.favorite,
                                    subtitle: 'Patient distribution by civil status',
                                    data: [
                                      MapEntry('Single', singleCount),
                                      MapEntry('Married', marriedCount),
                                      MapEntry('Widowed', widowedCount),
                                      MapEntry('Separated', separatedCount),
                                      MapEntry('Annulled', annulledCount),
                                      MapEntry('Live-In', liveInCount),
                                      MapEntry('Others', otherCount),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            
                            const SizedBox(width: 20),
                            
                            // Right Column
                            Expanded(
                              flex: 1,
                              child: Column(
                                children: [
                                  // Heat Map Preview
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(builder: (context) => HeatMap()),
                                      );
                                    },
                                    child: Container(
                                      height: 300,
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
                                          Padding(
                                            padding: const EdgeInsets.all(20),
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFB60825).withOpacity(0.1),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: const Icon(
                                                    Icons.map,
                                                    color: Color(0xFFB60825),
                                                    size: 20,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                const Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Geographic Analysis',
                                                      style: TextStyle(
                                                        fontSize: 16,
                                                        fontWeight: FontWeight.bold,
                                                        color: Color(0xFF2D3748),
                                                      ),
                                                    ),
                                                    Text(
                                                      'Click to view pin map',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: Color(0xFF718096),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              margin: const EdgeInsets.all(20),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF7FAFC),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: Colors.grey.withOpacity(0.2),
                                                ),
                                              ),
                                              child: const Center(
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      Icons.map_outlined,
                                                      size: 48,
                                                      color: Color(0xFF718096),
                                                    ),
                                                    SizedBox(height: 8),
                                                    Text(
                                                      'Pin Map Preview',
                                                      style: TextStyle(
                                                        color: Color(0xFF718096),
                                                        fontWeight: FontWeight.w500,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  
                                  const SizedBox(height: 20),
                                  
                                  // Cases Classification
                                  Container(
                                    padding: const EdgeInsets.all(24),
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
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFB60825).withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: const Icon(
                                                Icons.category,
                                                color: Color(0xFFB60825),
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            const Text(
                                              'Cases Classification',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF2D3748),
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 24),

                                        SizedBox(
                                          height: 320,
                                          child: _diagnosisCounts.isEmpty
                                              ? const Center(
                                                  child: Text(
                                                    "No diagnosis data available",
                                                    style: TextStyle(color: Colors.grey),
                                                  ),
                                                )
                                              : Scrollbar(
                                                  child: ListView.builder(
                                                    itemCount: _diagnosisCounts.length,
                                                    itemBuilder: (context, index) {
                                                      final diagnosis = _diagnosisCounts[index];

                                                      return _buildCaseItem(
                                                        diagnosis['diagnosis_inf'],
                                                        diagnosis['patient_count'],
                                                        _getCaseColor(diagnosis['patient_count']),
                                                      );
                                                    },
                                                  ),
                                                ),
                                        ),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaseItem(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3748),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              count.toString(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}