import 'package:flutter/material.dart';
import 'package:shc/analytics/monthly_report_page.dart';
import 'package:shc/archive/archive_page.dart';
import 'package:shc/home_page/home_page.dart';
import 'package:shc/login_page/login_page.dart';
import 'package:shc/patient_page/patient_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:shc/patient_page/medical_history.dart';


import '../login_page/admin_session.dart' show AdminSession;
import 'closing_day_manager.dart';


class AppointmentPage extends StatefulWidget {
  const AppointmentPage({super.key});

  @override
  _AppointmentPageState createState() => _AppointmentPageState();
}

class _AppointmentPageState extends State<AppointmentPage> {
  final supabase = Supabase.instance.client;
  final closingDayManager = ClosingDayManager();
  
  List<Map<String, dynamic>> allAppointments = [];
  List<Map<String, dynamic>> appointments = [];
  List<Map<String, dynamic>> filteredAppointments = [];
  List<Map<String, dynamic>> closingDays = [];
  String searchQuery = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAppointments();
    _fetchClosingDays();
  }

  Future<void> _initializeData() async {
    setState(() => isLoading = true);
    await Future.wait([_fetchAppointments(), _fetchClosingDays()]);
    setState(() => isLoading = false);
  }

  Future<void> _fetchAppointments() async {
    setState(() => isLoading = true);

    try {
      final List<dynamic> response = await Supabase.instance.client
          .from('appointment')
          .select('*, patient:patient_id(*)')
          .order('appointment_date', ascending: false);

      final List<Map<String, dynamic>> fetchedData =
          response.cast<Map<String, dynamic>>();

      final now = DateTime.now();

     final filteredData = fetchedData.where((appointment) {
  final appointmentDateStr = appointment['appointment_date'];
  final appointmentDateUTC = DateTime.parse(appointmentDateStr);
  final appointmentDate = DateTime(
    appointmentDateUTC.year,
    appointmentDateUTC.month,
    appointmentDateUTC.day,
    appointmentDateUTC.hour,
    appointmentDateUTC.minute,
  );
  
  // Only show appointments that are in the future or happening now
  return appointmentDate.isAfter(now) || appointmentDate.isAtSameMomentAs(now);
}).toList();

      setState(() {
        allAppointments = filteredData;
        appointments = filteredData;
        filteredAppointments = filteredData;
        isLoading = false;
      });
    } catch (e) {
      print('!!! Supabase Appointment Fetch Error: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchClosingDays() async {
    try {
      final fetchedDays = await closingDayManager.fetchClosingDays();
      setState(() {
        closingDays = fetchedDays;
      });
    } catch (e) {
      _showDialog('Error fetching closing days: $e', isError: true);
    }
  }

  Future<void> _checkAndCancelConflictingAppointments() async {
    try {
      for (var appointment in appointments) {
        if (appointment['status'] == 'Pending') {
          final appointmentDate = DateTime.parse(
            appointment['appointment_date'],
          );
          final appointmentDateOnly = DateTime(
            appointmentDate.year,
            appointmentDate.month,
            appointmentDate.day,
          );

          if (closingDayManager.isDateClosed(closingDays, appointmentDateOnly)) {
            await supabase
                .from('appointment')
                .update({'status': 'Cancelled - Clinic Closed'})
                .eq('id', appointment['id']);
          }
        }
      }
      _fetchAppointments();
    } catch (e) {
      _showDialog(
        'Error checking conflicting appointments: $e',
        isError: true,
      );
    }
  }

  void _filterSearch(String query) {
    final lowerQuery = query.toLowerCase();
    setState(() {
      searchQuery = query;
      final now = DateTime.now();
      filteredAppointments = appointments.where((appointment) {
        final appointmentDateUTC = DateTime.parse(appointment['appointment_date']);
        final appointmentDate = DateTime(
          appointmentDateUTC.year,
          appointmentDateUTC.month,
          appointmentDateUTC.day,
          appointmentDateUTC.hour,
          appointmentDateUTC.minute,
        );
        final status = appointment['status']?.toString().toLowerCase() ?? 'pending';
        
        if (status == 'pending' && !appointmentDate.isAfter(now)) {
          return false;
        }

        final patientNumber =
            appointment['patient']?['patient_number']
                ?.toString()
                .toLowerCase() ??
            '';
        final firstName =
            appointment['patient']?['first_name']
                ?.toString()
                .toLowerCase() ??
            '';
        final lastName =
            appointment['patient']?['last_name']
                ?.toString()
                .toLowerCase() ??
            '';
        final fullName = '$firstName $lastName';

        return patientNumber.contains(lowerQuery) ||
            firstName.contains(lowerQuery) ||
            lastName.contains(lowerQuery) ||
            fullName.contains(lowerQuery);
      }).toList();
    });
  }

  Future<void> _handleCheckAction(int appointmentId) async {
    try {
      await supabase
          .from('appointment')
          .update({'status': 'Checked'})
          .eq('id', appointmentId);
      _fetchAppointments();
      _showDialog('Appointment checked successfully');
    } catch (e) {
      _showDialog('Error updating appointment: $e', isError: true);
    }
  }

  Future<void> _handleCancelAction(int appointmentId) async {
    try {
      await supabase
          .from('appointment')
          .update({'status': 'Cancelled'})
          .eq('id', appointmentId);
      _fetchAppointments();
      _showDialog('Appointment cancelled successfully');
    } catch (e) {
      _showDialog('Error updating appointment: $e', isError: true);
    }
  }

  void _showDialog(String message, {bool isError = false}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.check_circle_outline,
                color: isError ? Colors.red : Colors.green,
              ),
              const SizedBox(width: 8),
              Text(
                isError ? 'Error' : 'Success',
                style: TextStyle(
                  color: isError ? Colors.red : Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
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

  Future<void> _showAddClosingDayDialog() async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AddClosingDayDialog(
          onAdd: (date, description) async {
            try {
              await closingDayManager.addClosingDay(date, description);
              _fetchClosingDays();
              _checkAndCancelConflictingAppointments();
              _showDialog('Closing day added successfully');
            } catch (e) {
              _showDialog('Error adding closing day: $e', isError: true);
            }
          },
        );
      },
    );
  }

  void _showViewAllClosingDaysDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return ViewAllClosingDaysDialog(
          closingDays: closingDays,
          onDelete: (id) async {
            try {
              await closingDayManager.deleteClosingDay(id);
              _fetchClosingDays();
              _showDialog('Closing day deleted successfully');
            } catch (e) {
              _showDialog('Error deleting closing day: $e', isError: true);
            }
          },
        );
      },
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'checked':
        return const Color(0xFF10B981);
      case 'cancelled':
      case 'cancelled - clinic closed':
        return const Color(0xFFEF4444);
      case 'pending':
      default:
        return const Color(0xFF3B82F6);
    }
  }

  Color _getStatusBgColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'checked':
        return const Color(0xFF10B981).withOpacity(0.1);
      case 'cancelled':
      case 'cancelled - clinic closed':
        return const Color(0xFFEF4444).withOpacity(0.1);
      case 'pending':
      default:
        return const Color(0xFF3B82F6).withOpacity(0.1);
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
                        color: const Color(0xFFB60825).withOpacity(0.3),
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
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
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

  Widget _buildAppointmentCard(Map<String, dynamic> appointment) {
    final appointmentDate = DateTime.parse(appointment['appointment_date']);
    final patient = appointment['patient'];
    final patientName =
        patient != null
            ? '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'
                .trim()
            : 'Unknown Patient';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patientName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2D3748),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${patient?['patient_number'] ?? 'N/A'}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF718096),
                        ),
                      ),
                    ],
                  ),
                ),
                IntrinsicWidth(
                  child: Row(
                    children: [
                      Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  decoration: BoxDecoration(
    color: _getStatusBgColor(appointment['status']),
    borderRadius: BorderRadius.circular(20),
  ),
  child: Text(
    appointment['status'] ?? 'Pending',
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: _getStatusColor(appointment['status']),
    ),
  ),
),
                      const SizedBox(width: 8),
                      Container(
                        height: 36,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => MedicalHistoryPage(
                                      patientId: patient['patient_id'].toString(),
                                    ),
                              ),
                            );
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
                            'Details',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildInfoItem(
                    Icons.calendar_today,
                    'Date & Time',
                    DateFormat('MMM d, yyyy • h:mm a').format(appointmentDate),
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    Icons.person,
                    'Type',
                    appointment['type_of_patient'] ?? 'N/A',
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    Icons.medical_services,
                    'Purpose',
                    appointment['purpose'] ?? 'N/A',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (appointment['status'] == 'Pending') ...[
                  ElevatedButton.icon(
                    onPressed: () => _handleCheckAction(appointment['id']),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Check In'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _handleCancelAction(appointment['id']),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Cancel'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(color: Color(0xFFEF4444)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: const Color(0xFF718096)),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF718096),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF2D3748),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                                MaterialPageRoute(
                                  builder: (context) => Dashboard(),
                                ),
                              );
                            },
                          ),
                          _buildSidebarButton(
                            title: 'Patients',
                            icon: Icons.people,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PatientsPage(),
                                ),
                              );
                            },
                          ),
                          _buildSidebarButton(
                            title: 'Appointments',
                            icon: Icons.calendar_today,
                            isActive: true,
                            onPressed: () {},
                          ),
                          _buildSidebarButton(
                            title: 'Report',
                            icon: Icons.pie_chart,
                            isActive: false,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MonthlyReportPage(),
                                ),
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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Appointments',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2D3748),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Manage patient appointments and clinic schedules',
                              style: TextStyle(
                                fontSize: 16,
                                color: Color(0xFF718096),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: _showAddClosingDayDialog,
                              icon: const Icon(Icons.event_busy, size: 18),
                              label: const Text('Add Closing Day'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFB60825),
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
                            const SizedBox(width: 16),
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
                                onChanged: _filterSearch,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    ClosingDayNoticeCard(
                      closingDays: closingDays,
                      onViewMore: _showViewAllClosingDaysDialog,
                    ),
                    if (isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (filteredAppointments.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(48),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              spreadRadius: 1,
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 48,
                              color: Color(0xFF718096),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No appointments found',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF718096),
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Appointments will appear here when patients schedule them',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF718096),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...filteredAppointments.map(_buildAppointmentCard),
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