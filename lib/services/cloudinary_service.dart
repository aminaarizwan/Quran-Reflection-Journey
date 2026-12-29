import 'dart:convert';
import 'dart:typed_data';
import 'package:cross_file/cross_file.dart';
import 'package:http/http.dart' as http;

class CloudinaryService {
  // Your exact Cloudinary Cloud Name
  static const String _cloudName = 'vstn2fyy';

  // Ensure this matches your Unsigned Upload Preset name in Cloudinary Settings -> Upload
  static const String _uploadPreset = 'qrj_unsigned';

  /// Uploads an image (reflection notes, whiteboard, or attendance sheet photo) to Cloudinary
  static Future<String> uploadImageBytes({
    required Uint8List bytes,
    required String fileName,
    required String folderName,
  }) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = 'quran_reflection_journey/$folderName'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: fileName.isEmpty ? 'upload.jpg' : fileName,
        ),
      );

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();

    if (streamedResponse.statusCode >= 200 &&
        streamedResponse.statusCode < 300) {
      final jsonMap = jsonDecode(responseBody) as Map<String, dynamic>;
      final secureUrl = (jsonMap['secure_url'] ?? '').toString();
      if (secureUrl.isEmpty) {
        throw Exception('Cloudinary returned empty secure_url.');
      }
      return secureUrl;
    } else {
      throw Exception(
        'Cloudinary upload failed (${streamedResponse.statusCode}): $responseBody',
      );
    }
  }

  /// Uploads an Excel (.xlsx) report file to Cloudinary (used by facilitator_report_screen.dart)
  static Future<String?> uploadExcelFile({
    required XFile file,
    required String folderName,
  }) async {
    try {
      final bytes = await file.readAsBytes();
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/raw/upload',
      );

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..fields['folder'] = 'quran_reflection_journey/$folderName'
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: file.name.isEmpty ? 'report.xlsx' : file.name,
          ),
        );

      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode >= 200 &&
          streamedResponse.statusCode < 300) {
        final jsonMap = jsonDecode(responseBody) as Map<String, dynamic>;
        return (jsonMap['secure_url'] ?? '').toString();
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}