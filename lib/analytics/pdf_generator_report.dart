import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:typed_data';
import 'dart:io' show File, Platform, Directory;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';

class PDFGeneratorReport {
  // Load custom fonts once and reuse
  static Future<pw.Font> _loadFont() async {
    return pw.Font.ttf(
      await rootBundle.load('assets/font/Roboto-Regular.ttf'),
    );
  }

  static Future<pw.Font> _loadBoldFont() async {
    return pw.Font.ttf(
      await rootBundle.load('assets/font/Roboto-Bold.ttf'),
    );
  }

  /// Get the Downloads directory path
  static Future<String> _getDownloadsPath() async {
    if (Platform.isWindows) {
      // Use USERPROFILE environment variable
      final userProfile = Platform.environment['USERPROFILE'];
      if (userProfile != null) {
        final downloadsPath = '$userProfile\\Downloads';
        final directory = Directory(downloadsPath);
        
        // Check if Downloads folder exists
        if (await directory.exists()) {
          return downloadsPath;
        }
      }
      // Fallback to Documents if Downloads doesn't exist
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    } else if (Platform.isMacOS) {
      final user = Platform.environment['USER'];
      if (user != null) {
        return '/Users/$user/Downloads';
      }
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    } else if (Platform.isLinux) {
      final home = Platform.environment['HOME'];
      if (home != null) {
        return '$home/Downloads';
      }
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    } else {
      // For mobile platforms
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    }
  }

  /// Generate Monthly Report PDF
  static Future<bool> generateMonthlyReport({
    required String month,
    required int year,
    required Uint8List? lineChartImage,
    required Uint8List? cityChartImage,
    required Uint8List? barangayChartImage,
    required Uint8List? diagnosisChartImage,
  }) async {
    try {
      final pdf = pw.Document();
      final font = await _loadFont();
      final fontBold = await _loadBoldFont();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.symmetric(
  horizontal: 42.5,  // 15mm left/right
  vertical: 56.7,    // 20mm top/bottom
),
          theme: pw.ThemeData.withFont(
            base: font,
            bold: fontBold,
          ),
          build: (context) => [
            _buildHeader(font, fontBold),
            pw.SizedBox(height: 30),
            
            pw.Center(
              child: pw.Text(
                'MONTHLY REPORT',
                style: pw.TextStyle(
                  fontSize: 20,
                  font: fontBold,
                  color: PdfColors.red900,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                '$month $year',
                style: pw.TextStyle(
                  fontSize: 14,
                  font: font,
                  color: PdfColors.grey700,
                ),
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patient Case Trend', fontBold),
                  pw.SizedBox(height: 10),
                  if (lineChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(lineChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patients per Municipality', fontBold),
                  pw.SizedBox(height: 10),
                  if (cityChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(cityChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patients per Barangay (San Pablo City)', fontBold),
                  pw.SizedBox(height: 10),
                  if (barangayChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(barangayChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Cases Recorded', fontBold),
                  pw.SizedBox(height: 10),
                  if (diagnosisChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(diagnosisChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

      if (kIsWeb) {
        final result = await Printing.layoutPdf(
          onLayout: (format) async => pdf.save(),
          name: 'Monthly_Report_${month}_$year.pdf',
        );
        return result;
      } else {
        // Get Downloads path
        final downloadsPath = await _getDownloadsPath();
        
        // Create the file path
        final filePath = '$downloadsPath${Platform.pathSeparator}Monthly_Report_${month}_$year.pdf';
        final file = File(filePath);
        
        // Save the PDF
        await file.writeAsBytes(await pdf.save());
        print('PDF saved to: ${file.path}');
        return true;
      }
    } catch (e) {
      print('Error generating PDF: $e');
      rethrow;
    }
  }

  /// Generate Quarterly Report PDF
  static Future<bool> generateQuarterlyReport({
    required int quarter,
    required int year,
    required Uint8List? lineChartImage,
    required Uint8List? cityChartImage,
    required Uint8List? barangayChartImage,
    required Uint8List? diagnosisChartImage,
  }) async {
    try {
      final pdf = pw.Document();
      final font = await _loadFont();
      final fontBold = await _loadBoldFont();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.symmetric(
  horizontal: 42.5,  // 15mm left/right
  vertical: 56.7,    // 20mm top/bottom
),
          theme: pw.ThemeData.withFont(
            base: font,
            bold: fontBold,
          ),
          build: (context) => [
            _buildHeader(font, fontBold),
            pw.SizedBox(height: 30),
            
            pw.Center(
              child: pw.Text(
                'QUARTERLY REPORT',
                style: pw.TextStyle(
                  fontSize: 20,
                  font: fontBold,
                  color: PdfColors.red900,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                'Q$quarter $year',
                style: pw.TextStyle(
                  fontSize: 14,
                  font: font,
                  color: PdfColors.grey700,
                ),
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patient Case Trend', fontBold),
                  pw.SizedBox(height: 10),
                  if (lineChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(lineChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patients per Municipality', fontBold),
                  pw.SizedBox(height: 10),
                  if (cityChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(cityChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patients per Barangay (San Pablo City)', fontBold),
                  pw.SizedBox(height: 10),
                  if (barangayChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(barangayChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Cases Recorded', fontBold),
                  pw.SizedBox(height: 10),
                  if (diagnosisChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(diagnosisChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

      if (kIsWeb) {
        final result = await Printing.layoutPdf(
          onLayout: (format) async => pdf.save(),
          name: 'Quarterly_Report_Q${quarter}_$year.pdf',
        );
        return result;
      } else {
        final downloadsPath = await _getDownloadsPath();
        final filePath = '$downloadsPath${Platform.pathSeparator}Quarterly_Report_Q${quarter}_$year.pdf';
        final file = File(filePath);
        await file.writeAsBytes(await pdf.save());
        print('PDF saved to: ${file.path}');
        return true;
      }
    } catch (e) {
      print('Error generating PDF: $e');
      rethrow;
    }
  }

  /// Generate Annual Report PDF
  static Future<bool> generateAnnualReport({
    required int year,
    required Uint8List? lineChartImage,
    required Uint8List? cityChartImage,
    required Uint8List? barangayChartImage,
    required Uint8List? diagnosisChartImage,
  }) async {
    try {
      final pdf = pw.Document();
      final font = await _loadFont();
      final fontBold = await _loadBoldFont();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.symmetric(
  horizontal: 42.5,  // 15mm left/right
  vertical: 56.7,    // 20mm top/bottom
),
          theme: pw.ThemeData.withFont(
            base: font,
            bold: fontBold,
          ),
          build: (context) => [
            _buildHeader(font, fontBold),
            pw.SizedBox(height: 30),
            
            pw.Center(
              child: pw.Text(
                'ANNUAL REPORT',
                style: pw.TextStyle(
                  fontSize: 20,
                  font: fontBold,
                  color: PdfColors.red900,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                '$year',
                style: pw.TextStyle(
                  fontSize: 14,
                  font: font,
                  color: PdfColors.grey700,
                ),
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patient Case Trend', fontBold),
                  pw.SizedBox(height: 10),
                  if (lineChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(lineChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patients per Municipality', fontBold),
                  pw.SizedBox(height: 10),
                  if (cityChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(cityChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Patients per Barangay (San Pablo City)', fontBold),
                  pw.SizedBox(height: 10),
                  if (barangayChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(barangayChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),

            pw.Container(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Cases Recorded', fontBold),
                  pw.SizedBox(height: 10),
                  if (diagnosisChartImage != null)
                    pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(diagnosisChartImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

      if (kIsWeb) {
        final result = await Printing.layoutPdf(
          onLayout: (format) async => pdf.save(),
          name: 'Annual_Report_$year.pdf',
        );
        return result;
      } else {
        final downloadsPath = await _getDownloadsPath();
        final filePath = '$downloadsPath${Platform.pathSeparator}Annual_Report_$year.pdf';
        final file = File(filePath);
        await file.writeAsBytes(await pdf.save());
        print('PDF saved to: ${file.path}');
        return true;
      }
    } catch (e) {
      print('Error generating PDF: $e');
      rethrow;
    }
  }

  /// Build Header Section
  static pw.Widget _buildHeader(pw.Font font, pw.Font fontBold) {
    return pw.Column(
      children: [
        pw.Text(
          'SAN PABLO SOCIAL HYGIENE CLINIC',
          style: pw.TextStyle(
            fontSize: 24,
            font: fontBold,
            color: PdfColors.red900,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Brgy. San Jose, San Pablo City Laguna',
          style: pw.TextStyle(
            fontSize: 12,
            font: font,
            color: PdfColors.grey700,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'spsocialhygieneclinic@gmail.com',
          style: pw.TextStyle(
            fontSize: 12,
            font: font,
            color: PdfColors.grey700,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'City Health Office Extension',
          style: pw.TextStyle(
            fontSize: 12,
            font: font,
            color: PdfColors.grey700,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 15),
        pw.Divider(thickness: 2, color: PdfColors.red900),
      ],
    );
  }

  /// Build Section Title
  static pw.Widget _buildSectionTitle(String title, pw.Font fontBold) {
    return pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 16,
        font: fontBold,
        color: PdfColors.red900,
      ),
    );
  }
}