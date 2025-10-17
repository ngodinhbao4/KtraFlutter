import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/pet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jwt_decoder/jwt_decoder.dart'; // ✅ Thêm dòng này

class ApiService {
  // ⚙️ API endpoints (đổi cổng nếu ASP.NET của bạn khác)
  static const String baseUrl = "http://10.0.2.2:5172/api/pets";
  static const String uploadUrl = "http://10.0.2.2:5172/api/upload/image";
  static const String userUrl = "http://10.0.2.2:5172/api/auth";
  static const String userBaseUrl = "http://10.0.2.2:5172/api/user"; // ✅ thêm dòng này

  // 🧍‍♂️ Đăng ký
  static Future<bool> register(String name, String email, String password) async {
    final res = await http.post(
      Uri.parse("$userUrl/register"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "fullName": name,
        "email": email,
        "password": password,
      }),
    );
    return res.statusCode == 200;
  }

  // 🔐 Đăng nhập
  static Future<String?> login(String email, String password) async {
    final res = await http.post(
      Uri.parse("$userUrl/login"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"email": email, "password": password}),
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final prefs = await SharedPreferences.getInstance();

      // ✅ Lưu token
      final token = data['token'];
      await prefs.setString('token', token);

      // ✅ Giải mã token để lấy role
      final decoded = JwtDecoder.decode(token);
      print('🔍 Token decoded: $decoded');

      // Đọc role theo key chuẩn của ASP.NET
      final role = decoded["http://schemas.microsoft.com/ws/2008/06/identity/claims/role"] ?? "user";
      await prefs.setString('role', role.toString());

      print("✅ Vai trò lưu: $role");
      return token;
    } else {
      print("❌ Đăng nhập thất bại: ${res.statusCode}");
      return null;
    }
  }

  // 🔒 Lấy headers có JWT token
  static Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    print('🔑 JWT gửi lên: $token'); // 👈 log để debug
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // 🖼️ Upload ảnh lên server ASP.NET Core
  static Future<String?> uploadImage(File file) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    var request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    var response = await request.send();
    if (response.statusCode == 200) {
      final resStr = await response.stream.bytesToString();
      final data = json.decode(resStr);
      return data['imageUrl']; // ✅ URL ảnh từ server
    } else {
      print("❌ Upload thất bại: ${response.statusCode}");
      return null;
    }
  }

  // 📥 Lấy danh sách thú cưng của user đăng nhập
  static Future<List<Pet>> getPets() async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse(baseUrl), headers: headers);

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((e) => Pet.fromJson(e)).toList();
    } else if (response.statusCode == 401) {
      throw Exception('❌ Token hết hạn hoặc không hợp lệ');
    } else {
      throw Exception('❌ Lỗi tải dữ liệu: ${response.statusCode}');
    }
  }

  // 📋 Lấy tất cả thú cưng (chỉ dành cho Admin)
  static Future<List<Pet>> getAllPets() async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse("$baseUrl/all"), headers: headers);

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((e) => Pet.fromJson(e)).toList();
    } else if (response.statusCode == 403) {
      throw Exception('🚫 Bạn không có quyền truy cập (chỉ Admin)');
    } else {
      throw Exception('❌ Lỗi tải dữ liệu: ${response.statusCode}');
    }
  }

  // ➕ Thêm thú cưng mới
  static Future<bool> addPet(Pet pet) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: headers,
      body: json.encode({
        "name": pet.name,
        "type": pet.type,
        "age": pet.age,
        "description": pet.description,
        "imageUrl": pet.imageUrl,
      }),
    );
    return response.statusCode == 200;
  }

  // ✏️ Cập nhật thú cưng
  static Future<bool> updatePet(Pet pet) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse("$baseUrl/${pet.petId}"),
      headers: headers,
      body: json.encode({
        "name": pet.name,
        "type": pet.type,
        "age": pet.age,
        "description": pet.description,
        "imageUrl": pet.imageUrl,
      }),
    );
    return response.statusCode == 200;
  }

  // ❌ Xóa thú cưng
  static Future<bool> deletePet(int id) async {
    final headers = await _getHeaders();
    final response = await http.delete(Uri.parse("$baseUrl/$id"), headers: headers);
    return response.statusCode == 200;
  }

  // 🚪 Đăng xuất
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('role');
  }

  // 🧾 Lấy vai trò hiện tại (Admin / User)
  static Future<String> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null || token.isEmpty) return 'user';

    try {
      final decoded = JwtDecoder.decode(token);
      final role = decoded["http://schemas.microsoft.com/ws/2008/06/identity/claims/role"];
      print("👑 Role từ token: $role");
      return role?.toString() ?? 'user';
    } catch (e) {
      print("❌ Lỗi decode JWT: $e");
      return 'user';
    }
  }

  // 🧾 Kiểm tra token hiện tại (để debug nhanh)
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // 📊 Lấy thống kê từ server (chỉ admin)
  static Future<Map<String, dynamic>> getStats() async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse("$baseUrl/stats"), headers: headers);

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception("❌ Lỗi tải thống kê: ${response.statusCode}");
    }
  }

  // 📌 Lấy thông tin người dùng đang đăng nhập
  static Future<Map<String, dynamic>> getProfile() async {
    final response = await http.get(
      Uri.parse('$userBaseUrl/profile'), // ✅ đúng endpoint
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      print("❌ Lỗi tải thông tin: ${response.statusCode} - ${response.body}");
      throw Exception("Không thể tải thông tin tài khoản");
    }
  }

// ✏️ Cập nhật thông tin tài khoản
  static Future<void> updateProfile(String fullName, String email) async {
    final response = await http.put(
      Uri.parse('$userBaseUrl/update'), // ✅ đúng endpoint
      headers: await _getHeaders(),
      body: jsonEncode({"fullName": fullName, "email": email}),
    );

    if (response.statusCode != 200) {
      print("❌ Lỗi cập nhật: ${response.statusCode} - ${response.body}");
      throw Exception("Không thể cập nhật thông tin");
    }
  }
}
