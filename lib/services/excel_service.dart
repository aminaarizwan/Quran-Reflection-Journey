import 'dart:typed_data';
import 'package:cross_file/cross_file.dart';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:universal_html/html.dart' as html;

class ExcelService {
  /// Downloads an attendance sheet directly as an .xlsx file
  static void downloadAttendanceSheet({
    required String fileName,
    required String room,
    required String date,
    required List rows,
  }) {
    final excel = Excel.createExcel();
    const sheetName = 'Attendance';
    final sheet = excel[sheetName];
    if (excel.getDefaultSheet() != sheetName &&
        excel.getDefaultSheet() != null) {
      excel.delete(excel.getDefaultSheet()!);
    }

    sheet.appendRow([
      TextCellValue('Quran Reflection Journey - Attendance Sheet'),
    ]);
    sheet.appendRow([
      TextCellValue('Room: $room'),
      TextCellValue('Date: $date'),
    ]);
    sheet.appendRow([TextCellValue('')]);
    sheet.appendRow([
      TextCellValue('#'),
      TextCellValue('Attendee Name'),
      TextCellValue('Reg No'),
      TextCellValue('Status'),
    ]);

    for (int i = 0; i < rows.length; i++) {
      final r = Map<String, dynamic>.from(rows[i] as Map);
      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue((r['name'] ?? '').toString()),
        TextCellValue((r['regNo'] ?? 'N/A').toString()),
        TextCellValue((r['status'] ?? 'Present').toString()),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) return;

    final cleanName =
    fileName.endsWith('.xlsx') ? fileName : '$fileName.xlsx';
    _triggerWebDownload(Uint8List.fromList(bytes), cleanName);
  }

  /// Creates/appends a row to an Excel sheet and returns an XFile for Cloudinary upload
  static Future<XFile> appendAndSaveExcel({
    required String fileName,
    required String sheetName,
    required List<String> headers,
    required List<dynamic> rowValues,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel[sheetName];
    if (excel.getDefaultSheet() != sheetName &&
        excel.getDefaultSheet() != null) {
      excel.delete(excel.getDefaultSheet()!);
    }

    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
    sheet.appendRow(
      rowValues.map((val) {
        if (val is int) return IntCellValue(val);
        if (val is double) return DoubleCellValue(val);
        return TextCellValue((val ?? '').toString());
      }).toList(),
    );

    final bytes = excel.encode() ?? <int>[];
    final uint8Bytes = Uint8List.fromList(bytes);
    final cleanName =
    fileName.endsWith('.xlsx') ? fileName : '$fileName.xlsx';

    return XFile.fromData(
      uint8Bytes,
      name: cleanName,
      mimeType:
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  static void _triggerWebDownload(Uint8List bytes, String fileName) {
    if (!kIsWeb) return;
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..click();
    html.Url.revokeObjectUrl(url);
  }
}