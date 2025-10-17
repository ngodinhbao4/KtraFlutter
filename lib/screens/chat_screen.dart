import 'package:flutter/material.dart';
import '../models/message.dart';
import '../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  final String senderEmail; // email của người gửi (user hoặc admin)
  final String receiverEmail; // email người nhận
  final int receiverId; // id người nhận

  const ChatScreen({
    super.key,
    required this.senderEmail,
    required this.receiverEmail,
    required this.receiverId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Message> messages = [];

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  Future<void> _initChat() async {
    // Kết nối SignalR hub (real-time)
    await ChatService.connectToHub((sender, receiver, message) {
      setState(() {
        messages.add(
          Message(
            id: 0,
            senderId: 0,
            receiverId: 0,
            senderEmail: sender,
            receiverEmail: receiver,
            content: message,
            sentAt: DateTime.now(),
          ),
        );
      });
      _scrollToBottom();
    });

    // Load tin nhắn cũ từ API
    await _loadMessages();
  }

  Future<void> _loadMessages() async {
    final data = await ChatService.getChat(widget.receiverId);
    setState(() => messages = data);
    _scrollToBottom();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    await ChatService.sendMessageRealtime(
        widget.senderEmail, widget.receiverEmail, text);
    await ChatService.sendMessageApi(widget.receiverId, text);

    _controller.clear();
    setState(() {
      messages.add(Message(
        id: 0,
        senderId: 0,
        receiverId: widget.receiverId,
        senderEmail: widget.senderEmail,
        receiverEmail: widget.receiverEmail,
        content: text,
        sentAt: DateTime.now(),
      ));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 200), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    ChatService.disconnectHub();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: const [
            Icon(Icons.person, color: Colors.white),
            SizedBox(width: 8),
            Text("Chat với admin"),
          ],
        ),
      ),
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          // 📜 Danh sách tin nhắn
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                final bool isMine = msg.senderEmail == widget.senderEmail;

                return Align(
                  alignment: isMine
                      ? Alignment.centerRight // tin nhắn của mình
                      : Alignment.centerLeft, // tin nhắn người khác
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isMine
                            ? Colors.teal.shade400
                            : Colors.grey.shade300,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(12),
                          topRight: const Radius.circular(12),
                          bottomLeft: isMine
                              ? const Radius.circular(12)
                              : const Radius.circular(0),
                          bottomRight: isMine
                              ? const Radius.circular(0)
                              : const Radius.circular(12),
                        ),
                      ),
                      child: Text(
                        msg.content,
                        style: TextStyle(
                          color: isMine ? Colors.white : Colors.black87,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // 💬 Thanh nhập tin nhắn
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            color: Colors.white,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: "Nhập tin nhắn...",
                        filled: true,
                        fillColor: Colors.grey[200],
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    backgroundColor: Colors.teal,
                    radius: 24,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}