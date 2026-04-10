import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class ChatScreen extends StatefulWidget {
  final int partnerId;
  final String partnerName;

  const ChatScreen({super.key, required this.partnerId, required this.partnerName});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final String baseUrl = 'http://127.0.0.1:8000'; 
  
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  List<dynamic> _messages = [];
  
  IO.Socket? socket; 
  int? myUserId; 

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  Future<void> _initChat() async {
    await _fetchMessages(); 
    await _connectSocket(); 
  }

  Future<void> _connectSocket() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token');
    if (token == null) return;

    try {
      final parts = token.split('.');
      if (parts.length == 3) {
        // Cần import 'dart:convert' để dùng base64Url
        String normalized = base64Url.normalize(parts[1]);
        final payload = json.decode(utf8.decode(base64Url.decode(normalized)));
        myUserId = payload['UserID'];
      }
    } catch (e) {
      debugPrint("Không lấy được UserID từ token: $e");
    }

    socket = IO.io(baseUrl, IO.OptionBuilder()
        .setTransports(['websocket']) 
        .disableAutoConnect()
        .build());

    socket!.connect();

    socket!.onConnect((_) {
      debugPrint("✅ Đã kết nối Socket.IO: ${socket!.id}");
      if (myUserId != null) {
        socket!.emit('user_connected', myUserId);
      }
    });

    socket!.on('receive_message', (newMessage) {
      debugPrint("📬 Có tin nhắn mới: $newMessage");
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
    socket?.disconnect(); 
    socket?.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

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

    // 1. Tạo tin nhắn ảo đẩy lên UI cho mượt
    final tempMessage = {
      "SenderID": myUserId ?? 0, 
      "ReceiverID": widget.partnerId,
      "Content": text,
      "IsTemp": true 
    };
    
    setState(() {
      _messages.add(tempMessage);
    });
    _scrollToBottom();

    // 2. Gửi thật lên Backend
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
      
      if (res.statusCode == 201) {
         // 🚀 THÀNH CÔNG: Lấy tin nhắn thật từ server (có ID và thời gian) đè lên tin ảo
         final realData = json.decode(res.body)['data'];
         if (mounted) {
           setState(() {
             _messages.removeLast(); // Xóa tin ảo
             _messages.add(realData); // Thêm tin thật
           });
         }
      } else if (res.statusCode == 403) {
         // 🚀 BỊ CHẶN: CHƯA THUÊ HOẶC CHƯA ACCEPT
         final errorData = json.decode(res.body);
         if (mounted) {
           setState(() {
             _messages.removeLast(); // Xóa tin ảo bị lỗi đi
           });
           
           // Hiển thị thông báo yêu cầu thuê
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               content: Text(errorData['detail'] ?? "Bạn cần thuê người này để nhắn tin!"), 
               backgroundColor: Colors.redAccent,
               duration: const Duration(seconds: 4),
             )
           );
         }
      } else {
         // Lỗi khác từ Server
         final errorData = json.decode(res.body);
         if (mounted) {
           setState(() {
             _messages.removeLast(); 
           });
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(content: Text(errorData['detail'] ?? "Lỗi không xác định!"), backgroundColor: Colors.red)
           );
         }
      }
    } catch (e) {
      debugPrint("Lỗi mạng khi gửi tin: $e");
      if (mounted) {
         setState(() {
           _messages.removeLast(); 
         });
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text("Lỗi mạng! Không thể gửi tin."), backgroundColor: Colors.red)
         );
      }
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
                // So sánh xem ai gửi: Nếu Receiver là partner -> Mình là người gửi
                final isMe = msg['ReceiverID'] == widget.partnerId; 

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
                      onSubmitted: (_) => _sendMessage(),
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