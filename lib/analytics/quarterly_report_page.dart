import 'package:flutter/material.dart';
import 'package:shc/archive/archive_page.dart';
import 'package:shc/home_page/home_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:shc/analytics/pdf_generator_report.dart';
import 'monthly_report_page.dart';
import 'annually_report_page.dart';
import 'package:shc/patient_page/patient_page.dart';
import 'package:shc/appointment_page/appointment_page.dart';

class QuarterlyReportPage extends StatefulWidget {
  const QuarterlyReportPage({Key? key}) : super(key: key);

  @override
  _QuarterlyReportPageState createState() => _QuarterlyReportPageState();
}

class _QuarterlyReportPageState extends State<QuarterlyReportPage> {
  final supabase = Supabase.instance.client;
  
  int selectedQuarter = ((DateTime.now().month - 1) ~/ 3) + 1;
  int selectedYear = DateTime.now().year;
  
  List<int> quarterlyCounts = List.filled(4, 0);
  Map<String, int> cityCounts = {};
  List<String> cityLabels = [];
  List<int> cityValues = [];
  Map<String, int> barangayCounts = {};
  List<String> barangayLabels = [];
  List<int> barangayValues = [];
  Map<String, int> diagnosisCounts = {};

  final GlobalKey lineChartKey = GlobalKey();
  final GlobalKey cityChartKey = GlobalKey();
  final GlobalKey barangayChartKey = GlobalKey();
  final GlobalKey diagnosisChartKey = GlobalKey();
  
  bool isLoading = true;
  String selectedPeriod = 'Quarterly';

  void clearAllData() {
    setState(() {
      quarterlyCounts = List.filled(4, 0);
      cityCounts = {};
      cityLabels = [];
      cityValues = [];
      barangayCounts = {};
      barangayLabels = [];
      barangayValues = [];
      diagnosisCounts = {};
    });
  }

  @override
  void initState() {
    super.initState();
    loadQuarterlyData();
  }

  Future<void> loadQuarterlyData() async {
    setState(() => isLoading = true);
    await fetchQuarterlyActiveCounts();
    await fetchQuarterlyCityCounts();
    await fetchQuarterlyBarangayCounts();
    await fetchQuarterlyDiagnosisCounts();
    setState(() => isLoading = false);
  }

  DateTime getQuarterStartDate(int year, int quarter) {
    int startMonth = (quarter - 1) * 3 + 1;
    return DateTime(year, startMonth, 1);
  }

  DateTime getQuarterEndDate(int year, int quarter) {
    int endMonth = quarter * 3;
    return DateTime(year, endMonth + 1, 0);
  }

  Future<void> fetchQuarterlyActiveCounts() async {
    try {
      final response = await supabase
          .from('medical_history')
          .select('patient_id, date');

      Map<String, DateTime> firstRecordPerPatient = {};

      for (var row in response) {
        final String patientId = row['patient_id'] ?? '';
        if (patientId.isEmpty) continue;

        DateTime? date = DateTime.tryParse(row['date'].toString());
        if (date == null) continue;

        if (!firstRecordPerPatient.containsKey(patientId) ||
            date.isBefore(firstRecordPerPatient[patientId]!)) {
          firstRecordPerPatient[patientId] = date;
        }
      }

      List<int> counts = List.filled(4, 0);
      for (var date in firstRecordPerPatient.values) {
        if (date.year == selectedYear) {
          int quarter = ((date.month - 1) ~/ 3);
          counts[quarter] += 1;
        }
      }

      setState(() {
        quarterlyCounts = counts;
      });
    } catch (e) {
      print('fetchQuarterlyActiveCounts error: $e');
    }
  }

  Future<void> fetchQuarterlyCityCounts() async {
    try {
      final startDate = getQuarterStartDate(selectedYear, selectedQuarter);
      final endDate = getQuarterEndDate(selectedYear, selectedQuarter);

      final response = await supabase
          .from('medical_history')
          .select('patient_id, date')
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      Map<String, DateTime> patientsInQuarter = {};
      for (var row in response) {
        final String patientId = row['patient_id'] ?? '';
        if (patientId.isEmpty) continue;
        DateTime? date = DateTime.tryParse(row['date'].toString());
        if (date == null) continue;
        
        if (!patientsInQuarter.containsKey(patientId) ||
            date.isBefore(patientsInQuarter[patientId]!)) {
          patientsInQuarter[patientId] = date;
        }
      }

      List<String> patientIds = patientsInQuarter.keys.toList();
      if (patientIds.isEmpty) {
        setState(() {
          cityCounts = {};
          cityLabels = [];
          cityValues = [];
        });
        return;
      }

      const int chunkSize = 500;
      Map<String, String> patientCity = {};

      for (int i = 0; i < patientIds.length; i += chunkSize) {
        final chunk = patientIds.sublist(
            i, (i + chunkSize > patientIds.length) ? patientIds.length : i + chunkSize);

        final res = await supabase
            .from('patient')
            .select('patient_id, city')
            .in_('patient_id', chunk);

        if (res != null && res is List) {
          for (var row in res) {
            final id = row['patient_id'];
            final city = (row['city'] ?? '').toString().trim();
            if (id != null) patientCity[id] = city;
          }
        }
      }

      Map<String, int> counts = {};
      for (var id in patientIds) {
        final rawCity = (patientCity[id] ?? '').trim();
        if (rawCity.isEmpty) continue;
        final city = rawCity.toLowerCase();
        counts[city] = (counts[city] ?? 0) + 1;
      }

      final entries = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      setState(() {
        cityCounts = counts;
        cityLabels = entries.map((e) => _titleCase(e.key)).toList();
        cityValues = entries.map((e) => e.value).toList();
      });
    } catch (e) {
      print('fetchQuarterlyCityCounts error: $e');
    }
  }

  Future<void> fetchQuarterlyBarangayCounts() async {
    try {
      final startDate = getQuarterStartDate(selectedYear, selectedQuarter);
      final endDate = getQuarterEndDate(selectedYear, selectedQuarter);

      final response = await supabase
          .from('medical_history')
          .select('patient_id, date')
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      Map<String, DateTime> patientsInQuarter = {};
      for (var row in response) {
        final String patientId = row['patient_id'] ?? '';
        if (patientId.isEmpty) continue;
        DateTime? date = DateTime.tryParse(row['date'].toString());
        if (date == null) continue;
        
        if (!patientsInQuarter.containsKey(patientId) ||
            date.isBefore(patientsInQuarter[patientId]!)) {
          patientsInQuarter[patientId] = date;
        }
      }

      List<String> patientIds = patientsInQuarter.keys.toList();
      if (patientIds.isEmpty) {
        setState(() {
          barangayCounts = {};
          barangayLabels = [];
          barangayValues = [];
        });
        return;
      }

      const int chunkSize = 500;
      List<Map<String, dynamic>> patientRows = [];

      for (int i = 0; i < patientIds.length; i += chunkSize) {
        final chunk = patientIds.sublist(i, min(i + chunkSize, patientIds.length));

        final res = await supabase
            .from('patient')
            .select('patient_id, city, barangay')
            .in_('patient_id', chunk);

        if (res != null && res is List) {
          for (var row in res) {
            patientRows.add(Map<String, dynamic>.from(row));
          }
        }
      }

      Map<String, String> patientCity = {};
      Map<String, String> patientBarangay = {};
      for (var r in patientRows) {
        final id = r['patient_id']?.toString() ?? '';
        patientCity[id] = (r['city'] ?? '').toString();
        patientBarangay[id] = (r['barangay'] ?? '').toString();
      }

      Map<String, int> counts = {};
      for (var pid in patientIds) {
        final city = (patientCity[pid] ?? '').trim();
        final barangayRaw = (patientBarangay[pid] ?? '').trim();

        if (city.isEmpty || barangayRaw.isEmpty) continue;
        if (city.toLowerCase() != 'san pablo city') continue;

        final key = barangayRaw.toLowerCase();
        counts[key] = (counts[key] ?? 0) + 1;
      }

      final entries = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      setState(() {
        barangayCounts = counts;
        barangayLabels = entries.map((e) => _titleCase(e.key)).toList();
        barangayValues = entries.map((e) => e.value).toList();
      });
    } catch (e) {
      print('fetchQuarterlyBarangayCounts error: $e');
    }
  }

  Future<void> fetchQuarterlyDiagnosisCounts() async {
    try {
      final startDate = getQuarterStartDate(selectedYear, selectedQuarter);
      final endDate = getQuarterEndDate(selectedYear, selectedQuarter);

      final response = await supabase
          .from('diagnosis')
          .select('diagnosis_inf, patient_id, date, time_stored')
          .gte('date', startDate.toIso8601String().split('T')[0])
          .lte('date', endDate.toIso8601String().split('T')[0]);

      final data = response as List<dynamic>?;
      if (data == null || data.isEmpty) {
        setState(() => diagnosisCounts = {});
        return;
      }

      final Map<String, Map<String, dynamic>> latestPerDay = {};

      for (var row in data) {
        final String patientId = row['patient_id'].toString();
        final String date = row['date'].toString();
        final String timeStored = row['time_stored'].toString();
        final String key = "$patientId-$date";

        if (!latestPerDay.containsKey(key)) {
          latestPerDay[key] = row;
        } else {
          final existingTime = latestPerDay[key]!['time_stored'].toString();
          if (timeStored.compareTo(existingTime) > 0) {
            latestPerDay[key] = row;
          }
        }
      }

      final Map<String, int> counts = {};
      final Map<String, int> groupedCounts = {};

      for (var row in latestPerDay.values) {
        final String diagnosis = row['diagnosis_inf'] ?? 'Other';
        counts[diagnosis] = (counts[diagnosis] ?? 0) + 1;
      }

      for (var entry in counts.entries) {
        final diagnosisKey = entry.key.trim();
        bool isMainDiagnosis = false;
        
        if (diagnosisKey.toLowerCase().contains('gonorrhea')) {
          groupedCounts['Gonorrhea'] = (groupedCounts['Gonorrhea'] ?? 0) + entry.value;
          isMainDiagnosis = true;
        } else if (diagnosisKey.toLowerCase().contains('ngi') || 
                   diagnosisKey.toLowerCase().contains('ngu') ||
                   diagnosisKey.toLowerCase().contains('non-gonococcal')) {
          groupedCounts['Non-Gonococcal Infection'] = (groupedCounts['Non-Gonococcal Infection'] ?? 0) + entry.value;
          isMainDiagnosis = true;
        } else if (diagnosisKey.toLowerCase().contains('bacterial vaginitis') || 
                   diagnosisKey.toLowerCase().contains('bacterial vaginosis') ||
                   diagnosisKey.toLowerCase().contains('bv')) {
          groupedCounts['Bacterial Vaginosis'] = (groupedCounts['Bacterial Vaginosis'] ?? 0) + entry.value;
          isMainDiagnosis = true;
        } else if (diagnosisKey.toLowerCase() == 'hiv') {
          groupedCounts['HIV'] = (groupedCounts['HIV'] ?? 0) + entry.value;
          isMainDiagnosis = true;
        }
        
        if (!isMainDiagnosis) {
          groupedCounts['Others'] = (groupedCounts['Others'] ?? 0) + entry.value;
        }
      }

      // Reorder to put "Others" at the end
      final Map<String, int> orderedCounts = {};
      final mainCategories = ['Gonorrhea', 'Non-Gonococcal Infection', 'Bacterial Vaginosis', 'HIV'];
      
      for (var category in mainCategories) {
        if (groupedCounts.containsKey(category)) {
          orderedCounts[category] = groupedCounts[category]!;
        }
      }
      
      if (groupedCounts.containsKey('Others')) {
        orderedCounts['Others'] = groupedCounts['Others']!;
      }

      setState(() {
        diagnosisCounts = orderedCounts;
      });
      setState(() {
        diagnosisCounts = groupedCounts;
      });
    } catch (e) {
      print('fetchQuarterlyDiagnosisCounts error: $e');
    }
  }

  String _titleCase(String input) {
    if (input.isEmpty) return input;
    final parts = input.split(RegExp(r'\s+'));
    return parts.map((p) {
      if (p.isEmpty) return p;
      final lower = p.toLowerCase();
      return lower[0].toUpperCase() + (lower.length > 1 ? lower.substring(1) : '');
    }).join(' ');
  }

  Widget buildLineChart() {
    return RepaintBoundary(
      key: lineChartKey,
      child: Container(
        height: 300,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(color: Color(0x11000000), blurRadius: 6, offset: Offset(2, 2)),
          ],
        ),
        child: SfCartesianChart(
          title: ChartTitle(text: 'Quarterly Patient Recorded ($selectedYear)'),
          primaryXAxis: CategoryAxis(),
          primaryYAxis: NumericAxis(minimum: 0, interval: 5),
         tooltipBehavior: TooltipBehavior(
  enable: true,
  format: 'point.x: point.y cases',
  header: '',  // This removes "Series 0"
  color: Colors.white,
  textStyle: TextStyle(color: Colors.black),
),
          series: <LineSeries<ChartData, String>>[
            LineSeries<ChartData, String>(
              dataSource: List.generate(
                4,
                (i) => ChartData('Q${i + 1}', quarterlyCounts[i].toDouble()),
              ),
              xValueMapper: (ChartData data, _) => data.x,
              yValueMapper: (ChartData data, _) => data.y,
              color: Colors.green,
              markerSettings: const MarkerSettings(isVisible: true),
              dataLabelSettings: const DataLabelSettings(isVisible: false),
              enableTooltip: true,
            ),
            LineSeries<ChartData, String>(
              dataSource: List.generate(
                4,
                (i) => ChartData('Q${i + 1}', quarterlyCounts[i].toDouble()),
              ),
              xValueMapper: (ChartData data, _) => data.x,
              yValueMapper: (ChartData data, _) => data.y,
              color: Colors.green,
              markerSettings: const MarkerSettings(isVisible: true),
              dataLabelSettings: const DataLabelSettings(isVisible: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildCityChart() {
    return RepaintBoundary(
      key: cityChartKey,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(color: Color(0x11000000), blurRadius: 6, offset: Offset(2, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quarterly Recorded Patients by Municipality',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: cityLabels.isEmpty
                  ? const Center(child: Text('No data for selected quarter'))
                  : SfCartesianChart(
                      primaryXAxis: CategoryAxis(
                        labelRotation: 0,
                        majorGridLines: const MajorGridLines(width: 0),
                      ),
                      primaryYAxis: NumericAxis(
                        minimum: 0,
                        interval: 1,
                        majorGridLines: const MajorGridLines(width: 1),
                      ),
                      tooltipBehavior: TooltipBehavior(
  enable: true,
  format: 'point.x: point.y cases',
  header: '',  // This removes "Series 0"
  color: Colors.white,
  textStyle: TextStyle(color: Colors.black),
),
                      series: <BarSeries<ChartData, String>>[
                        BarSeries<ChartData, String>(
                          dataSource: List.generate(
                            cityLabels.length,
                            (i) => ChartData(cityLabels[i], cityValues[i].toDouble()),
                          ),
                          xValueMapper: (ChartData data, _) => data.x,
                          yValueMapper: (ChartData data, _) => data.y,
                          color: Colors.deepPurple,
                          dataLabelSettings: const DataLabelSettings(isVisible: false),
                          enableTooltip: true,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBarangayChart() {
    return RepaintBoundary(
      key: barangayChartKey,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(color: Color(0x11000000), blurRadius: 6, offset: Offset(2, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quarterly Recorded Patients by Barangay (San Pablo City)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: barangayLabels.isEmpty
                  ? const Center(child: Text('No data for selected quarter'))
                  : SfCartesianChart(
                      primaryXAxis: CategoryAxis(
                        labelRotation: 0,
                        majorGridLines: const MajorGridLines(width: 0),
                      ),
                      primaryYAxis: NumericAxis(
                        minimum: 0,
                        interval: 1,
                        majorGridLines: const MajorGridLines(width: 1),
                      ),
                     tooltipBehavior: TooltipBehavior(
  enable: true,
  format: 'point.x: point.y cases',
  header: '',  // This removes "Series 0"
  color: Colors.white,
  textStyle: TextStyle(color: Colors.black),
),
                      series: <BarSeries<ChartData, String>>[
                        BarSeries<ChartData, String>(
                          dataSource: List.generate(
                            barangayLabels.length,
                            (i) => ChartData(barangayLabels[i], barangayValues[i].toDouble()),
                          ),
                          xValueMapper: (ChartData data, _) => data.x,
                          yValueMapper: (ChartData data, _) => data.y,
                          color: Colors.teal,
                          dataLabelSettings: const DataLabelSettings(isVisible: false),
                          enableTooltip: true,
                        ),
                       
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildDiagnosisPieChart() {
    return RepaintBoundary(
      key: diagnosisChartKey,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(color: Color(0x11000000), blurRadius: 6, offset: Offset(2, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quarterly Diagnosis Distribution',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: diagnosisCounts.isEmpty
                  ? const Center(child: Text('No data for selected quarter'))
                  : SfCircularChart(
                      legend: Legend(isVisible: true, position: LegendPosition.right),
                      tooltipBehavior: TooltipBehavior(
  enable: true,
  format: 'point.x',
  builder: (dynamic data, dynamic point, dynamic series, int pointIndex, int seriesIndex) {
    final total = diagnosisCounts.values.fold(0, (sum, val) => sum + val);
    final value = diagnosisCounts.entries.elementAt(pointIndex).value;
    final percentage = ((value / total) * 100).toStringAsFixed(2);
    return Container(
    padding: EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: Colors.grey.shade300),
    ),
    child: Text(
      '${diagnosisCounts.entries.elementAt(pointIndex).key}\n$percentage% ($value)',
      style: TextStyle(color: Colors.black),
    ),
  );
},
),
                      series: <PieSeries<ChartData, String>>[
                        PieSeries<ChartData, String>(
                          dataSource: diagnosisCounts.entries
                              .map((e) => ChartData(e.key, e.value.toDouble()))
                              .toList(),
                          xValueMapper: (ChartData data, _) => data.x,
                          yValueMapper: (ChartData data, _) => data.y,
                          dataLabelSettings: const DataLabelSettings(isVisible: false),
                          enableTooltip: true,
                          dataLabelMapper: (ChartData data, _) {
                            final total = diagnosisCounts.values.fold(0, (sum, val) => sum + val);
                            final percentage = ((data.y / total) * 100).toStringAsFixed(1);
                            return '$percentage% (${data.y.toInt()})';
                          },
                        ),
                        
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> exportToPDF() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      Future<Uint8List?> capture(GlobalKey key) async {
        try {
          if (key.currentContext == null) return null;
          
          await Future.delayed(const Duration(milliseconds: 100));
          
          RenderRepaintBoundary boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;

          final image = await boundary.toImage(pixelRatio: 2.0);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          return data?.buffer.asUint8List();
        } catch (e) {
          print("Capture error: $e");
          return null;
        }
      }

      await Future.delayed(const Duration(milliseconds: 100));

      final lineChart = await capture(lineChartKey);
      final cityChart = await capture(cityChartKey);
      final barangayChart = await capture(barangayChartKey);
      final diagnosisChart = await capture(diagnosisChartKey);

      final result = await PDFGeneratorReport.generateQuarterlyReport(
        quarter: selectedQuarter,
        year: selectedYear,
        lineChartImage: lineChart,
        cityChartImage: cityChart,
        barangayChartImage: barangayChart,
        diagnosisChartImage: diagnosisChart,
      );

      Navigator.pop(context);
      
      if (result == true) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Success'),
            content: const Text('PDF exported successfully!'),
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
      print("PDF Export error: $e");
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: Text('Error exporting PDF: ${e.toString()}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            )
            ],
        ),
      );
    }
  }

  Widget _buildPeriodButton(String period) {
    final isSelected = selectedPeriod == period;
    return InkWell(
      onTap: () {
        if (period == 'Monthly') {
          if (selectedPeriod != 'Monthly') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const MonthlyReportPage()),
            );
          }
        } else if (period == 'Quarterly') {
          if (selectedPeriod != 'Quarterly') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const QuarterlyReportPage()),
            );
          }
        } else if (period == 'Annually') {
          if (selectedPeriod != 'Annually') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AnnuallyReportPage()),
            );
          }
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Text(
          period,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? Colors.blue : Colors.grey[600],
          ),
        ),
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
                            isActive: true,
                            onPressed: () {},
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
                            onPressed: () {
                              Navigator.pop(context);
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
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Updated title section - removed back button
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Reports',
                                      style: TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2D3748),
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Analyze patient record case, identify the case and count using charts.',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Color(0xFF718096),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: exportToPDF,
                                icon: const Icon(Icons.picture_as_pdf),
                                label: const Text('Export PDF'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFB60825),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Period selector buttons
                          Row(
                            children: [
                              _buildPeriodButton('Monthly'),
                              _buildPeriodButton('Quarterly'),
                              _buildPeriodButton('Annually'),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<int>(
                                  value: selectedQuarter,
                                  decoration: const InputDecoration(
                                    labelText: 'Select Quarter',
                                    border: OutlineInputBorder(),
                                  ),
                                  items: List.generate(4, (i) {
                                    return DropdownMenuItem(
                                      value: i + 1,
                                      child: Text('Q${i + 1}'),
                                    );
                                  }),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => selectedQuarter = value);
                                      loadQuarterlyData();
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: DropdownButtonFormField<int>(
                                  value: selectedYear,
                                  decoration: const InputDecoration(
                                    labelText: 'Select Year',
                                    border: OutlineInputBorder(),
                                  ),
                                    items: List.generate(3, (i) {
                                      final year = DateTime.now().year - i;
                                      return DropdownMenuItem(
                                        value: year,
                                        child: Text(year.toString()),
                                      );
                                    }),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => selectedYear = value);
                                      loadQuarterlyData();
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          buildLineChart(),
                          const SizedBox(height: 24),
                          buildCityChart(),
                          const SizedBox(height: 24),
                          buildBarangayChart(),
                          const SizedBox(height: 24),
                          buildDiagnosisPieChart(),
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

class ChartData {
  ChartData(this.x, this.y);
  final String x;
  final double y;
}