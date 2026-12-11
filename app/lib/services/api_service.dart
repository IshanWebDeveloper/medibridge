import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TranslateException implements Exception {
  TranslateException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiService {
  final _dio = Dio(
    BaseOptions(
      baseUrl: 'https://medibridge-proxy.vercel.app',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );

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
      throw TranslateException("The AI service didn't respond");
    }
  }
}
