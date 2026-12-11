import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// The error the screen shows when a translation fails. The provider catches
/// this, so it never needs to import Dio.
class TranslateException implements Exception {
  TranslateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The only code that calls the proxy. The Gemini key stays on the server;
/// the app sends the user's Firebase ID token so only logged-in users can
/// use it.
class ApiService {
  final _dio = Dio(
    BaseOptions(
      baseUrl: 'https://medibridge-proxy.vercel.app',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );

  /// Sends the photo to POST /api/translate and returns the plan as a map:
  /// summary, medicines[], watchFor[], questions[].
  Future<Map<String, dynamic>> translate(String photoPath) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw TranslateException('Log in again to translate');
    }

    final form = FormData.fromMap({
      'type': 'photo',
      'file': await MultipartFile.fromFile(
        photoPath,
        contentType: DioMediaType('image', 'jpeg'),
      ),
    });

    try {
      final response = await _dio.post(
        '/api/translate',
        data: form,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final data = response.data;
      // Check the answer has the parts the screen needs (an invalid response
      // is treated like a failed read).
      if (data is! Map<String, dynamic> ||
          data['summary'] is! String ||
          data['medicines'] is! List) {
        throw TranslateException("Couldn't read this photo");
      }
      return data;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 500 || code == 400) {
        throw TranslateException("Couldn't read this photo");
      }
      if (code == 413) {
        throw TranslateException('The photo is too large');
      }
      // Timeout, no internet, or 401.
      throw TranslateException("The AI service didn't respond");
    }
  }
}
