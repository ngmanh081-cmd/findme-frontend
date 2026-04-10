import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data';
import '../screens/chat_screen.dart'; // Import trang Chat

class MessagesTab extends StatefulWidget {
  const MessagesTab({super.key});

  @override
  State<MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<MessagesTab> {
  // Đặt baseUrl ở đây để dễ quản lý và tái sử dụng cho việc nối link ảnh
  final String baseUrl = 'http://127.0.0.1:8000'; 
  
  List<dynamic> _inbox = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchInbox();
  }

  Future<void> _fetchInbox() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      // 🚀 FIX 1: Đổi URL thành /api/messages/inbox cho khớp với kiến trúc RESTful mới
      final res = await http.get(
        Uri.parse('$baseUrl/api/messages/inbox'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        if (mounted) setState(() => _inbox = json.decode(res.body));
      } else {
        debugPrint("Lỗi server trả về: ${res.statusCode} - ${res.body}");
      }
    } catch (e) {
      debugPrint("Lỗi tải inbox: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🚀 FIX 2: Nâng cấp hàm đọc Avatar để tương thích với cả Link Network và Base64
  Widget _buildAvatar(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return const Icon(Icons.person, color: Colors.grey, size: 30);
    }

    // Trường hợp 1: Nếu vẫn là ảnh Base64 cũ
    if (imagePath.startsWith('data:image')) {
      try {
        String pureBase64 = imagePath.split(',').last;
        while (pureBase64.length % 4 != 0) {
          pureBase64 += '='; // Bơm thêm dấu = cho đủ chuẩn Base64
        }
        return Image.memory(base64Decode(pureBase64), fit: BoxFit.cover);
      } catch (e) {
        return const Icon(Icons.broken_image, color: Colors.grey);
      }
    } 
    
    // Trường hợp 2: Nếu là ảnh Network do Multer trả về (VD: /uploads/avatar.png)
    else {
      String fullUrl = imagePath.startsWith('http') ? imagePath : '$baseUrl$imagePath';
      return Image.network(
        fullUrl, 
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, color: Colors.grey),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tin nhắn", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, letterSpacing: 1.2)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.lightBlue))
          : _inbox.isEmpty
              ? const Center(child: Text("Bạn chưa có tin nhắn nào.", style: TextStyle(color: Colors.grey)))
              : RefreshIndicator(
                  onRefresh: _fetchInbox,
                  child: ListView.separated(
                    itemCount: _inbox.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final chat = _inbox[index];
                      // Kiểm tra xem tin nhắn có phải do đối tác gửi và chưa đọc không
                      final bool isUnread = chat['IsRead'] == false && chat['SenderID'] == chat['PartnerID'];

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.grey[200],
                          child: ClipOval(
                            child: SizedBox(
                              width: 50, 
                              height: 50, 
                              child: _buildAvatar(chat['PartnerAvatar'])
                            )
                          ),
                        ),
                        title: Text(
                          chat['PartnerName'] ?? "Người dùng", 
                          style: TextStyle(fontWeight: isUnread ? FontWeight.bold : FontWeight.w500)
                        ),
                        subtitle: Text(
                          chat['Content'] ?? '', 
                          maxLines: 1, 
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: isUnread ? Colors.black87 : Colors.grey),
                        ),
                        trailing: isUnread 
                          ? Container(width: 12, height: 12, decoration: const BoxDecoration(color: Colors.lightBlue, shape: BoxShape.circle))
                          : null,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => ChatScreen(
                              partnerId: chat['PartnerID'], 
                              partnerName: chat['PartnerName'] ?? "Người dùng",
                            )),
                          ).then((_) => _fetchInbox()); // Tải lại hộp thư sau khi thoát màn hình Chat (để mất dấu chấm xanh chưa đọc)
                        },
                      );
                    },
                  ),
                ),
    );
  }
}