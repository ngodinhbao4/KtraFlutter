import 'package:flutter/material.dart';
import '../models/pet.dart';
import '../services/api_service.dart';
import 'add_pet_screen.dart';
import 'pet_detail_screen.dart';
import 'admin_chat_list.dart'; // ✅ sử dụng file danh sách chat

class AdminScreen extends StatefulWidget {
  final String adminEmail;
  const AdminScreen({super.key, this.adminEmail = "admin@gmail.com"}); // ✅ mặc định email admin

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late Future<List<Pet>> futurePets;
  Map<String, dynamic>? stats;
  bool loadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadPets();
    _loadStats();
  }

  void _loadPets() {
    futurePets = ApiService.getAllPets();
  }

  Future<void> _loadStats() async {
    try {
      final data = await ApiService.getStats();
      setState(() {
        stats = data;
        loadingStats = false;
      });
    } catch (e) {
      setState(() => loadingStats = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Lỗi tải thống kê: $e')),
      );
    }
  }

  void _refresh() {
    setState(() {
      _loadPets();
      _loadStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('👑 Quản lý thú cưng (Admin)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Xem thống kê',
            onPressed: _loadStats,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Làm mới danh sách',
            onPressed: _refresh,
          ),
        ],
      ),
      body: Column(
        children: [
          if (loadingStats)
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: CircularProgressIndicator(),
            )
          else if (stats != null)
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  Card(
                    color: Colors.teal.shade50,
                    child: ListTile(
                      leading: const Icon(Icons.pets, color: Colors.teal),
                      title: const Text('Tổng số thú cưng'),
                      trailing: Text('${stats!['totalPets']}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  Card(
                    color: Colors.orange.shade50,
                    child: ListTile(
                      leading: const Icon(Icons.people, color: Colors.orange),
                      title: const Text('Tổng số người dùng'),
                      trailing: Text('${stats!['totalUsers']}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  Card(
                    color: Colors.purple.shade50,
                    child: ListTile(
                      leading: const Icon(Icons.timeline,
                          color: Colors.deepPurple),
                      title: const Text('Tuổi trung bình thú cưng'),
                      trailing: Text('${stats!['avgAge']} tuổi',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(thickness: 1),
          const Text('📋 Danh sách thú cưng',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Expanded(
            child: FutureBuilder<List<Pet>>(
              future: futurePets,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('❌ Lỗi: ${snapshot.error}'));
                } else if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  final pets = snapshot.data!;
                  return ListView.builder(
                    itemCount: pets.length,
                    itemBuilder: (context, index) {
                      final pet = pets[index];
                      return Card(
                        margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ListTile(
                          leading: pet.imageUrl.isNotEmpty
                              ? CircleAvatar(
                            backgroundImage: NetworkImage(pet.imageUrl),
                            radius: 28,
                          )
                              : const CircleAvatar(
                            radius: 28,
                            child: Icon(Icons.pets),
                          ),
                          title: Text(pet.name,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w600)),
                          subtitle: Text(
                              '${pet.type} - ${pet.age} tuổi\n👤 Chủ ID: ${pet.ownerId}'),
                          isThreeLine: true,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PetDetailScreen(pet: pet)),
                            );
                          },
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'edit') {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => AddPetScreen(pet: pet)),
                                );
                                if (result == true) _refresh();
                              } else if (value == 'delete') {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: const Text('Xác nhận'),
                                    content:
                                    Text('Bạn có chắc muốn xóa "${pet.name}" không?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Hủy'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('Xóa'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  final success =
                                  await ApiService.deletePet(pet.petId);
                                  if (success) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('✅ Đã xóa thú cưng!')),
                                    );
                                    _refresh();
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                          Text('❌ Lỗi khi xóa thú cưng!')),
                                    );
                                  }
                                }
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('✏️ Sửa')),
                              PopupMenuItem(value: 'delete', child: Text('🗑️ Xóa')),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                } else {
                  return const Center(child: Text('Không có thú cưng nào.'));
                }
              },
            ),
          ),
        ],
      ),

      // 💬 Nút chuyển tới danh sách tin nhắn
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.chat),
        label: const Text('Tin nhắn'),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdminChatListScreen(adminEmail: widget.adminEmail),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
