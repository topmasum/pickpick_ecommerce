import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

/// Uploads product images to Cloudinary with an UNSIGNED upload preset.
/// Works on Android and Flutter web (uses bytes, not file paths).
///
/// Never put the Cloudinary API secret in the app. Unsigned uploads need only
/// the cloud name and preset name. Lock the preset down in the Cloudinary
/// console (see README).
class CloudinaryService {
  static const cloudName = 'vqqr2ewu';
  static const uploadPreset = 'pickpick';

  Future<String> uploadImage(XFile file) async {
    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
    final bytes = await file.readAsBytes();

    final req = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: file.name));

    final res = await http.Response.fromStream(await req.send());
    if (res.statusCode != 200) {
      throw Exception('Image upload failed (${res.statusCode}): ${res.body}');
    }
    return (jsonDecode(res.body) as Map<String, dynamic>)['secure_url'] as String;
  }

  Future<List<String>> uploadMany(List<XFile> files) async {
    final urls = <String>[];
    for (final f in files) {
      urls.add(await uploadImage(f));
    }
    return urls;
  }

  /// Smaller image for lists/cards: inserts a Cloudinary transformation into the URL.
  static String thumb(String url, {int width = 400}) =>
      url.replaceFirst('/upload/', '/upload/w_$width,c_limit,q_auto,f_auto/');
}