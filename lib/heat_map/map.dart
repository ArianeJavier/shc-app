// PRODUCTION-READY map.dart for Windows Desktop Installer - FIXED OSM
import 'package:shc/heat_map/heat_map.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:math' as math;
import 'package:shc/heat_map/normalization.dart';
import 'package:http/http.dart' as http;

class HeatMapScreen extends StatefulWidget {
  const HeatMapScreen({super.key});

  @override
  HeatMapScreenState createState() => HeatMapScreenState();
}

class HeatMapScreenState extends State<HeatMapScreen> {
  Map<String, dynamic>? selectedArea;
  final MapController _mapController = MapController();
  List<Map<String, dynamic>> selectedAreaPatients = [];

  double _currentZoom = 14.0;
  bool _isLoading = true;
  Set<String> _selectedColors = {};
  String? _errorMessage;
  
  final double _minZoom = 14.0;
  final double _maxZoom = 18.0;
  List<dynamic> response = [];
  
  // Network diagnostics
  bool _networkChecked = false;
  bool _tilesLoadedSuccessfully = false;

  void _zoomIn() {
    setState(() {
      _currentZoom = (_currentZoom + 0.5).clamp(_minZoom, _maxZoom);
      _mapController.move(_mapController.camera.center, _currentZoom);
    });
  }

  void _zoomOut() {
    setState(() {
      _currentZoom = (_currentZoom - 0.5).clamp(_minZoom, _maxZoom);
      _mapController.move(_mapController.camera.center, _currentZoom);
    });
  }

  void focusOnAreaByName(String query) {
    final lowerQuery = query.toLowerCase();
    final allAreas = [...barangays, ...municipalities];
    Map<String, dynamic>? match;
    
    try {
      match = allAreas.firstWhere(
        (area) => (area["name"] as String).toLowerCase() == lowerQuery,
      );
    } catch (e) {
      match = null;
    }

    if (match != null) {
      final LatLng center = match["center"];
      _mapController.move(center, 13);
      setState(() {
        selectedArea = match;
        if (match != null) {
          _loadSelectedAreaPatients(match);
        }
      });
    } else {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.orange),
                SizedBox(width: 8),
                Text('Not Found', style: TextStyle(color: Colors.orange)),
              ],
            ),
            content: Text("Location '$query' not found"),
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
  }

Future<bool> _checkNetworkConnectivity() async {
    if (_networkChecked) return true;
    
    try {
      debugPrint('🌐 Testing network connectivity...');
      
      final response = await http.get(
        Uri.parse('https://tile.openstreetmap.org/0/0/0.png'),
        headers: {
          'User-Agent': 'SPC-Social-Hygiene-Clinic/1.0.0 (Windows Desktop; +https://github.com/ArianeJavier/shc-app)',
          'Referer': 'https://github.com/ArianeJavier/shc-app',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        debugPrint('✅ Network OK: Status ${response.statusCode}');
        _networkChecked = true;
        return true;
      }
      
      debugPrint('⚠️ Unexpected status: ${response.statusCode}');
      return false;
    } catch (e) {
      debugPrint('❌ Network check error: $e');
      return false;
    }
  }

  Future<void> fetchActiveCases() async {
    final normalizer = NormalizationService();
    if (!normalizer.isLoaded) {
      debugPrint('⚠️ Waiting for normalization service...');
      await Future.delayed(const Duration(milliseconds: 500));
      if (!normalizer.isLoaded) {
        throw Exception('Normalization service not ready');
      }
    }
    
    try {
      debugPrint('🔍 Querying Supabase...');
      
      final fetchedData = await Supabase.instance.client
        .from('treatment_plan')
        .select('''
          patient_id,
          active,
          date,
          time_stored,
          patient!inner(
            first_name,
            middle_name,
            last_name,
            suffix,
            barangay,
            city,
            rsw,
            patient_number,
            work_address
          )
        ''')
        .eq('active', true)
        .timeout(const Duration(seconds: 30));

      final rswPatients = await Supabase.instance.client
        .from('patient')
        .select('''
          patient_id,
          first_name,
          middle_name,
          last_name,
          suffix,
          barangay,
          city,
          rsw,
          patient_number,
          work_address
        ''')
        .eq('rsw', true)
        .timeout(const Duration(seconds: 30));

      final Map<String, Map<String, dynamic>> latestPlans = {};
      for (final row in fetchedData) {
        final pid = row['patient_id']?.toString();
        if (pid == null) continue;

        final rowDateTime = DateTime.parse("${row['date']} ${row['time_stored']}");

        if (!latestPlans.containsKey(pid)) {
          latestPlans[pid] = row;
        } else {
          final existing = latestPlans[pid]!;
          final existingDateTime = DateTime.parse("${existing['date']} ${existing['time_stored']}");
          if (rowDateTime.isAfter(existingDateTime)) {
            latestPlans[pid] = row;
          }
        }
      }

      final Map<String, int> caseCounts = {};
      final Map<String, int> rswCounts = {};
      final Map<String, bool> rswByArea = {};
      int totalSanPabloCases = 0;

      final Set<String> activePatientsWithRSW = {};

      for (final row in latestPlans.values) {
        final patient = row['patient'] as Map<String, dynamic>?;
        if (patient == null) continue;

        final rawCity = patient['city']?.toString() ?? '';
        final rawBarangay = patient['barangay']?.toString() ?? '';
        final rsw = patient['rsw'] == true;
        final patientId = patient['patient_id']?.toString() ?? '';

        final normalizedCity = normalizer.normalizeCity(rawCity);
        final normalizedBarangay = normalizer.normalizeBarangay(rawBarangay);

        if (rsw) {
          final rswWorkBarangay = normalizer.normalizeBarangay(rawBarangay);
          totalSanPabloCases += 1;
          caseCounts[rswWorkBarangay] = (caseCounts[rswWorkBarangay] ?? 0) + 1;
          rswByArea[rswWorkBarangay] = true;
          activePatientsWithRSW.add(patientId);
        } else {
          if (normalizedCity.toLowerCase() == 'san pablo') {
            totalSanPabloCases += 1;
            caseCounts[normalizedBarangay] = (caseCounts[normalizedBarangay] ?? 0) + 1;
          } else {
            caseCounts[normalizedCity] = (caseCounts[normalizedCity] ?? 0) + 1;
          }
        }
      }

      for (final patient in rswPatients) {
        final patientId = patient['patient_id']?.toString() ?? '';
        if (activePatientsWithRSW.contains(patientId)) continue;
        
        final rawBarangay = patient['barangay']?.toString() ?? '';
        final normalizedWorkBarangay = normalizer.normalizeBarangay(rawBarangay);

        rswByArea[normalizedWorkBarangay] = true;
        rswCounts[normalizedWorkBarangay] = (rswCounts[normalizedWorkBarangay] ?? 0) + 1;
      }

      response = latestPlans.values.toList();

      if (!mounted) return;

      setState(() {
        for (var area in barangays) {
          final normalized = normalizer.normalizeBarangay(area['name']);
          area['cases'] = caseCounts[normalized] ?? 0;
          area['rsw'] = rswByArea[normalized] ?? false;
          area['rsw_count'] = rswCounts[normalized] ?? 0;
        }

        for (var area in municipalities) {
          final normalized = normalizer.normalizeCity(area['name']);
          if (normalized.toLowerCase() == 'san pablo') {
            area['cases'] = totalSanPabloCases;
            area['rsw'] = barangays.any((b) => (b['rsw'] ?? false));
            area['rsw_count'] = barangays.fold<int>(0, (sum, b) => sum + ((b['rsw_count'] ?? 0) as int));
          } else {
            area['cases'] = caseCounts[normalized] ?? 0;
            area['rsw'] = rswByArea[normalized] ?? false;
            area['rsw_count'] = rswCounts[normalized] ?? 0;
          }
        }
      });
      
      debugPrint('✅ Data loaded: ${areasWithCases.length} markers');
      
    } catch (e, stackTrace) {
      debugPrint('❌ Error fetching data: $e');
      debugPrint('Stack: $stackTrace');
      rethrow;
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeMap();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initializeMap() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      debugPrint('🔄 Initializing map...');

      // Check network connectivity
      final networkOk = await _checkNetworkConnectivity();
      if (!networkOk) {
        throw Exception(
          'Cannot connect to map servers.\n\n'
          'Please check:\n'
          '• Internet connection is active\n'
          '• Windows Firewall allows this app\n'
          '• No antivirus blocking network access'
        );
      }

      final normalizer = NormalizationService();
      if (!normalizer.isLoaded) {
        await normalizer.loadNormalizationMap();
      }

      await fetchActiveCases();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (error) {
      debugPrint('❌ Map initialization error: $error');
      
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = error.toString();
        });
      }
    }
  }

  void _loadSelectedAreaPatients(Map<String, dynamic> area) {
    if (response.isEmpty) {
      selectedAreaPatients = [];
      return;
    }

    final areaName = area['name'].toString().toLowerCase().trim();
    final normalizer = NormalizationService();

    selectedAreaPatients = response.where((row) {
      final patient = row['patient'] as Map<String, dynamic>?;
      if (patient == null) return false;

      final city = normalizer.normalizeCity(patient['city']?.toString() ?? '');
      final barangay = normalizer.normalizeBarangay(patient['barangay']?.toString() ?? '');
      final normalizedAreaName = normalizer.normalizeBarangay(areaName);

      if (normalizedAreaName.toLowerCase() == 'san pablo') {
        return city.toLowerCase() == 'san pablo';
      }

      return barangay.toLowerCase() == normalizedAreaName.toLowerCase() ||
             city.toLowerCase() == normalizedAreaName.toLowerCase();

    }).map((row) {
      final p = row['patient'] as Map<String, dynamic>;
      return {
        'patient_id': p['patient_id'],
        'patient_number': p['patient_number'],
        'work_address': p['work_address'],
        'first_name': p['first_name'],
        'middle_name': p['middle_name'],
        'last_name': p['last_name'],
        'suffix': p['suffix'],
        'rsw': p['rsw'],
      };
    }).toList();
  }

  final List<Map<String, dynamic>> barangays = [
    {"name": "Santa Catalina", "center": LatLng(14.12377020794452, 121.34528305321612), "cases": 0},
    {"name": "San Buenaventura", "center": LatLng(14.11194172480081, 121.33141026936963), "cases": 0},
    {"name": "San Lorenzo", "center": LatLng(14.11302527552541, 121.34919350235397), "cases": 0},
    {"name": "Santo Angel", "center": LatLng(14.104447024597508, 121.36548704042845), "cases": 0},
    {"name": "San Mateo", "center": LatLng(14.109184692053718, 121.29907585679572), "cases": 0},
    {"name": "Dolores", "center": LatLng(14.103414616586784, 121.33229847584795), "cases": 0},
    {"name": "San Marcos", "center": LatLng(14.102603753148989, 121.3006325886125), "cases": 0},
    {"name": "Santa Maria Magdalena", "center": LatLng(14.094292236725046, 121.30491741163804), "cases": 0},
    {"name": "San Pedro", "center": LatLng(14.095001768240992, 121.32973803282064), "cases": 0},
    {"name": "San Juan", "center": LatLng(14.093633384055938, 121.29640001952654), "cases": 0},
    {"name": "San Diego", "center": LatLng(14.088373222603021, 121.36213522688166), "cases": 0},
    {"name": "Santa Isabel", "center": LatLng(14.087237313310123, 121.3510694394028), "cases": 0},
    {"name": "Santa Filomina", "center": LatLng(14.089477500311563, 121.28730783408245), "cases": 0},
    {"name": "Del Remedio", "center": LatLng(14.084257197675242, 121.31014280557127), "cases": 0},
    {"name": "San Lucas 1", "center": LatLng(14.083091482727973, 121.32519194009882), "cases": 0},
    {"name": "San Lucas 2", "center": LatLng(14.087095435273962, 121.32675955827877), "cases": 0},
    {"name": "Concepcion", "center": LatLng(14.079294406411478, 121.34076087816705), "cases": 0},
    {"name": "Barangay V-A (Pob.)", "center": LatLng(14.076162292420914, 121.32485084649846), "cases": 0},
    {"name": "Barangay V-B (Pob.)", "center": LatLng(14.072326148723667, 121.32446564814668), "cases": 0},
    {"name": "Barangay V-C (Pob.)", "center": LatLng(14.072028791026055, 121.32538532042132), "cases": 0},
    {"name": "Barangay V-D (Pob.)", "center": LatLng(14.072160950050518, 121.32504470106036), "cases": 0},
    {"name": "San Crispin", "center": LatLng(14.08191072673364, 121.28115730303097), "cases": 0},
    {"name": "Barangay VI-A (Pob.)", "center": LatLng(14.072968362232528, 121.3229951333407), "cases": 0},
    {"name": "Barangay VI-B (Pob.)", "center": LatLng(14.078251513614576, 121.32276201714569), "cases": 0},
    {"name": "Bagong Pook VI-C (Pob.)", "center": LatLng(14.074516959591524, 121.32092130429432), "cases": 0},
    {"name": "Barangay VI-D (Pob.)", "center": LatLng(14.078074907852306, 121.32160887924847), "cases": 0},
    {"name": "Barangay VI-E (Pob.)", "center": LatLng(14.074580819051132, 121.31769534799972), "cases": 0},
    {"name": "Barangay IV-A (Pob.)", "center": LatLng(14.072392228159478, 121.33148240698293), "cases": 0},
    {"name": "Barangay IV-B (Pob.)", "center": LatLng(14.072260069268735, 121.32746309852335), "cases": 0},
    {"name": "Barangay IV-C (Pob.)", "center": LatLng(14.07159927366882, 121.3261346830155), "cases": 0},
    {"name": "Barangay I-A (Pob.)", "center": LatLng(14.072553272497885, 121.31748138151089), "cases": 0},
    {"name": "Barangay I-B (Pob.)", "center": LatLng(14.069392179788464, 121.31588486232435), "cases": 0},
    {"name": "San Roque", "center": LatLng(14.069631658039238, 121.31158907358538), "cases": 0},
    {"name": "Bagong Bayan II-A (Pob.)", "center": LatLng(14.063356233609786, 121.31950772347571), "cases": 0},
    {"name": "Barangay II-B (Pob.)", "center": LatLng(14.063449687694803, 121.32143455735155), "cases": 0},
    {"name": "Barangay II-C (Pob.)", "center": LatLng(14.06558319720386, 121.32244258425462), "cases": 0},
    {"name": "Barangay II-D (Pob.)", "center": LatLng(14.067428172618408, 121.3230266814113), "cases": 0},
    {"name": "Barangay II-E (Pob.)", "center": LatLng(14.064851494388002, 121.32499920002182), "cases": 0},
    {"name": "Barangay II-F (Pob.)", "center": LatLng(14.06158059873936, 121.32268699937084), "cases": 0},
    {"name": "San Rafael (Pob.)", "center": LatLng(14.070557307058488, 121.3029994496715), "cases": 0},
    {"name": "Barangay VII-A (Pob.)", "center": LatLng(14.070271483399102, 121.32142271352116), "cases": 0},
    {"name": "Barangay VII-B (Pob.)", "center": LatLng(14.069804630551571, 121.3237340191321), "cases": 0},
    {"name": "Barangay VII-C (Pob.)", "center": LatLng(14.069022334595704, 121.32496844118356), "cases": 0},
    {"name": "Barangay VII-D (Pob.)", "center": LatLng(14.068750925169246, 121.32561034065033), "cases": 0},
    {"name": "Barangay VII-E (Pob.)", "center": LatLng(14.068196241421067, 121.32355455900411), "cases": 0},
    {"name": "Barangay III-A (Pob.)", "center": LatLng(14.067000914629054, 121.3266370088163), "cases": 0},
    {"name": "Barangay III-B (Pob.)", "center": LatLng(14.069088232968351, 121.32749716045942), "cases": 0},
    {"name": "Barangay III-C (Pob.)", "center": LatLng(14.06760141955377, 121.33032430115556), "cases": 0},
    {"name": "Barangay III-D (Pob.)", "center": LatLng(14.070211596691216, 121.33069898245267), "cases": 0},
    {"name": "Barangay III-E (Pob.)", "center": LatLng(14.071037595906951, 121.33352612314918), "cases": 0},
    {"name": "BarangayIII-F (Pob.)", "center": LatLng(14.068163105757849, 121.32841683273408), "cases": 0},
    {"name": "Atisan", "center": LatLng(13.976305831991112, 121.27180179485288), "cases": 0},
    {"name": "Bagong Bayan II-A (Pob.)", "center": LatLng(14.067428448671318, 121.31888039316972), "cases": 0},
    {"name": "Bautista", "center": LatLng(13.99663359284645, 121.2773881507641), "cases": 0},
    {"name": "San Antonio I", "center": LatLng(14.012423429621688, 121.33859406117021), "cases": 0},
    {"name": "San Antonio II", "center": LatLng(13.995439746204347, 121.33058695103075), "cases": 0},
    {"name": "San Bartolome", "center": LatLng(14.027979992718585, 121.28921260410937), "cases": 0},
    {"name": "San Cristobal", "center": LatLng(14.025702349525716, 121.37788476441351), "cases": 0},
    {"name": "San Francisco", "center": LatLng(14.060085316579077, 121.32923823454867), "cases": 0},
    {"name": "San Gabriel", "center": LatLng(14.052186960626184, 121.31099939216305), "cases": 0},
    {"name": "San Gregorio", "center": LatLng(14.04937711073925, 121.32920499764381), "cases": 0},
    {"name": "San Ignacio", "center": LatLng(14.046335638883239, 121.34289552974862), "cases": 0},
    {"name": "San Isidro", "center": LatLng(13.983895072831562, 121.31351325232349), "cases": 0},
    {"name": "San Joaquin", "center": LatLng(14.031483407827977, 121.32695581969234), "cases": 0},
    {"name": "San Jose", "center": LatLng(14.062660130361357, 121.3388340442912), "cases": 0},
    {"name": "San Miguel", "center": LatLng(14.042341897930012, 121.30066463372741), "cases": 0},
    {"name": "San Nicolas", "center": LatLng(14.067617490397584, 121.29510910483245), "cases": 0},
    {"name": "San Vicente", "center": LatLng(14.022721434399143, 121.34231829844524), "cases": 0},
    {"name": "Santa Ana", "center": LatLng(14.008538974493115, 121.32565233664386), "cases": 0},
    {"name": "Santa Cruz", "center": LatLng(14.021366460173084, 121.3518151034943), "cases": 0},
    {"name": "Santa Elena", "center": LatLng(14.032206029863628, 121.3621498619301), "cases": 0},
    {"name": "Santa Maria", "center": LatLng(14.025450759005194, 121.31072007436747), "cases": 0},
    {"name": "Santa Monica", "center": LatLng(14.054625580463007, 121.29610244306647), "cases": 0},
    {"name": "Santa Veronica", "center": LatLng(14.048393500355282, 121.29042298122346), "cases": 0},
    {"name": "Santiago I", "center": LatLng(14.019759881183788, 121.28092617617453), "cases": 0},
    {"name": "Santiago II", "center": LatLng(14.006570955194926, 121.27478118467216), "cases": 0},
    {"name": "Santisimo Rosario", "center": LatLng(14.010124989919058, 121.30733979066797), "cases": 0},
    {"name": "Santo Cristo", "center": LatLng(14.064290772741758, 121.32943091793628), "cases": 0},
    {"name": "Santo Nino", "center": LatLng(14.044580578694886, 121.35051162044857), "cases": 0},
    {"name": "Soledad", "center": LatLng(14.03945152393782, 121.31630643027873), "cases": 0},
  ];

  final List<Map<String, dynamic>> municipalities = [
    {"name": "Alaminos", "center": LatLng(14.0708, 121.2467), "cases": 0},
    {"name": "Rizal", "center": LatLng(14.095782307284622, 121.40262283071091), "cases": 0},
    {"name": "Nagcarlan", "center": LatLng(14.121533780934955, 121.41612550899823), "cases": 0},
    {"name": "Liliw", "center": LatLng(14.129095137346448, 121.43769197662633), "cases": 0},
    {"name": "Majayjay", "center": LatLng(14.142262921503596, 121.48057245203319), "cases": 0},
    {"name": "Calauan", "center": LatLng(14.1486, 121.3142), "cases": 0},
    {"name": "Victoria", "center": LatLng(14.2136, 121.3250), "cases": 0},
    {"name": "Tiaong", "center": LatLng(13.954285174556036, 121.32693776215395), "cases": 0},
    {"name": "Dolores, Quezon", "center": LatLng(14.01074424517939, 121.40497586545352), "cases": 0},
    {"name": "Candelaria", "center": LatLng(13.9314, 121.4243), "cases": 0},
    {"name": "San Pablo", "center": LatLng(14.0692, 121.3250), "cases": 0},
  ];

 List<Map<String, dynamic>> get areasWithCases {
    final barangaysWithCases = barangays.where((area) {
      final cases = area["cases"] ?? 0;
      final rswCount = area["rsw_count"] ?? 0;

      if (cases == 0 && rswCount == 0) return false;

      if (_selectedColors.isEmpty) {
        return true;
      }

      if (_selectedColors.contains('grey')) {
        return rswCount > 0;
      }

      if (cases > 0) {
        final caseColor = _getCaseBasedColor(cases);
        return _selectedColors.contains(caseColor);
      }

      return false;
    }).toList();

    final municipalitiesWithCases = municipalities.where((area) {
      final name = area['name'];
      final cases = area['cases'] ?? 0;
      final rswCount = area["rsw_count"] ?? 0;

      if (name == "San Pablo") return false;

      if (cases == 0 && rswCount == 0) return false;

      if (_selectedColors.isEmpty) return true;

      if (_selectedColors.contains('grey')) {
        return rswCount > 0;
      }

      if (cases > 0) {
        final caseColor = _getCaseBasedColor(cases);
        return _selectedColors.contains(caseColor);
      }

      return false;
    }).toList();

    return [...barangaysWithCases, ...municipalitiesWithCases];
  }

  Color getColorByCases(int cases) {
    if (cases <= 2) return Colors.green;
    if (cases <= 5) return Colors.yellow;
    if (cases <= 8) return Colors.orange;
    return Colors.red;
  }

  String _getCaseBasedColor(int cases) {
    if (cases <= 2) return 'green';
    if (cases <= 5) return 'yellow';
    if (cases <= 8) return 'orange';
    return 'red';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading pin map data...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 24),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = null;
                    _networkChecked = false;
                  });
                  _initializeMap();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        // Left sidebar
        Container(
          width: 250,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border(right: BorderSide(color: Colors.grey[300]!)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose an option:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 12),
              
              _buildLegendItem('green', 'Low (0–2 cases)', Icons.location_pin),
              _buildLegendItem('yellow', 'Moderate (3–5 cases)', Icons.location_pin),
              _buildLegendItem('orange', 'High (6–8 cases)', Icons.location_pin),
              _buildLegendItem('red', 'Critical (9+ cases)', Icons.location_pin),
              _buildLegendItem('grey', 'RSW Patient Location', Icons.location_pin),
              
              const SizedBox(height: 24),
              
              const Text(
                'Summary:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 12),
              
              if (selectedArea != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedArea!['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if ((selectedArea!['cases'] ?? 0) > 0 && !_selectedColors.contains('grey'))
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Cases:'),
                            Text(
                              '${selectedArea!['cases']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 8),
                      if ((selectedArea!['rsw_count'] ?? 0) > 0 && 
                          (_selectedColors.isEmpty || _selectedColors.contains('grey')))
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('RSW Patients:'),
                            Text(
                              '${selectedArea!['rsw_count']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Colors.pink,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ]
              else
                const Text(
                  'Click a pin on the map',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
        ),
        
        // Map section
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: const LatLng(14.0692, 121.3250),
                  initialZoom: _currentZoom,
                  onTap: (tapPosition, point) {
                    _selectNearestArea(point);
                  },
                  minZoom: _minZoom,
                  maxZoom: _maxZoom,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                ),
                children: [
                 TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'com.spc.shc',
    tileProvider: NetworkTileProvider(
      headers: {
        'User-Agent': 'SPC-Social-Hygiene-Clinic/1.0.0 (Windows Desktop; +https://github.com/ArianeJavier/shc-app)',
        'Referer': 'https://github.com/ArianeJavier/shc-app',
      },
    ),
    maxNativeZoom: 19,
    maxZoom: 19,  keepBuffer: 4,
                    panBuffer: 2,
                    backgroundColor: Colors.grey[200],
                    errorTileCallback: (tile, error, stackTrace) {
                      debugPrint('❌ Tile load failed [$tile $error');
                      setState(() {
                        _tilesLoadedSuccessfully = false;
                      });
                    },
                    tileDisplay: TileDisplay.fadeIn(
                      duration: const Duration(milliseconds: 200),
                    ),
                  ),
                  
                  MarkerLayer(markers: _buildHeatMarkers()),
                ],
              ),

              // Zoom controls
              Positioned(
                bottom: 20,
                right: 20,
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: _zoomIn,
                        tooltip: 'Zoom In',
                      ),
                      const Divider(height: 1),
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: _zoomOut,
                        tooltip: 'Zoom Out',
                      ),
                    ],
                  ),
                ),
              ),
              
              // Network status indicator
              /*if (!_networkChecked || !_tilesLoadedSuccessfully)
                Positioned(
                  top: 16,
                  right: 16,
                  child: Card(
                    color: Colors.orange[100],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.warning_amber, size: 16, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Loading map tiles...', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ),
                */
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String colorKey, String label, IconData icon) {
    Color color;
    switch (colorKey) {
      case 'green':
        color = Colors.green;
        break;
      case 'yellow':
        color = Colors.yellow;
        break;
      case 'orange':
        color = Colors.orange;
        break;
      case 'red':
        color = Colors.red;
        break;
      case 'grey':
        color = Colors.pink;
        break;
      default:
        color = Colors.grey;
    }

    final isSelected = _selectedColors.contains(colorKey);

    return InkWell(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedColors.clear();
          } else {
            _selectedColors.clear();
            _selectedColors.add(colorKey);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check, size: 16, color: color),
          ],
        ),
      ),
    );
  }

  List<Marker> _buildHeatMarkers() {
    final List<Marker> markers = [];
    
    for (var area in areasWithCases) {
      final point = area["center"] as LatLng;
      final caseCount = area["cases"] as int;
      final rswCount = area["rsw_count"] ?? 0;
      const double iconSize = 45;

      Color pinColor;
      
      bool showAsRSW = rswCount > 0 && 
                       (_selectedColors.isEmpty || _selectedColors.contains('grey'));
      
      if (showAsRSW) {
        pinColor = Colors.pink;
      } else {
        pinColor = getColorByCases(caseCount);
      }

      markers.add(
        Marker(
          point: point,
          width: iconSize,
          height: iconSize,
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedArea = area;
                _loadSelectedAreaPatients(area);
              });
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.location_pin,
                  color: pinColor,
                  size: iconSize,
                ),
                if (showAsRSW && rswCount > 0)
                  Positioned(
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$rswCount',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.pink,
                        ),
                      ),
                    ),
                  )
                else if (caseCount > 0)
                  Positioned(
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$caseCount',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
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
    
    return markers;
  }

  void _selectNearestArea(LatLng tappedPoint) {
    Map<String, dynamic>? nearest;
    double minDistance = double.infinity;
    
    for (var area in barangays) {
      final areaPoint = area["center"] as LatLng;
      final cases = area["cases"] ?? 0;
      final rswCount = area["rsw_count"] ?? 0;

      if (cases == 0 && rswCount == 0) continue;
      
      final distance = _calculateDistance(
        tappedPoint.latitude,
        tappedPoint.longitude,
        areaPoint.latitude,
        areaPoint.longitude,
      );

      if (distance < 0.03 && distance < minDistance) {
        minDistance = distance;
        nearest = area;
      }
    }

    setState(() {
      selectedArea = nearest;
      if (nearest != null) {
        _loadSelectedAreaPatients(nearest);
      } else {
        selectedAreaPatients = [];
      }
    });
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return math.sqrt(math.pow(lat1 - lat2, 2) + math.pow(lon1 - lon2, 2));
  }
}

  String _getStatusText(int cases) {
    if (cases <= 2) return "Low Risk (Normal Operations)";
    if (cases <= 5) return "Moderate Risk (Increased Monitoring)";
    if (cases <= 8) return "High Risk (Restrictions Recommended)";
    return "Critical Risk (Lockdown Recommended)";
  }


class IndicatorRow extends StatelessWidget {
  final Color color;
  final String label;
  
  const IndicatorRow({super.key, required this.color, required this.label});
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [color.withOpacity(0.8), color.withOpacity(0.3)],
                stops: const [0.0, 1.0],
              ),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black26, width: 0.5),
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}