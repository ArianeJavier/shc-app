import 'package:shc/patient_page/patient_page.dart';
import 'package:shc/patient_page/id_based_form/add_medical.dart';
import 'package:flutter/material.dart';
import 'package:shc/patient_page/medical_record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'rsw_manager.dart'; // 🟢 NEW IMPORT

class MedicalHistoryPage extends StatefulWidget {
  final String patientId;
  const MedicalHistoryPage({super.key, required this.patientId});

  @override
  State<MedicalHistoryPage> createState() => _MedicalHistoryPageState();
}

class _MedicalHistoryPageState extends State<MedicalHistoryPage> {
  final supabase = Supabase.instance.client;
  final rswManager = RSWManager(); // 🟢 NEW INSTANCE

  Future<Map<String, dynamic>> _fetchData() async {
    final patient = await supabase
        .from('patient')
        .select('''
          *,
          house_number,
          street,
          barangay,
          city,
          province,
          zip_code,
          place_of_birth,
          work_address,
          last_rsw_visit_date
        ''')
        .eq('patient_id', widget.patientId)
        .single();

    final treatments = await supabase
        .from('treatment_plan')
        .select('treatment_id')
        .eq('patient_id', widget.patientId);

    final treatmentIds =
        treatments.map((t) => t['treatment_id'] as String).toList();

    if (treatmentIds.isEmpty) {
      return {'patient': patient, 'medical_history': []};
    }

    final history = await supabase
        .from('medical_history')
        .select()
        .in_('treatment_id', treatmentIds)
        .order('date', ascending: false);

    final diagnosis = await supabase
        .from('diagnosis')
        .select()
        .in_('treatment_id', treatmentIds);

    final diagnosisMap = {
      for (var row in diagnosis) row['treatment_id']: row
    };

    final merged = history.map((row) {
      final tId = row['treatment_id'];
      final diag = diagnosisMap[tId];

      return {
        ...row,
        'diagnosis_inf': diag?['diagnosis_inf'] ?? null,
      };
    }).toList();

    return {
      'patient': patient,
      'medical_history': merged,
    };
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

  String _calculateAge(String? birthday) {
    if (birthday == null || birthday.isEmpty) {
      return 'N/A';
    }
    try {
      final birth = DateTime.parse(birthday);
      final today = DateTime.now();
      int age = today.year - birth.year;
      if (today.month < birth.month ||
          (today.month == birth.month && today.day < birth.day)) {
        age--;
      }
      return age.toString();
    } catch (e) {
      return 'Invalid Date';
    }
  }

  Widget _buildInfoCard(String label, dynamic value) {
    final displayValue = value?.toString() ?? 'N/A';

    return Container(
      width: 180,
      margin: const EdgeInsets.only(right: 12, bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 0,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'OpenSansEB',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF666666),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            displayValue.isEmpty ? 'N/A' : displayValue,
            style: TextStyle(
              fontFamily: 'OpenSansSB',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color:
                  displayValue.isEmpty
                      ? Colors.grey.shade500
                      : const Color(0xFF2D2D2D),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _genderAvatar(String? sex) {
    final gender = (sex ?? '').toLowerCase();

    String? asset;

    if (gender == 'male' || gender == 'm') {
      asset = 'assets/gender/male.png';
    } else if (gender == 'female' || gender == 'f') {
      asset = 'assets/gender/female.png';
    }

    if (asset == null) {
      return const Icon(Icons.person_rounded, size: 40, color: Colors.grey);
    }

    return Image.asset(
      asset,
      fit: BoxFit.contain,
    );
  }

  Widget _buildMedicalHistoryCard(
    Map<String, dynamic> item,
    int index,
    String patientId,
  ) {
    final supabase = Supabase.instance.client;
    final treatmentId = item['treatment_id'];
    final cardDate = item['date'];

    Future<Map<String, dynamic>?> fetchDiagnosis() async {
      final result = await supabase
          .from('diagnosis')
          .select('diagnosis_inf')
          .eq('treatment_id', treatmentId)
          .order('date', ascending: false)
          .limit(1);

      if (result.isNotEmpty) {
        return result.first;
      }
      return null;
    }

    return FutureBuilder(
      future: fetchDiagnosis(),
      builder: (context, snapshot) {
        String diagnosisText = 'Loading...';

        if (snapshot.connectionState == ConnectionState.waiting) {
          diagnosisText = "Loading...";
        } else if (snapshot.hasError) {
          diagnosisText = "Error loading diagnosis";
        } else {
          diagnosisText =
              snapshot.data?['diagnosis_inf'] ?? "No diagnosis information";
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                spreadRadius: 0,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFB60825), Color(0xFFD63851)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.medical_services_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        diagnosisText,
                        style: const TextStyle(
                          fontFamily: 'OpenSansSB',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2D2D2D),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            cardDate?.toString() ?? 'No date',
                            style: TextStyle(
                              fontFamily: 'OpenSansSB',
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFB60825), width: 1),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ViewDetails(
                              data: {
                                "patient_id": patientId,
                                "treatment_id": treatmentId,
                                "date": cardDate,
                              },
                            ),
                          ),
                        );
                      },
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text(
                          'View',
                          style: TextStyle(
                            color: Color(0xFFB60825),
                            fontFamily: 'OpenSansSB',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Color(0xFFB60825)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Medical History',
          style: TextStyle(
            fontFamily: 'OpenSansEB',
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2D2D),
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FutureBuilder<Map<String, dynamic>>(
              future: _fetchData(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const SizedBox(width: 60, height: 32);
                }

                final patient = snapshot.data!['patient'];
                final isRSW = patient['rsw'] == true;

                // 🟢 USING RSW MANAGER
                return rswManager.buildRSWToggle(
                  isRSW: isRSW,
                  onTap: () async {
                    final updated = await rswManager.showRSWToggleDialog(
                      context: context,
                      patientId: patient['patient_id'].toString(),
                      currentRSWStatus: isRSW,
                      patientName: _formatFullName(patient),
                    );
                    if (updated && mounted) {
                      setState(() {});
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _fetchData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFB60825)),
              ),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading data',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                      fontFamily: 'OpenSansSB',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!['patient'] == null) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_off_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Patient not found',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                      fontFamily: 'OpenSansSB',
                    ),
                  ),
                ],
              ),
            );
          }

          final patient = snapshot.data!['patient'];
          final histories = (snapshot.data!['medical_history'] as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Clinic Header Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFB60825), Color(0xFFD63851)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFB60825).withOpacity(0.3),
                        spreadRadius: 0,
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Text(
                    'SAN PABLO SOCIAL HYGIENE CLINIC',
                    style: TextStyle(
                      fontSize: 20,
                      fontFamily: 'OpenSansEB',
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 24),

                // Patient Profile Card
                Container(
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
                      Row(
                        children: [
                          Container(
                            height: 80,
                            width: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  Colors.grey.shade200,
                                  Colors.grey.shade300,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              border: Border.all(
                                color: const Color(0xFFB60825),
                                width: 3,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(1),
                              child: _genderAvatar(patient['sex']),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _formatFullName(patient),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontFamily: 'OpenSansEB',
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2D2D2D),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.cake_outlined,
                                      size: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${_calculateAge(patient['birthday'])} years old',
                                      style: TextStyle(
                                        fontFamily: 'OpenSansSB',
                                        fontSize: 16,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.badge_outlined,
                                      size: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'ID: ${patient['patient_number'] ?? 'N/A'}',
                                      style: TextStyle(
                                        fontFamily: 'OpenSansSB',
                                        fontSize: 14,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Container(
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
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'PERSONAL INFORMATION',
                        style: TextStyle(
                          fontSize: 16,
                          fontFamily: 'OpenSansEB',
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB60825),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        runSpacing: 0,
                        children: [
                          _buildInfoCard('BIRTHDAY', patient['birthday'] ?? ''),
                          _buildInfoCard('SEX', patient['sex'] ?? ''),
                          _buildInfoCard(
                            'CIVIL STATUS',
                            patient['civil_status'] ?? '',
                          ),
                          _buildInfoCard(
                            'CONTACT NO.',
                            patient['contact_number'] ?? '',
                          ),
                          _buildInfoCard('EMAIL', patient['email'] ?? ''),
                          _buildInfoCard(
                            'HOUSE NO.',
                            patient['house_number'] ?? '',
                          ),
                          _buildInfoCard('STREET', patient['street'] ?? ''),
                          _buildInfoCard('BARANGAY', patient['barangay'] ?? ''),
                          _buildInfoCard(
                            'CITY/MUNICIPALITY',
                            patient['city'] ?? '',
                          ),
                          _buildInfoCard('PROVINCE', patient['province'] ?? ''),
                          _buildInfoCard('ZIP CODE', patient['zip_code'] ?? ''),
                          _buildInfoCard(
                            'PLACE OF BIRTH',
                            patient['place_of_birth'] ?? '',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 🟢 USING RSW MANAGER FOR INFO SECTION
                rswManager.buildRSWInfoSection(
                  patient: patient,
                  onEdit: () async {
                    final updated = await rswManager.showEditRSWDialog(
                      context: context,
                      patientId: patient['patient_id'].toString(),
                      currentWorkAddress:
                          patient['work_address']?.toString() ?? '',
                      currentBarangay: patient['barangay']?.toString() ?? '',
                      currentCity: patient['city']?.toString() ?? '',
                      currentLastVisit:
                          patient['last_rsw_visit_date']?.toString(),
                    );
                    if (updated && mounted) {
                      setState(() {});
                    }
                  },
                ),

                const SizedBox(height: 24),

                // Medical History Section
                Container(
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'MEDICAL HISTORY',
                            style: TextStyle(
                              fontSize: 16,
                              fontFamily: 'OpenSansEB',
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB60825),
                              letterSpacing: 0.5,
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFB60825), Color(0xFFD63851)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFFB60825,
                                  ).withOpacity(0.3),
                                  spreadRadius: 0,
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () async {
                                  final updated = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => AddMedical(
                                        patientId: widget.patientId,
                                        formData: {},
                                        patientGender: patient['sex'] ?? 'N/A',
                                      ),
                                    ),
                                  );
                                  if (updated == true) {
                                    setState(() {});
                                  }
                                },
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.add_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Add Record',
                                        style: TextStyle(
                                          color: Colors.white,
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
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (histories.isEmpty)
                        Container(
                          height: 200,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.medical_information_outlined,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No medical history found',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                    fontFamily: 'OpenSansSB',
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Add a new record to get started',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                    fontFamily: 'OpenSansSB',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Column(
                          children:
                              histories
                                  .asMap()
                                  .entries
                                  .map(
                                    (entry) => _buildMedicalHistoryCard(
                                      entry.value,
                                      entry.key,
                                      patient['patient_id'],
                                    ),
                                  )
                                  .toList(),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }
}