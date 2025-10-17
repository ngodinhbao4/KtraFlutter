import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/pet.dart';
import '../services/api_service.dart';

class AddPetScreen extends StatefulWidget {
  final Pet? pet; // Nếu null -> thêm mới, có -> sửa
  const AddPetScreen({super.key, this.pet});

  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _typeCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.pet != null) {
      _nameCtrl.text = widget.pet!.name;
      _typeCtrl.text = widget.pet!.type;
      _ageCtrl.text = widget.pet!.age.toString();
      _descCtrl.text = widget.pet!.description;
    }
  }

  // 🖼️ Chọn ảnh từ thư viện
  Future<void> _pickImage() async {
    final XFile? picked =
    await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  // 💾 Lưu thú cưng (gồm upload ảnh)
  Future<void> _savePet() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);

    String imageUrl = widget.pet?.imageUrl ?? "";
    if (_selectedImage != null) {
      final uploadedUrl = await ApiService.uploadImage(_selectedImage!);
      if (uploadedUrl != null) imageUrl = uploadedUrl;
    }

    final pet = Pet(
      petId: widget.pet?.petId ?? 0,
      name: _nameCtrl.text,
      type: _typeCtrl.text,
      age: int.tryParse(_ageCtrl.text) ?? 0,
      description: _descCtrl.text,
      imageUrl: imageUrl,
      ownerId: 1,
    );

    bool success;
    if (widget.pet == null) {
      success = await ApiService.addPet(pet);
    } else {
      success = await ApiService.updatePet(pet);
    }

    setState(() => isLoading = false);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.pet == null
              ? "🐶 Thêm thú cưng thành công!"
              : "✏️ Cập nhật thú cưng thành công!"),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Lỗi khi lưu dữ liệu.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pet == null ? "Thêm thú cưng" : "Sửa thú cưng"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // 🐾 Hiển thị ảnh hoặc chọn mới
              GestureDetector(
                onTap: _pickImage,
                child: _selectedImage != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    _selectedImage!,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                )
                    : widget.pet?.imageUrl != null &&
                    widget.pet!.imageUrl.isNotEmpty
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    widget.pet!.imageUrl,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                )
                    : Container(
                  width: double.infinity,
                  height: 200,
                  color: Colors.grey[300],
                  child: const Icon(Icons.add_a_photo, size: 80),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: "Tên thú cưng"),
                validator: (v) => v!.isEmpty ? "Nhập tên" : null,
              ),
              TextFormField(
                controller: _typeCtrl,
                decoration:
                const InputDecoration(labelText: "Loại (Chó, Mèo,...)"),
              ),
              TextFormField(
                controller: _ageCtrl,
                decoration: const InputDecoration(labelText: "Tuổi"),
                keyboardType: TextInputType.number,
              ),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: "Mô tả"),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: isLoading ? null : _savePet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(widget.pet == null
                    ? "Thêm thú cưng"
                    : "Cập nhật thú cưng"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
