import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signalr_core/signalr_core.dart';
import '../models/message.dart';

/// 💬 ChatService hỗ trợ cả REST API và SignalR real-time
class ChatService {
  static const String baseUrl = "http://10.0.2.2:5172/api/message";
  static const String hubUrl = "http://10.0.2.2:5172/chathub";

  static HubConnection? _hubConnection;

  /// 🧩 Kết nối đến SignalR Hub
  static Future<void> connectToHub(
      Function(String sender, String receiver, String message) onMessageReceived,
      ) async {
    if (_hubConnection != null &&
        _hubConnection!.state == HubConnectionState.connected) {
      print("⚙️ SignalR đã kết nối rồi!");
      return;
    }

    print("🔌 Đang kết nối tới SignalR Hub...");

    // 🔐 Lấy JWT token từ SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    // ⚙️ Kết nối tới SignalR và gửi kèm token
    _hubConnection = HubConnectionBuilder()
        .withUrl(
      hubUrl,
      HttpConnectionOptions(
        accessTokenFactory: () async => token, // ✅ gửi token JWT cho server
        transport: HttpTransportType.webSockets,
        skipNegotiation: true, // ✅ cần cho Android Emulator
      ),
    )
        .withAutomaticReconnect()
        .build();

    // 📨 Lắng nghe sự kiện nhận tin nhắn
    _hubConnection!.on("ReceiveMessage", (args) {
      final sender = args?[0]?.toString() ?? "";
      final receiver = args?[1]?.toString() ?? "";
      final message = args?[2]?.toString() ?? "";
      print("💬 Real-time: $sender → $receiver : $message");
      onMessageReceived(sender, receiver, message);
    });

    // 🔁 Tự động reconnect khi bị ngắt
    _hubConnection!.onclose((error) async {
      print("⚠️ Mất kết nối SignalR: $error");
      await Future.delayed(const Duration(seconds: 3));
      await connectToHub(onMessageReceived);
    });

    try {
      await _hubConnection!.start();
      print("✅ Kết nối SignalR thành công với token JWT!");
    } catch (e) {
      print("❌ Lỗi khi kết nối SignalR: $e");
    }
  }


  /// 🧩 Ngắt kết nối khỏi SignalR Hub
  static Future<void> disconnectHub() async {
    if (_hubConnection != null &&
        _hubConnection!.state == HubConnectionState.connected) {
      await _hubConnection!.stop();
      print("🔌 Đã ngắt kết nối SignalR");
    }
  }

  /// 🚀 Gửi tin nhắn bằng SignalR real-time
  static Future<void> sendMessageRealtime(
      String senderEmail, String receiverEmail, String content) async {
    if (_hubConnection == null ||
        _hubConnection!.state != HubConnectionState.connected) {
      print("⚠️ SignalR chưa được kết nối — đang thử kết nối lại...");
      await connectToHub((_, __, ___) {}); // kết nối lại nếu cần
    }

    try {
      await _hubConnection!.invoke("SendMessage",
          args: [senderEmail, receiverEmail, content]);
      print("📤 Đã gửi tin real-time: $content");
    } catch (e) {
      print("❌ Lỗi gửi tin SignalR: $e");
    }
  }

  /// 📨 Gửi tin nhắn qua REST API (để lưu DB)
  static Future<void> sendMessageApi(int receiverId, String content) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final res = await http.post(
      Uri.parse("$baseUrl/send"),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        "receiverId": receiverId,
        "content": content,
      }),
    );

    if (res.statusCode == 200) {
      print("✅ Tin nhắn đã được gửi qua API");
    } else {
      print("❌ Lỗi gửi tin nhắn API: ${res.statusCode}");
      throw Exception("Gửi tin thất bại: ${res.statusCode}");
    }
  }

  /// 📥 Lấy lịch sử chat giữa 2 người
  static Future<List<Message>> getChat(int receiverId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final res = await http.get(
      Uri.parse("$baseUrl/chat/$receiverId"),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((e) => Message.fromJson(e)).toList();
    } else {
      print("❌ Lỗi tải tin nhắn: ${res.statusCode}");
      throw Exception("Lỗi tải tin nhắn: ${res.statusCode}");
    }
  }

  /// 👑 Lấy danh sách hội thoại (chỉ Admin)
  static Future<List<Map<String, dynamic>>> getAllConversations() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final res = await http.get(
      Uri.parse("$baseUrl/conversations"),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);

      // Xử lý tránh null, format gọn
      return data.map((e) {
        final map = Map<String, dynamic>.from(e);
        map['LastTime'] ??= '';
        map['LastMessage'] ??= '';
        map['senderName'] ??= 'Người dùng ẩn danh';
        return map;
      }).toList();
    } else {
      print("❌ Lỗi tải hội thoại: ${res.statusCode}");
      throw Exception("Lỗi tải hội thoại: ${res.statusCode}");
    }
  }
}
