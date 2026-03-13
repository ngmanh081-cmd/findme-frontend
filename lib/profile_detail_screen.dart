import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data'; 
import 'screens/chat_screen.dart'; 

class ProfileDetailScreen extends StatelessWidget {
  final dynamic profile;

  const ProfileDetailScreen({super.key, required this.profile});

  Widget _buildBase64Image(String? base64String, {BoxFit fit = BoxFit.cover}) {
    if (base64String == null || base64String.isEmpty) {
      return Container(color: Colors.grey[200], child: const Icon(Icons.person, size: 80, color: Colors.grey));
    }
    try {
      final pureBase64 = base64String.split(',').last;
      final Uint8List bytes = base64Decode(pureBase64);
      return Image.memory(bytes, fit: fit, width: double.infinity, height: double.infinity);
    } catch (e) {
      return Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 80, color: Colors.grey));
    }
  }

  // ==========================================
  // HÀM 1: GỌI API THANH TOÁN
  // ==========================================
// ==========================================
  // HÀM 1: GỌI API GỬI YÊU CẦU THUÊ
  // ==========================================
  Future<void> _processPayment(BuildContext context, int targetUserId, int hours) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.post(
        // 🚀 SỬA ĐÚNG DÒNG NÀY: Thêm /request vào đuôi URL
        Uri.parse('http://127.0.0.1:8000/api/rent/request'), 
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json'
        },
        body: json.encode({
          "TargetUserID": targetUserId,
          "Hours": hours
        }),
      );

  

      final data = json.decode(res.body);

      if (!context.mounted) return;
      if (res.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message']), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['detail']), backgroundColor: Colors.red));
      }
    } catch (e) {
      debugPrint("Lỗi thanh toán: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi hệ thống khi thanh toán!"), backgroundColor: Colors.red));
      }
    }
  }

  // ==========================================
  // HÀM 2: HIỂN THỊ POPUP CHỌN SỐ GIỜ
  // ==========================================
  void _showRentDialog(BuildContext context) {
    int hours = 1;
    final int pricePerHour = (profile['PricePerHour'] ?? 0).toInt();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            int total = hours * pricePerHour;

            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("XÁC NHẬN THUÊ", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.lightBlue)),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Giá thuê / giờ:", style: TextStyle(fontSize: 16)),
                      Text("${pricePerHour.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')} đ", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Số giờ muốn thuê:", style: TextStyle(fontSize: 16)),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () { if (hours > 1) setState(() => hours--); },
                            icon: const Icon(Icons.remove_circle_outline, color: Colors.grey, size: 28),
                          ),
                          Text("$hours", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                          IconButton(
                            onPressed: () { setState(() => hours++); },
                            icon: const Icon(Icons.add_circle_outline, color: Colors.lightBlue, size: 28),
                          ),
                        ],
                      )
                    ],
                  ),
                  const Divider(height: 30, thickness: 1),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Tổng thanh toán:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text("${total.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')} đ", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.lightBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext); // Đóng popup
                        _processPayment(context, profile['UserID'], hours); // Chạy API
                      },
                      child: const Text("XÁC NHẬN THANH TOÁN", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    List<String> hobbies = [];
    List<String> gallery = [];
    try {
      if (profile['Hobbies'] != null && profile['Hobbies'] != '[]') {
        hobbies = List<String>.from(json.decode(profile['Hobbies']));
      }
      if (profile['ImageGallery'] != null && profile['ImageGallery'] != '[]') {
        gallery = List<String>.from(json.decode(profile['ImageGallery']));
      }
    } catch (e) {
      debugPrint("Lỗi parse JSON: $e");
    }

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.45,
              width: double.infinity,
              child: _buildBase64Image(profile['Avatar']),
            ),
            Transform.translate(
              offset: const Offset(0, -30),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
                ),
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("${profile['PricePerHour']}đ / giờ", style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.lightBlue)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: Colors.lightBlue[50], borderRadius: BorderRadius.circular(20)),
                          child: Text(profile['Gender'] ?? 'Khác', style: const TextStyle(color: Colors.lightBlue, fontWeight: FontWeight.bold, fontSize: 16)),
                        )
                      ],
                    ),
                    const SizedBox(height: 25),
                    const Text("Giới thiệu", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text(profile['Bio'] ?? "Người dùng này khá kiệm lời...", style: const TextStyle(fontSize: 15, height: 1.6, color: Colors.black87)),
                    const SizedBox(height: 25),
                    if (hobbies.isNotEmpty) ...[
                      const Text("Sở thích", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10, runSpacing: 10,
                        children: hobbies.map((h) => Chip(
                          label: Text(h, style: const TextStyle(color: Colors.lightBlue, fontWeight: FontWeight.w600)),
                          backgroundColor: Colors.lightBlue[50],
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        )).toList(),
                      ),
                      const SizedBox(height: 25),
                    ],
                    if (gallery.isNotEmpty) ...[
                      const Text("Album ảnh", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 15),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1,
                        ),
                        itemCount: gallery.length,
                        itemBuilder: (context, i) {
                          return ClipRRect(borderRadius: BorderRadius.circular(16), child: _buildBase64Image(gallery[i]));
                        },
                      ),
                    ]
                  ],
                ),
              ),
            )
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]
        ),
        child: SafeArea(
          child: SizedBox(
            height: 55,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(
                          builder: (context) => ChatScreen(partnerId: profile['UserID'], partnerName: "Người dùng #${profile['UserID']}"),
                      ));
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.lightBlue, width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Icon(Icons.chat_bubble_outline, color: Colors.lightBlue),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () => _showRentDialog(context), // 🚀 GỌI POPUP Ở ĐÂY
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text("THUÊ NGAY", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}