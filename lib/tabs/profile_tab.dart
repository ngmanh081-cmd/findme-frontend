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
  // 🚀 NHỚ ĐỔI IP NÀY NẾU CHẠY TRÊN MÁY ẢO/ĐIỆN THOẠI THẬT
  final String baseUrl = 'http://127.0.0.1:8000'; 

  bool _isForRent = false; 
  String _selectedGender = 'Khác';
  bool _isLoading = false; 
  bool _isFetching = true; 
  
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
          _bioCtrl.text = data['Bio'] ?? '';
          _priceCtrl.text = (data['PricePerHour'] ?? 0).toString();
          _selectedGender = data['Gender'] ?? 'Khác';
          _isForRent = data['IsActive'] ?? false;
          
          _avatarNetworkUrl = (data['Avatar'] != null && data['Avatar'] != '') ? data['Avatar'] : null;
          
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
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (pickedFile != null) {
      setState(() {
        _avatarFile = pickedFile;
      });
    }
  }

  Future<void> _pickGalleryImages() async {
    final List<XFile> pickedFiles = await _picker.pickMultiImage(imageQuality: 80);
    if (pickedFiles.isNotEmpty) {
      setState(() => _imageFiles.addAll(pickedFiles));
    }
  }

  // HÀM HỖ TRỢ UPLOAD FILE LÊN SERVER VÀ LẤY VỀ URL
  Future<String?> _uploadSingleImage(XFile file, String token) async {
    var req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/profile/upload-avatar'));
    req.headers.addAll({'Authorization': 'Bearer $token'});
    
    final bytes = await file.readAsBytes();
    final isPng = file.name.toLowerCase().endsWith('.png');
    
    req.files.add(
      http.MultipartFile.fromBytes(
        'avatarImage', // Vẫn dùng key này tạm vì chung API upload ảnh
        bytes,
        filename: file.name,
        contentType: MediaType('image', isPng ? 'png' : 'jpeg'), 
      )
    );
    
    var streamedRes = await req.send();
    var res = await http.Response.fromStream(streamedRes);
    
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      return data['avatarUrl']; 
    } else {
      debugPrint("Lỗi upload file phụ: ${res.body}");
      return null;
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

      // 1. UPLOAD AVATAR MỚI (NẾU CÓ)
      if (_avatarFile != null) {
         var avatarReq = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/profile/upload-avatar'));
         avatarReq.headers.addAll({'Authorization': 'Bearer $userToken'});
         
         final bytes = await _avatarFile!.readAsBytes();
         final isPng = _avatarFile!.name.toLowerCase().endsWith('.png');
         
         avatarReq.files.add(
           http.MultipartFile.fromBytes(
             'avatarImage', 
             bytes,
             filename: _avatarFile!.name, 
             contentType: MediaType('image', isPng ? 'png' : 'jpeg'), 
           )
         );
         
         var avatarStreamedRes = await avatarReq.send();
         var avatarRes = await http.Response.fromStream(avatarStreamedRes);
         
         if (avatarRes.statusCode == 200) {
             final avatarData = json.decode(avatarRes.body);
             _avatarNetworkUrl = avatarData['avatarUrl']; 
         } else {
             final errorData = json.decode(avatarRes.body);
             throw Exception(errorData['detail'] ?? "Không thể tải ảnh đại diện lên server!");
         }
      }

      // 2. UPLOAD CÁC ẢNH GALLERY MỚI (NẾU CÓ)
      List<String> allImages = List.from(_existingImages);
      for (var file in _imageFiles) {
        String? newUploadedUrl = await _uploadSingleImage(file, userToken);
        if (newUploadedUrl != null) {
           allImages.add(newUploadedUrl);
        }
      }

      // 3. GỌI API CẬP NHẬT THÔNG TIN VĂN BẢN VÀ LƯU MẢNG URL ẢNH
      final response = await http.post(
        Uri.parse('$baseUrl/api/profiles'),
        headers: {
          'Authorization': 'Bearer $userToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lưu hồ sơ thành công!"), backgroundColor: Colors.green));
        _imageFiles.clear();
        _avatarFile = null; 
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

  // 🚀 ĐÃ SỬA LỖI SẬP MÀN HÌNH KHI ĐỌC BASE64
  Widget _buildGalleryImage(String imageSource) {
    if (imageSource.startsWith('data:image')) {
      try {
        String pureBase64 = imageSource.split(',').last;
        // Bơm thêm dấu '=' cho đủ chuẩn bội số của 4
        while (pureBase64.length % 4 != 0) {
          pureBase64 += '=';
        }
        final Uint8List bytes = base64Decode(pureBase64);
        return ClipRRect(
          borderRadius: BorderRadius.circular(10), 
          child: Image.memory(bytes, width: 100, height: 100, fit: BoxFit.cover)
        );
      } catch (e) {
        debugPrint("Lỗi Base64: $e");
        return Container(width: 100, height: 100, color: Colors.grey[200], child: const Icon(Icons.broken_image));
      }
    } else {
      String fullUrl = imageSource.startsWith('http') ? imageSource : '$baseUrl$imageSource';
      return ClipRRect(
        borderRadius: BorderRadius.circular(10), 
        child: Image.network(fullUrl, width: 100, height: 100, fit: BoxFit.cover)
      );
    }
  }

  Widget _buildAvatarWidget() {
    if (_avatarFile != null) {
      return ClipOval(
        child: kIsWeb 
          ? Image.network(_avatarFile!.path, width: 120, height: 120, fit: BoxFit.cover) 
          : Image.file(File(_avatarFile!.path), width: 120, height: 120, fit: BoxFit.cover),
      );
    } else if (_avatarNetworkUrl != null && _avatarNetworkUrl!.isNotEmpty) {
      if (_avatarNetworkUrl!.startsWith('data:image')) {
        try {
          String pureBase64 = _avatarNetworkUrl!.split(',').last;
          while (pureBase64.length % 4 != 0) {
            pureBase64 += '=';
          }
          final Uint8List bytes = base64Decode(pureBase64);
          return ClipOval(child: Image.memory(bytes, width: 120, height: 120, fit: BoxFit.cover));
        } catch (e) {
          return const Icon(Icons.person, size: 60, color: Colors.grey);
        }
      }
      String fullUrl = _avatarNetworkUrl!.startsWith('http') ? _avatarNetworkUrl! : '$baseUrl$_avatarNetworkUrl';
      return ClipOval(child: Image.network(fullUrl, width: 120, height: 120, fit: BoxFit.cover));
    } else {
      return const Icon(Icons.person, size: 60, color: Colors.grey);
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
                    child: _buildAvatarWidget(),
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

          // 🚀 GẮN NÚT QUẢN LÝ DỊCH VỤ VÀO ĐÂY
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ManageServicesScreen()),
                );
              },
              icon: const Icon(Icons.list_alt, color: Colors.lightBlue),
              label: const Text("QUẢN LÝ MENU DỊCH VỤ", style: TextStyle(color: Colors.lightBlue, fontWeight: FontWeight.bold, fontSize: 16)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.lightBlue, width: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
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
                  ..._existingImages.map((imageUrl) {
                    return Stack(
                      children: [
                        _buildGalleryImage(imageUrl),
                        Positioned(
                          right: 0, top: 0,
                          child: InkWell(
                            onTap: () => setState(() => _existingImages.remove(imageUrl)),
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