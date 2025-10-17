import 'package:flutter/material.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';

class AdminChatListScreen extends StatefulWidget {
  final String adminEmail;

  const AdminChatListScreen({super.key, required this.adminEmail});

  @override
  State<AdminChatListScreen> createState() => _AdminChatListScreenState();
}

class _AdminChatListScreenState extends State<AdminChatListScreen> {
  List<Map<String, dynamic>> conversations = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    try {
      final data = await ChatService.getAllConversations();
      setState(() {
        conversations = data;
        isLoading = false;
      });
    } catch (e) {
      print("❌ Lỗi khi tải hội thoại: $e");
      setState(() => isLoading = false);
    }
  }

  /// 🧩 Hàm định dạng ngày an toàn
  String safeDate(dynamic date) {
    if (date == null) return '';
    final str = date.toString();
    // Nếu là dạng ISO (ví dụ: 2025-10-17T05:25:33Z)
    if (str.contains('T')) {
      try {
        return DateTime.parse(str).toLocal().toString().split(' ')[0];
      } catch (_) {
        return str.length >= 10 ? str.substring(0, 10) : str;
      }
    }
    // Nếu chỉ là chuỗi ngày ngắn
    return str.length >= 10 ? str.substring(0, 10) : str;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("📋 Danh sách hội thoại"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadConversations,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : conversations.isEmpty
          ? const Center(child: Text("Chưa có hội thoại nào"))
          : ListView.builder(
        itemCount: conversations.length,
        itemBuilder: (context, index) {
          final c = conversations[index];
          return ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(c['senderName'] ?? 'Người dùng ẩn danh'),
            subtitle: Text(c['LastMessage'] ?? "Chưa có tin nhắn"),
            trailing: Text(
              safeDate(c['LastTime']),
              style: const TextStyle(color: Colors.grey),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    senderEmail: widget.adminEmail,
                    receiverEmail: c['senderName'],
                    receiverId: c['senderId'],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
