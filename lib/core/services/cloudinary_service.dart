import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants/app_config.dart';
import '../errors/app_exception.dart';

/// Uploads a file to Cloudinary using an unsigned upload preset - no backend
/// required. See core/constants/app_config.dart for the caveats on this
/// approach (it can't enforce per-user authorization at the storage layer;
/// only coarse restrictions configured on the preset itself).
class CloudinaryService {
  const CloudinaryService();

  /// Returns the public, permanent HTTPS URL of the uploaded file.
  Future<String> uploadFile(File file) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/auto/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConfig.cloudinaryUploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw const AppException('File upload failed. Please try again.');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return body['secure_url'] as String;
  }
}
