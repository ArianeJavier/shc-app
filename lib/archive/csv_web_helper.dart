import 'dart:html' as html;
import 'dart:convert';

Future<void> downloadCsvWeb(String filename, String csv) async {
  print('Creating blob for download');
  
  final bytes = utf8.encode(csv);
  final blob = html.Blob([bytes], 'text/csv;charset=utf-8');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', filename)
    ..style.display = 'none';
  
  html.document.body?.append(anchor);
  anchor.click();
  
  // Clean up after a delay
  Future.delayed(const Duration(milliseconds: 100), () {
    anchor.remove();
    html.Url.revokeObjectUrl(url);
  });
  
  print('CSV downloaded successfully: $filename');
}