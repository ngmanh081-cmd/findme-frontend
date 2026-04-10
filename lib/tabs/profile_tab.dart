import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb; 
import 'dart:typed_data';
import 'package:http_parser/http_parser.dart';
import '../screens/manage_services_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final String baseUrl = 'http://127.0.0.1:8000'; 

  bool _isForRent = false; 
  String _selectedGender = 'Khác';
  bool _isLoading = false; 
  bool _isFetching = true; 
  
  // 🚀 ĐÃ THÊM: Controller cho Tên người dùng
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _bioCtrl = TextEditingController();
  final TextEditingController _priceCtrl = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  XFile? _avatarFile; 
  String? _avatarNetworkUrl; 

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
        Uri.parse('$baseUrl/api/profiles/me'),
        headers: {'Authorization': 'Bearer $userToken'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          // 🚀 ĐÃ SỬA: Load Username từ kết quả JOIN của Backend
          _nameCtrl.text = data['Username'] ?? '';
          _bioCtrl.text = data['Bio'] ?? '';
          _priceCtrl.text = (data['PricePerHour'] ?? 0).toString();
          _selectedGender = data['Gender'] ?? 'Khác';
          _isForRent = data['IsActive'] == true || data['IsActive'] == 1;
          
          _avatarNetworkUrl = (data['Avatar'] != null && data['Avatar'] != '') ? data['Avatar'] : null;
          
          if (data['ImageGallery'] != null && data['ImageGallery'] != '[]') {
             _existingImages = List<String>.from(json.decode(data['ImageGallery']));
          }
          if (data['Hobbies'] != null && data['Hobbies'] != '[]') {
             _myHobbies = List<String>.from(json.decode(data['Hobbies']));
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
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (pickedFile != null) {
      setState(() => _avatarFile = pickedFile);
    }
  }

  Future<void> _pickGalleryImages() async {
    final List<XFile> pickedFiles = await _picker.pickMultiImage(imageQuality: 80);
    if (pickedFiles.isNotEmpty) {
      setState(() => _imageFiles.addAll(pickedFiles));
    }
  }

  Future<String?> _uploadSingleImage(XFile file, String token) async {
    var req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/profile/upload-avatar'));
    req.headers.addAll({'Authorization': 'Bearer $token'});
    final bytes = await file.readAsBytes();
    req.files.add(http.MultipartFile.fromBytes(
        'avatarImage', bytes, filename: file.name,
        contentType: MediaType('image', file.name.toLowerCase().endsWith('.png') ? 'png' : 'jpeg'),
    ));
    var streamedRes = await req.send();
    var res = await http.Response.fromStream(streamedRes);
    if (res.statusCode == 200) {
      return json.decode(res.body)['avatarUrl'];
    }
    return null;
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập tên hiển thị!")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userToken = prefs.getString('user_token');
      if (userToken == null) return;

      // 1. Upload Avatar mới
      if (_avatarFile != null) {
          String? url = await _uploadSingleImage(_avatarFile!, userToken);
          if (url != null) _avatarNetworkUrl = url;
      }

      // 2. Upload Gallery mới
      List<String> allImages = List.from(_existingImages);
      for (var file in _imageFiles) {
        String? newUrl = await _uploadSingleImage(file, userToken);
        if (newUrl != null) allImages.add(newUrl);
      }

      // 3. Gửi toàn bộ data lên (Bao gồm cả Username)
      final response = await http.post(
        Uri.parse('$baseUrl/api/profiles'),
        headers: {
          'Authorization': 'Bearer $userToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          "Username": _nameCtrl.text.trim(), // 🚀 QUAN TRỌNG: Gửi tên mới lên
          "Bio": _bioCtrl.text,
          "PricePerHour": double.tryParse(_priceCtrl.text) ?? 0,
          "Gender": _selectedGender,
          "ImageGallery": allImages, 
          "Avatar": _avatarNetworkUrl ?? '', 
          "Hobbies": _myHobbies,
          "IsActive": _isForRent
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cập nhật thành công!"), backgroundColor: Colors.green));
        _imageFiles.clear();
        _avatarFile = null; 
        _loadMyProfile();
      }
    } catch (e) {
      debugPrint("Lỗi lưu: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildGalleryImage(String imageSource) {
    String fullUrl = imageSource.startsWith('http') ? imageSource : '$baseUrl$imageSource';
    return ClipRRect(
      borderRadius: BorderRadius.circular(10), 
      child: Image.network(fullUrl, width: 100, height: 100, fit: BoxFit.cover, 
        errorBuilder: (context, error, stackTrace) => Container(width: 100, height: 100, color: Colors.grey[200], child: const Icon(Icons.broken_image)))
    );
  }

  Widget _buildAvatarWidget() {
    if (_avatarFile != null) {
      return ClipOval(child: kIsWeb ? Image.network(_avatarFile!.path, width: 120, height: 120, fit: BoxFit.cover) : Image.file(File(_avatarFile!.path), width: 120, height: 120, fit: BoxFit.cover));
    } else if (_avatarNetworkUrl != null && _avatarNetworkUrl!.isNotEmpty) {
      String fullUrl = _avatarNetworkUrl!.startsWith('http') ? _avatarNetworkUrl! : '$baseUrl$_avatarNetworkUrl';
      return ClipOval(child: Image.network(fullUrl, width: 120, height: 120, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.person, size: 60)));
    }
    return const Icon(Icons.person, size: 60, color: Colors.grey);
  }

  @override
  Widget build(BuildContext context) {
    if (_isFetching) return const Center(child: CircularProgressIndicator(color: Colors.lightBlue));

    return Scaffold(
      appBar: AppBar(
        title: const Text("Hồ Sơ Của Tôi", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          _isLoading 
            ? const Padding(padding: EdgeInsets.all(16.0), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
            : IconButton(icon: const Icon(Icons.save, color: Colors.lightBlue, size: 28), onPressed: _saveProfile)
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
                    decoration: BoxDecoration(color: Colors.grey[200], shape: BoxShape.circle, border: Border.all(color: Colors.lightBlue, width: 3)),
                    child: _buildAvatarWidget(),
                  ),
                ),
                Positioned(bottom: 0, right: 0, child: Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: Colors.lightBlue, shape: BoxShape.circle), child: const Icon(Icons.camera_alt, color: Colors.white, size: 20)))
              ],
            ),
          ),
          const SizedBox(height: 25),

          // 🚀 Ô NHẬP TÊN NGƯỜI DÙNG
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: 'Tên hiển thị của bạn',
              prefixIcon: const Icon(Icons.person_outline),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
            ),
          ),
          const SizedBox(height: 15),

          Container(
            decoration: BoxDecoration(color: _isForRent ? Colors.lightBlue[50] : Colors.grey[100], borderRadius: BorderRadius.circular(15)),
            child: SwitchListTile(
              title: Text(_isForRent ? "Đang mở cho thuê" : "Đang ẩn hồ sơ", style: TextStyle(fontWeight: FontWeight.bold, color: _isForRent ? Colors.lightBlue : Colors.grey)),
              value: _isForRent,
              onChanged: (bool value) => setState(() => _isForRent = value), 
            ),
          ),
          const SizedBox(height: 15),

          TextField(
            controller: _bioCtrl,
            maxLines: 2,
            decoration: InputDecoration(labelText: 'Giới thiệu bản thân...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
          ),
          const SizedBox(height: 15),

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
                  decoration: InputDecoration(labelText: 'Giá / Giờ (đ)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),

          SizedBox(
            width: double.infinity, height: 50,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageServicesScreen())),
              icon: const Icon(Icons.list_alt),
              label: const Text("QUẢN LÝ DỊCH VỤ", style: TextStyle(fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.lightBlue, width: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
            ),
          ),
          const SizedBox(height: 25),

          const Text("Sở thích", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Wrap(
            spacing: 8.0,
            children: _availableHobbies.map((hobby) {
              final isSelected = _myHobbies.contains(hobby);
              return FilterChip(
                label: Text(hobby), selected: isSelected,
                onSelected: (selected) {
                  setState(() { selected ? _myHobbies.add(hobby) : _myHobbies.remove(hobby); });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 25),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Album ảnh", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              TextButton.icon(onPressed: _pickGalleryImages, icon: const Icon(Icons.add_a_photo), label: const Text("Thêm ảnh"))
            ],
          ),
          
          Wrap(
            spacing: 10, runSpacing: 10,
            children: [
              ..._existingImages.map((imageUrl) => Stack(
                children: [
                  _buildGalleryImage(imageUrl),
                  Positioned(right: 0, top: 0, child: InkWell(onTap: () => setState(() => _existingImages.remove(imageUrl)), child: Container(decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.close, color: Colors.white, size: 18))))
                ],
              )),
              ..._imageFiles.map((file) => ClipRRect(borderRadius: BorderRadius.circular(10), child: kIsWeb ? Image.network(file.path, width: 100, height: 100, fit: BoxFit.cover) : Image.file(File(file.path), width: 100, height: 100, fit: BoxFit.cover))),
            ],
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }
}