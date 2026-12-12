import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_check_mobile/models/stock_models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class ApiService {
  // ใน Android Emulator: 10.0.2.2 จะชี้ไปยัง localhost ของโน้ตบุ๊ค Windows แม่
  static const String baseUrl = 'http://10.0.2.2:3000/api';
  static const Duration _timeout = Duration(seconds: 10);

  static const String _tokenKey = 'jwt_token';
  static const String _usernameKey = 'username';
  static const String _roleKey = 'role';

  Future<UserSession?> getSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) return null;

    return UserSession(
      token: token,
      username: prefs.getString(_usernameKey) ?? 'user',
      role: prefs.getString(_roleKey) ?? 'staff',
    );
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_roleKey);
  }

  Future<Map<String, String>> _authHeaders() async {
    final session = await getSavedSession();
    if (session == null) {
      throw const ApiException('กรุณาเข้าสู่ระบบก่อนใช้งาน', statusCode: 401);
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${session.token}',
    };
  }

  dynamic _decodeBody(http.Response response) {
    final text = utf8.decode(response.bodyBytes);
    if (text.isEmpty) return null;
    return jsonDecode(text);
  }

  Never _throwHttpError(http.Response response) {
    try {
      final data = _decodeBody(response);
      if (data is Map<String, dynamic> && data['error'] != null) {
        throw ApiException(
          data['error'].toString(),
          statusCode: response.statusCode,
        );
      }
    } on ApiException {
      rethrow;
    } catch (_) {}

    throw ApiException(
      'เกิดข้อผิดพลาดจากเซิร์ฟเวอร์ (HTTP ${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  Future<http.Response> _send(Future<http.Response> Function() requestFn) async {
    try {
      return await requestFn().timeout(_timeout);
    } on SocketException {
      throw const ApiException(
        'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาเช็กว่าเปิด npm run dev ที่ stock-in-out-web แล้ว',
      );
    } on TimeoutException {
      throw const ApiException('เซิร์ฟเวอร์ตอบกลับช้าเกินกำหนด (Timeout)');
    } on http.ClientException {
      throw const ApiException('เกิดปัญหาการเชื่อมต่อเครือข่ายไปยังเซิร์ฟเวอร์');
    }
  }

  // 1. POST /api/auth/login — เข้าสู่ระบบและบันทึก JWT Token ลงเครื่อง
  Future<UserSession> login({
    required String username,
    required String password,
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username.trim(),
          'password': password,
        }),
      ),
    );

    if (response.statusCode != 200) {
      _throwHttpError(response);
    }

    final data = _decodeBody(response) as Map<String, dynamic>;
    final token = (data['token'] ?? '').toString();
    final user = (data['user'] as Map<String, dynamic>?) ?? {};
    final savedUsername = (user['username'] ?? username.trim()).toString();
    final savedRole = (user['role'] ?? 'staff').toString();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_usernameKey, savedUsername);
    await prefs.setString(_roleKey, savedRole);

    return UserSession(
      token: token,
      username: savedUsername,
      role: savedRole,
    );
  }

  // 2. GET /api/products — ดึงรายการสินค้า (รองรับค้นหาและกรองของใกล้หมด)
  Future<List<Product>> getProducts({
    String search = '',
    bool lowStockOnly = false,
  }) async {
    final headers = await _authHeaders();
    final params = <String, String>{};

    if (search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (lowStockOnly) {
      params['lowStock'] = 'true';
    }

    var uri = Uri.parse('$baseUrl/products');
    if (params.isNotEmpty) {
      uri = uri.replace(queryParameters: params);
    }

    final response = await _send(() => http.get(uri, headers: headers));
    if (response.statusCode != 200) {
      _throwHttpError(response);
    }

    final list = _decodeBody(response) as List<dynamic>;
    return list
        .map((item) => Product.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // 3. POST /api/movements — บันทึกรับเข้า (IN) หรือ เบิกออก (OUT)
  Future<String> createMovement({
    required int productId,
    required String movementType,
    required int quantity,
    String note = '',
  }) async {
    final headers = await _authHeaders();
    final response = await _send(
      () => http.post(
        Uri.parse('$baseUrl/movements'),
        headers: headers,
        body: jsonEncode({
          'product_id': productId,
          'movement_type': movementType,
          'quantity': quantity,
          'note': note.trim(),
        }),
      ),
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      _throwHttpError(response);
    }

    final data = _decodeBody(response) as Map<String, dynamic>;
    return (data['message'] ?? 'บันทึกรายการสำเร็จ').toString();
  }

  // 4. GET /api/movements — ดึงประวัติความเคลื่อนไหว 50 รายการล่าสุด
  Future<List<StockMovement>> getMovements({int? productId}) async {
    final headers = await _authHeaders();
    var uri = Uri.parse('$baseUrl/movements');
    if (productId != null) {
      uri = uri.replace(queryParameters: {'product_id': productId.toString()});
    }

    final response = await _send(() => http.get(uri, headers: headers));
    if (response.statusCode != 200) {
      _throwHttpError(response);
    }

    final list = _decodeBody(response) as List<dynamic>;
    return list
        .map((item) => StockMovement.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}