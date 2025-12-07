import 'package:flutter/material.dart';
import 'package:shc/analytics/monthly_report_page.dart';
import 'package:shc/appointment_page/appointment_page.dart';
import 'package:shc/home_page/home_page.dart';
import 'package:shc/login_page/login_page.dart';
import 'package:shc/patient_page/patient_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:shc/archive/csv_exporter.dart';
import 'package:shc/login_page/admin_session.dart';

class ArchivePage extends StatefulWidget {
  const ArchivePage({super.key});

  @override
  _ArchivePageState createState() => _ArchivePageState();
}

class _ArchivePageState extends State<ArchivePage> {
  final supabase = Supabase.instance.client;
  bool isLoading = true;
  List<Map<String, dynamic>> archivedYears = [];

  @override
  void initState() {
    super.initState();
    _loadArchivedYears();
  }

  Future<void> _loadArchivedYears() async {
    setState(() => isLoading = true);

    try {
      // Fetch all unique years from medical_history table
      final medicalHistory = await supabase
          .from('medical_history')
          .select('date')
          .order('date', ascending: false);

      // Extract unique years
      final Set<int> uniqueYears = {};
      for (var record in medicalHistory) {
        if (record['date'] != null) {
          final date = DateTime.parse(record['date']);
          uniqueYears.add(date.year);
        }
      }

      // Build archive data for each year
      List<Map<String, dynamic>> archiveList = [];
      
      for (var year in uniqueYears) {
        // Fetch data for this specific year
        final startDate = DateTime(year, 1, 1);
        final endDate = DateTime(year, 12, 31);

        // Get all patient IDs for this year
        final medicalHistoryYear = await supabase
            .from('medical_history')
            .select('patient_id')
            .gte('date', startDate.toIso8601String().split('T')[0])
            .lte('date', endDate.toIso8601String().split('T')[0]);

        final patientIds = medicalHistoryYear
            .map((m) => m['patient_id'])
            .toSet()
            .toList();

        if (patientIds.isEmpty) continue;

        // Fetch patient details in chunks to avoid query limits
        const int chunkSize = 500;
        List<Map<String, dynamic>> allPatients = [];

        for (int i = 0; i < patientIds.length; i += chunkSize) {
          final chunk = patientIds.sublist(
              i, (i + chunkSize > patientIds.length) ? patientIds.length : i + chunkSize);

          final patients = await supabase
              .from('patient')
              .select('patient_id, sex')
              .in_('patient_id', chunk);

          allPatients.addAll(List<Map<String, dynamic>>.from(patients));
        }

        // Calculate statistics
        int maleCount = allPatients.where((p) => p['sex'] == 'Male').length;
        int femaleCount = allPatients.where((p) => p['sex'] == 'Female').length;

        // Fetch appointments for this year
        final appointments = await supabase
            .from('appointment')
            .select('id')
            .gte('appointment_date', startDate.toIso8601String())
            .lte('appointment_date', endDate.toIso8601String());

        // Fetch diagnoses for this year
        final diagnoses = await supabase
            .from('diagnosis')
            .select('diagnosis_id')
            .gte('date', startDate.toIso8601String().split('T')[0])
            .lte('date', endDate.toIso8601String().split('T')[0]);

        // Calculate age and expiration status
        final currentYear = DateTime.now().year;
        final yearAge = currentYear - year;
        final isExpiring = yearAge >= 3;
        
        // Calculate days remaining (if expiring)
        int? daysRemaining;
        DateTime? deletionDate;
        if (isExpiring) {
          final expirationStartDate = DateTime(year + 3, 12, 31);
          deletionDate = expirationStartDate.add(const Duration(days: 60));
          final difference = deletionDate.difference(DateTime.now());
          daysRemaining = difference.inDays > 0 ? difference.inDays : 0;
        }

        archiveList.add({
          'year': year,
          'totalPatients': allPatients.length,
          'maleCount': maleCount,
          'femaleCount': femaleCount,
          'totalAppointments': appointments.length,
          'totalDiagnoses': diagnoses.length,
          'isDownloaded': false,
          'isExpiring': isExpiring,
          'daysRemaining': daysRemaining,
          'deletionDate': deletionDate,
        });
      }

      // Sort by year (most recent first)
     // Sort by year (most recent first)
      archiveList.sort((a, b) => (b['year'] as int).compareTo(a['year'] as int));

      // Remove years that have passed the 60-day deletion period
      archiveList.removeWhere((archive) {
        if (archive['daysRemaining'] != null && archive['daysRemaining'] == 0) {
          _deleteYearData(archive['year']);
          return true; // Remove from list
        }
        return false;
      });

      setState(() {
        archivedYears = archiveList;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading archived years: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _exportToCSV(int year, int index) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final result = await CSVExporter.exportYearData(year);
      
      Navigator.pop(context);

      if (result) {
        setState(() {
          archivedYears[index]['isDownloaded'] = true;
        });
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Success'),
              ],
            ),
            content: Text('Archive data for $year has been exported successfully!'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Error'),
            ],
          ),
          content: Text('Failed to export data: ${e.toString()}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

    Future<void> _deleteYearData(int year) async {
    try {
      print('Auto-deleting data for year $year...');
      final startDate = DateTime(year, 1, 1);
      final endDate = DateTime(year, 12, 31);

      // Delete from all tables
      await supabase.from('symptoms_and_current_complaint')
          .delete()
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      await supabase.from('sexual_and_reproductive_health')
          .delete()
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      await supabase.from('laboratory_test')
          .delete()
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      await supabase.from('medical_history')
          .delete()
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      await supabase.from('diagnosis')
          .delete()
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      await supabase.from('treatment_plan')
          .delete()
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      await supabase.from('appointment')
          .delete()
          .gte('appointment_date', startDate.toIso8601String())
          .lte('appointment_date', endDate.toIso8601String());

      await supabase.from('day_close')
          .delete()
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      await supabase.from('rsw_location_tracking')
          .delete()
          .gte('last_visitation_date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      print('Successfully deleted all data for year $year');
    } catch (e) {
      print('Error deleting year data: $e');
    }
  }

  // PART 2 STARTS HERE - UI WIDGET BUILDERS

  Widget _buildArchiveCard(Map<String, dynamic> archiveData, int index) {
    final year = archiveData['year'] as int;
    final totalPatients = archiveData['totalPatients'] as int;
    final maleCount = archiveData['maleCount'] as int;
    final femaleCount = archiveData['femaleCount'] as int;
    final totalAppointments = archiveData['totalAppointments'] as int;
    final totalDiagnoses = archiveData['totalDiagnoses'] as int;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Year and Export Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3182CE).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calendar_today,
                      color: Color(0xFF3182CE),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Archive: $year',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3748),
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _exportToCSV(year, index),
                icon: const Icon(Icons.download),
                label: const Text('Export CSV'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF38A169),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),

          // Expiration Warning Banner
          if (archiveData['isExpiring'] == true) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: archiveData['daysRemaining'] <= 7 
                    ? Colors.red.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: archiveData['daysRemaining'] <= 7 
                      ? Colors.red
                      : Colors.orange,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: archiveData['daysRemaining'] <= 7 
                        ? Colors.red
                        : Colors.orange,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Data Retention Warning',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: archiveData['daysRemaining'] <= 7 
                                ? Colors.red
                                : Colors.orange.shade900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'This year\'s data will be permanently deleted in ${archiveData['daysRemaining']} days (${DateFormat('MMM dd, yyyy').format(archiveData['deletionDate'])}). '
                          'Please export if needed.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),

          // Exported Tables List
Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text(
      'Exported Tables',
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(0xFF2D3748),
      ),
    ),
    const SizedBox(height: 16),
    LayoutBuilder(
      builder: (context, constraints) {
        final items = [
          'Patient',
          'Appointment',
          'Diagnosis',
          'Treatment Plan',
          'Medical History',
          'Laboratory Test',
          'Sexual And Reproductive Health',
          'Symptoms And Current Complaint',
          'Day Close',
          'RSW Location Tracking',
        ];
        
        return Column(
          children: [
            for (int i = 0; i < items.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(child: _buildTableChip(items[i])),
                    const SizedBox(width: 12),
                    if (i + 1 < items.length)
                      Expanded(child: _buildTableChip(items[i + 1]))
                    else
                      const Expanded(child: SizedBox()),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  ],
)
],
      ),
    );
  }

  Widget _buildTableChip(String tableName) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(
            Icons.table_chart,
            size: 18,
            color: Color.fromARGB(255, 225, 56, 47),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tableName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3748),
              ),
            ),
          ),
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
              color: isActive
                  ? const Color(0xFFB60825).withOpacity(0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isActive
                  ? Border.all(color: const Color(0xFFB60825).withOpacity(0.3))
                  : null,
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
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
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

  // PART 2 ENDS HERE

// PART 3 - MAIN BUILD METHOD
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sidebar
            Container(
              width: 280,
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
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          _buildSidebarButton(
                            title: 'Dashboard',
                            icon: Icons.dashboard,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => Dashboard()),
                              );
                            },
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
                            isActive: true,
                            onPressed: () {},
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
                                  MaterialPageRoute(
                                      builder: (context) => const AdminLoginPage()),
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Data Archive',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D3748),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'View and export historical patient records by year',
                          style: TextStyle(
                            fontSize: 16,
                            color: Color(0xFF718096),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    

                    // Archive Cards
                    if (isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(48.0),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (archivedYears.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(48),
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
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.archive_outlined,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No Archived Data Available',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Archived data will appear here once patient records are added',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...archivedYears.asMap().entries.map((entry) {
                        final index = entry.key;
                        final archiveData = entry.value;
                        return _buildArchiveCard(archiveData, index);
                      }).toList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}