import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/pet.dart';
import 'services/api_service.dart';
import 'screens/add_pet_screen.dart';
import 'screens/pet_detail_screen.dart';
import 'screens/login_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/profile_screen.dart'; // 👤 thêm vào

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');
  runApp(MyApp(isLoggedIn: token != null));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pet Adoption',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.teal),
      home: isLoggedIn ? const PetListScreen() : const LoginScreen(),
    );
  }
}

class PetListScreen extends StatefulWidget {
  const PetListScreen({super.key});

  @override
  State<PetListScreen> createState() => _PetListScreenState();
}

class _PetListScreenState extends State<PetListScreen> {
  Future<List<Pet>>? futurePets;
  String userRole = "user";
  bool isLoading = true;
  String? userEmail;

  @override
  void initState() {
    super.initState();
    _loadRoleAndPets();
  }

  Future<void> _loadRoleAndPets() async {
    try {
      final role = await ApiService.getRole();
      final token = await ApiService.getToken();
      print('👑 Vai trò hiện tại: $role');

      setState(() {
        userRole = role;
      });

      // 🔓 Giải mã email từ token
      if (token != null) {
        final parts = token.split('.');
        if (parts.length == 3) {
          final payload =
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
          if (payload.contains('name')) {
            userEmail = payload.split('name":"')[1].split('"')[0];
          }
        }
      }

      // 🧩 Chọn API tương ứng role
      if (role.toLowerCase() == 'admin') {
        futurePets = ApiService.getAllPets();
      } else {
        futurePets = ApiService.getPets();
      }
    } catch (e) {
      print('❌ Lỗi khi load thú cưng: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi khi tải danh sách thú cưng: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _refresh() => _loadRoleAndPets();

  Future<void> _logout() async {
    await ApiService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    }
  }

  Future<void> _switchList() async {
    if (userRole.toLowerCase() != 'admin') return;
    setState(() {
      if (futurePets == ApiService.getAllPets()) {
        futurePets = ApiService.getPets();
      } else {
        futurePets = ApiService.getAllPets();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(userRole.toLowerCase() == 'admin'
            ? '👑 Quản lý thú cưng (Admin)'
            : 'Danh sách thú cưng của tôi'),
        actions: [
          // 👑 Admin
          if (userRole.toLowerCase() == 'admin') ...[
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: "Bảng quản trị",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminScreen(),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.swap_horiz),
              tooltip: "Chuyển chế độ xem",
              onPressed: _switchList,
            ),
          ],

          // 👤 User
          if (userRole.toLowerCase() != 'admin') ...[
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline),
              tooltip: "💬 Chat với Admin",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      senderEmail: userEmail ?? "user@gmail.com",
                      receiverEmail: "admin@gmail.com",
                      receiverId: 1,
                    ),
                  ),
                );
              },
            ),
          ],

          // 👤 Hồ sơ (hiện cho cả user và admin)
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: "Thông tin tài khoản",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),

          // 🚪 Logout
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: "Đăng xuất",
          ),
        ],
      ),

      body: FutureBuilder<List<Pet>>(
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
                    title: Text(
                      pet.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text('${pet.type} - ${pet.age} tuổi'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => PetDetailScreen(pet: pet)),
                      );
                    },
                  ),
                );
              },
            );
          } else {
            return const Center(child: Text('Không có thú cưng nào.'));
          }
        },
      ),

      // 🐾 Nút thêm thú cưng (chỉ user)
      floatingActionButton: userRole.toLowerCase() != 'admin'
          ? FloatingActionButton(
        backgroundColor: Colors.teal,
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddPetScreen()),
          );
          if (result == true) _refresh();
        },
        child: const Icon(Icons.add, color: Colors.white),
      )
          : null,
    );
  }
}
