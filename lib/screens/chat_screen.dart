import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
// 🚀 THÊM THƯ VIỆN SOCKET
import 'package:socket_io_client/socket_io_client.dart' as IO;

class ChatScreen extends StatefulWidget {
  final int partnerId;
  final String partnerName;

  const ChatScreen({super.key, required this.partnerId, required this.partnerName});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // 🚀 NHỚ ĐỔI IP NÀY CHO KHỚP
  final String baseUrl = 'http://127.0.0.1:8000'; 
  
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  List<dynamic> _messages = [];
  
  IO.Socket? socket; // Khai báo biến socket
  int? myUserId; // ID của bản thân

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  // Khởi tạo các thứ cần thiết khi mở màn hình
  Future<void> _initChat() async {
    await _fetchMessages(); // 1. Tải tin nhắn cũ bằng API như bình thường
    await _connectSocket(); // 2. Bật kết nối Socket để chờ hứng tin nhắn mới
  }

  // 🚀 HÀM KẾT NỐI SOCKET VÀ LẮNG NGHE TIN NHẮN
  Future<void> _connectSocket() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Lấy UserID từ JWT Token đã lưu (giả sử bạn có lưu, nếu không thì lấy tạm qua API /me)
    final token = prefs.getString('user_token');
    if (token == null) return;

    // Giải mã tạm payload JWT trong Flutter để lấy UserID
    try {
      final parts = token.split('.');
      if (parts.length == 3) {
        final payload = json.decode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
        myUserId = payload['UserID'];
      }
    } catch (e) {
      debugPrint("Không lấy được UserID từ token");
    }

    // Kết nối tới server
    socket = IO.io(baseUrl, IO.OptionBuilder()
        .setTransports(['websocket']) // Bắt buộc dùng websocket để real-time
        .disableAutoConnect()
        .build());

    socket!.connect();

    socket!.onConnect((_) {
      debugPrint("✅ Đã kết nối Socket.IO: ${socket!.id}");
      if (myUserId != null) {
        // Gửi mã thẻ (UserID) lên server để báo danh
        socket!.emit('user_connected', myUserId);
      }
    });

    // 🚀 LẮNG NGHE TIN NHẮN TỪ SERVER BẮN SANG
    socket!.on('receive_message', (newMessage) {
      debugPrint("📬 Có tin nhắn mới bay tới: $newMessage");
      
      // Nếu tin nhắn này do đúng người đối tác đang chat gửi tới thì mới hiển thị lên
      if (newMessage['SenderID'] == widget.partnerId) {
        if (mounted) {
          setState(() {
            _messages.add(newMessage);
          });
          _scrollToBottom();
        }
      }
    });

    socket!.onDisconnect((_) => debugPrint("❌ Mất kết nối Socket"));
  }

  @override
  void dispose() {
    socket?.disconnect(); // Ngắt kết nối khi thoát khỏi màn hình chat
    socket?.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // Hàm tải tin nhắn cũ ban đầu (Chỉ chạy 1 lần lúc mở)
  Future<void> _fetchMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      final res = await http.get(
        Uri.parse('$baseUrl/api/messages/${widget.partnerId}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        final List<dynamic> oldMessages = json.decode(res.body);
        if (mounted) {
          setState(() => _messages = oldMessages);
          _scrollToBottom();
        }
      }
    } catch (e) {
      debugPrint("Lỗi tải tin nhắn: $e");
    }
  }

  Future<void> _sendMessage() async {
    if (_msgCtrl.text.trim().isEmpty) return;
    
    final text = _msgCtrl.text.trim();
    _msgCtrl.clear(); 

    // Đẩy tạm tin nhắn lên màn hình (như Facebook) để tạo cảm giác nhanh
    // (Bởi vì API xử lý sẽ tốn thời gian một chút xíu)
    final tempMessage = {
      "SenderID": myUserId ?? 0, 
      "ReceiverID": widget.partnerId,
      "Content": text,
      "IsTemp": true // Đánh dấu đây là tin ảo chưa lên server
    };
    
    setState(() {
      _messages.add(tempMessage);
    });
    _scrollToBottom();

    // Thực sự gửi lên Backend qua API POST (để lưu vào SQL)
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.post(
        Uri.parse('$baseUrl/api/messages'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json'
        },
        body: json.encode({
          "ReceiverID": widget.partnerId,
          "Content": text
        }),
      );
      
      // Nếu Backend lưu thành công, nó sẽ trả về thông tin tin nhắn có MessageID thật.
      // (Ta có thể update lại, nhưng vì hiển thị giống nhau nên không cần thiết, cứ để nguyên tin tạm cũng được)
      if (res.statusCode != 201) {
         debugPrint("Gửi tin nhắn bị lỗi server từ chối");
         // Tùy chọn: Xóa tin nhắn tạm màu đỏ đi nếu server lỗi
      }

    } catch (e) {
      debugPrint("Lỗi gửi tin: $e");
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent, 
          duration: const Duration(milliseconds: 300), 
          curve: Curves.easeOut
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(widget.partnerName, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isMe = msg['ReceiverID'] == widget.partnerId; // Nếu nhận là đối tác -> mình là người gửi

                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.lightBlue : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(0),
                        bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(20),
                      ),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                    ),
                    child: Text(
                      msg['Content'] ?? "", 
                      style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 16),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // KHUNG NHẬP TIN NHẮN
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.white,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      decoration: InputDecoration(
                        hintText: "Nhập tin nhắn...",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                        fillColor: Colors.grey[200],
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                      onSubmitted: (_) => _sendMessage(), // Hỗ trợ bấm phím Enter trên bàn phím để gửi
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.lightBlue,
                    radius: 24,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 20),
                      onPressed: _sendMessage,
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}