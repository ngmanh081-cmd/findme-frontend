import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb; 
import 'dart:typed_data';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _isForRent = false; 
  String _selectedGender = 'Khác';
  bool _isLoading = false; 
  bool _isFetching = true; 
  
  final TextEditingController _bioCtrl = TextEditingController();
  final TextEditingController _priceCtrl = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  String? _avatarBase64; 
  final List<XFile> _imageFiles = []; 
  List<String> _existingImages = []; 

  final List<String> _availableHobbies = [
    'Chơi game', 'Xem phim', 'Du lịch', 'Nghe nhạc', 'Cà phê', 'Chụp ảnh', 'Đọc sách', 'Thể thao', 'Nấu ăn'
  ];
  List<String> _myHobbies = []; 

  @override
  void initState() {
    super.initState();
    _loadMyProfile(); 
  }

  Future<void> _loadMyProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userToken = prefs.getString('user_token');
      if (userToken == null) return;

      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/profiles/me'),
        headers: {'Authorization': 'Bearer $userToken'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _bioCtrl.text = data['Bio'] ?? '';
          _priceCtrl.text = (data['PricePerHour'] ?? 0).toString();
          _selectedGender = data['Gender'] ?? 'Khác';
          _isForRent = data['IsActive'] ?? false;
          _avatarBase64 = (data['Avatar'] != null && data['Avatar'] != '') ? data['Avatar'] : null;
          
          if (data['ImageGallery'] != null && data['ImageGallery'] != '[]') {
             List<dynamic> gallery = json.decode(data['ImageGallery']);
             _existingImages = gallery.cast<String>();
          }
          if (data['Hobbies'] != null && data['Hobbies'] != '[]') {
             List<dynamic> hobbies = json.decode(data['Hobbies']);
             _myHobbies = hobbies.cast<String>();
          }
        });
      }
    } catch (e) {
      debugPrint("Lỗi tải hồ sơ: $e");
    } finally {
      if (mounted) setState(() => _isFetching = false);
    }
  }

  Future<void> _pickAvatar() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _avatarBase64 = "data:image/jpeg;base64,${base64Encode(bytes)}";
      });
    }
  }

  Future<void> _pickGalleryImages() async {
    final List<XFile> pickedFiles = await _picker.pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      setState(() => _imageFiles.addAll(pickedFiles));
    }
  }

  Future<void> _saveProfile() async {
    if (_priceCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập giá thuê!")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userToken = prefs.getString('user_token');
      if (userToken == null) throw Exception("Không tìm thấy Token!");

      List<String> allImages = List.from(_existingImages);
      for (var file in _imageFiles) {
        final bytes = await file.readAsBytes();
        allImages.add("data:image/jpeg;base64,${base64Encode(bytes)}");
      }

      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/profiles'),
        headers: {
          'Authorization': 'Bearer $userToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          "Bio": _bioCtrl.text,
          "PricePerHour": double.tryParse(_priceCtrl.text) ?? 0,
          "Gender": _selectedGender,
          "ImageGallery": allImages,
          "Avatar": _avatarBase64 ?? '',
          "Hobbies": _myHobbies,
          "IsActive": _isForRent
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lưu hồ sơ thành công!"), backgroundColor: Colors.green));
        _imageFiles.clear();
        _loadMyProfile();
      } else {
        final error = json.decode(response.body);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: ${error['detail']}"), backgroundColor: Colors.redAccent));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi hệ thống: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildBase64Image(String base64String, {double width = 100, double height = 100, bool isCircular = false}) {
    try {
      final String pureBase64 = base64String.split(',').last;
      final Uint8List bytes = base64Decode(pureBase64);
      final img = Image.memory(bytes, width: width, height: height, fit: BoxFit.cover);
      return isCircular ? ClipOval(child: img) : ClipRRect(borderRadius: BorderRadius.circular(10), child: img);
    } catch (e) {
      return Container(width: width, height: height, color: Colors.grey[200], child: const Icon(Icons.broken_image));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isFetching) return const Center(child: CircularProgressIndicator(color: Colors.lightBlue));

    return Scaffold(
      appBar: AppBar(
        title: const Text("FindMe", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, letterSpacing: 1.2)),
        centerTitle: true,
        actions: [
          _isLoading 
            ? const Padding(padding: EdgeInsets.all(16.0), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
            : IconButton(icon: const Icon(Icons.check, color: Colors.lightBlue, size: 30), onPressed: _saveProfile)
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Center(
            child: Stack(
              children: [
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Container(
                    width: 120, height: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.lightBlue, width: 3),
                    ),
                    child: _avatarBase64 != null 
                        ? _buildBase64Image(_avatarBase64!, width: 120, height: 120, isCircular: true)
                        : const Icon(Icons.person, size: 60, color: Colors.grey),
                  ),
                ),
                Positioned(
                  bottom: 0, right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(color: Colors.lightBlue, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                  )
                )
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Center(child: Text("Ảnh đại diện", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
          const SizedBox(height: 25),

          Container(
            decoration: BoxDecoration(color: _isForRent ? Colors.lightBlue[50] : Colors.grey[100], borderRadius: BorderRadius.circular(15)),
            child: SwitchListTile(
              title: Text(_isForRent ? "Đang mở cho thuê" : "Đang ẩn hồ sơ", style: TextStyle(fontWeight: FontWeight.bold, color: _isForRent ? Colors.lightBlue : Colors.grey)),
              value: _isForRent,
              activeColor: Colors.lightBlue,
              onChanged: (bool value) => setState(() => _isForRent = value), 
            ),
          ),
          const SizedBox(height: 20),

          TextField(
            controller: _bioCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Mô tả ngắn gọn về bản thân bạn...',
              alignLabelWithHint: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedGender,
                  decoration: InputDecoration(labelText: 'Giới tính', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                  items: ['Nam', 'Nữ', 'Khác'].map((val) => DropdownMenuItem(value: val, child: Text(val))).toList(),
                  onChanged: (val) => setState(() => _selectedGender = val!),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: TextField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: 'Giá / Giờ (VNĐ)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),

          const Text("Sở thích của bạn", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8.0,
            runSpacing: 4.0,
            children: _availableHobbies.map((hobby) {
              final isSelected = _myHobbies.contains(hobby);
              return FilterChip(
                label: Text(hobby),
                selected: isSelected,
                selectedColor: Colors.lightBlue[100],
                checkmarkColor: Colors.lightBlue,
                onSelected: (bool selected) {
                  setState(() {
                    if (selected) {
                      _myHobbies.add(hobby);
                    } else {
                      _myHobbies.remove(hobby);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 25),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Album ảnh thêm", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: _pickGalleryImages, 
                icon: const Icon(Icons.add_photo_alternate, color: Colors.lightBlue), 
                label: const Text("Tải ảnh lên")
              )
            ],
          ),
          const SizedBox(height: 10),
          
          (_existingImages.isEmpty && _imageFiles.isEmpty)
            ? Container(
                height: 100,
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey[300]!, style: BorderStyle.solid)),
                child: const Center(child: Text("Chưa có ảnh nào", style: TextStyle(color: Colors.grey))),
              )
            : Wrap(
                spacing: 10, runSpacing: 10,
                children: [
                  ..._existingImages.map((base64Str) {
                    return Stack(
                      children: [
                        _buildBase64Image(base64Str),
                        Positioned(
                          right: 0, top: 0,
                          child: InkWell(
                            onTap: () => setState(() => _existingImages.remove(base64Str)),
                            child: Container(decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.close, color: Colors.white, size: 18)),
                          ),
                        )
                      ],
                    );
                  }),
                  ..._imageFiles.map((file) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: kIsWeb 
                          ? Image.network(file.path, width: 100, height: 100, fit: BoxFit.cover) 
                          : Image.file(File(file.path), width: 100, height: 100, fit: BoxFit.cover),
                    );
                  }),
                ],
              ),
        ],
      ),
    );
  }
}