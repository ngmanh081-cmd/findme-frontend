import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data'; 
import 'screens/chat_screen.dart'; 
import '../widgets/review_dialog.dart';

class ProfileDetailScreen extends StatefulWidget {
  final dynamic profile;

  const ProfileDetailScreen({super.key, required this.profile});

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  final String baseUrl = 'http://127.0.0.1:8000';
  
  Map<String, dynamic>? _reviewSummary;
  List<dynamic> _reviews = [];
  bool _isLoadingReviews = true;

  List<dynamic> _services = [];
  bool _isLoadingServices = true;

  @override
  void initState() {
    super.initState();
    _fetchReviews();
    _fetchServices(); 
  }

  Future<void> _fetchServices() async {
    setState(() => _isLoadingServices = true);
    try {
      final res = await http.get(Uri.parse('$baseUrl/api/profiles/${widget.profile['UserID']}/services'));
      if (res.statusCode == 200) {
        if (mounted) setState(() => _services = json.decode(res.body));
      }
    } catch (e) {
      debugPrint("Lỗi tải services: $e");
    } finally {
      if (mounted) setState(() => _isLoadingServices = false);
    }
  }

  Future<void> _fetchReviews() async {
    setState(() => _isLoadingReviews = true);
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/profiles/${widget.profile['UserID']}/reviews'),
      );

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (mounted) {
          setState(() {
            _reviewSummary = data['summary'];
            _reviews = data['reviews'] ?? [];
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi tải đánh giá: $e");
    } finally {
      if (mounted) setState(() => _isLoadingReviews = false);
    }
  }

  void _showReportDialog() {
    String selectedReason = 'Tài khoản giả mạo';
    final TextEditingController descCtrl = TextEditingController();
    bool isReporting = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text("Báo cáo vi phạm", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Lý do báo cáo:"),
                    DropdownButtonFormField<String>(
                      value: selectedReason,
                      isExpanded: true,
                      items: ['Tài khoản giả mạo', 'Hành vi quấy rối', 'Lừa đảo', 'Ảnh đại diện không hợp lệ', 'Khác']
                          .map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                      onChanged: (val) => setState(() => selectedReason = val!),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Mô tả chi tiết (Tùy chọn)...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    )
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isReporting ? null : () => Navigator.pop(dialogContext),
                  child: const Text("Hủy", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                  onPressed: isReporting ? null : () async {
                    setState(() => isReporting = true);
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      final token = prefs.getString('user_token');
                      
                      final res = await http.post(
                        Uri.parse('$baseUrl/api/reports'),
                        headers: {
                          'Authorization': 'Bearer $token',
                          'Content-Type': 'application/json'
                        },
                        body: json.encode({
                          "ReportedUserID": widget.profile['UserID'],
                          "Reason": selectedReason,
                          "Description": descCtrl.text.trim()
                        }),
                      );
                      
                      if (!context.mounted) return;
                      Navigator.pop(dialogContext);
                      
                      if (res.statusCode == 201) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã gửi báo cáo thành công!"), backgroundColor: Colors.green));
                      } else {
                        final data = json.decode(res.body);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['detail'] ?? "Lỗi gửi báo cáo"), backgroundColor: Colors.red));
                      }
                    } catch (e) {
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi hệ thống!"), backgroundColor: Colors.red));
                    }
                  },
                  child: isReporting 
                    ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text("GỬI", style: TextStyle(color: Colors.white)),
                )
              ],
            );
          }
        );
      }
    );
  }

  Future<void> _processPayment(BuildContext context, int targetUserId, int hours) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.post(
        Uri.parse('$baseUrl/api/rent/request'), 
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

  void _showRentDialog(BuildContext context, {required Map<String, dynamic> service}) {
    int hours = 1;
    
    final int pricePerHour = (service['CustomPricePerHour'] ?? 0).toInt();
    final String titleName = "THUÊ: ${service['CategoryName'].toString().toUpperCase()}";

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
                  Text(titleName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.lightBlue), textAlign: TextAlign.center),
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
                        Navigator.pop(sheetContext); 
                        _processPayment(context, widget.profile['UserID'], hours); 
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

  Widget _buildImage(String? imageSource, {BoxFit fit = BoxFit.cover}) {
    if (imageSource == null || imageSource.isEmpty) {
      return Container(color: Colors.grey[200], child: const Icon(Icons.person, size: 80, color: Colors.grey));
    }
    
    if (imageSource.startsWith('data:image')) {
      try {
        String pureBase64 = imageSource.split(',').last;
        while (pureBase64.length % 4 != 0) {
          pureBase64 += '=';
        }
        final Uint8List bytes = base64Decode(pureBase64);
        return Image.memory(bytes, fit: fit, width: double.infinity, height: double.infinity);
      } catch (e) {
        return Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 80, color: Colors.grey));
      }
    } else {
      String fullUrl = imageSource.startsWith('http') ? imageSource : '$baseUrl$imageSource';
      return Image.network(
        fullUrl, 
        fit: fit, 
        width: double.infinity, 
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 80, color: Colors.grey))
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    List<String> hobbies = [];
    List<String> gallery = [];
    try {
      if (widget.profile['Hobbies'] != null && widget.profile['Hobbies'] != '[]') {
        hobbies = List<String>.from(json.decode(widget.profile['Hobbies']));
      }
      if (widget.profile['ImageGallery'] != null && widget.profile['ImageGallery'] != '[]') {
        gallery = List<String>.from(json.decode(widget.profile['ImageGallery']));
      }
    } catch (e) {
      debugPrint("Lỗi parse JSON: $e");
    }

    // 🚀 Lấy Tên Username (Nếu Backend không gửi Username thì mặc định là Người dùng #ID)
    final String displayUsername = widget.profile['Username'] ?? "Người dùng #${widget.profile['UserID']}";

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
        actions: [
          Container(
            margin: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
            child: IconButton(
              icon: const Icon(Icons.flag_rounded, color: Colors.redAccent),
              onPressed: _showReportDialog,
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.45,
              width: double.infinity,
              child: _buildImage(widget.profile['Avatar']),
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
                    // 🚀 ĐÃ SỬA: Thêm Dòng hiển thị TÊN USER và GIỚI TÍNH
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            displayUsername,
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: Colors.lightBlue[50], borderRadius: BorderRadius.circular(20)),
                          child: Text(widget.profile['Gender'] ?? 'Khác', style: const TextStyle(color: Colors.lightBlue, fontWeight: FontWeight.bold, fontSize: 16)),
                        )
                      ],
                    ),
                    const SizedBox(height: 25),
                    
                    const Text("Giới thiệu", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text(widget.profile['Bio'] ?? "Người dùng này khá kiệm lời...", style: const TextStyle(fontSize: 15, height: 1.6, color: Colors.black87)),
                    
                    const SizedBox(height: 25),

                    const Text("Dịch vụ cung cấp", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),

                    if (_isLoadingServices)
                      const Center(child: CircularProgressIndicator(color: Colors.lightBlue))
                    else if (_services.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12)),
                        child: const Text("Người dùng này chưa thiết lập dịch vụ cụ thể nào.", style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
                      )
                    else 
                      ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _services.length,
                        itemBuilder: (context, index) {
                          final s = _services[index];
                          return Card(
                            elevation: 1,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Colors.greenAccent,
                                child: Icon(Icons.check_circle, color: Colors.white),
                              ),
                              title: Text(s['CategoryName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                s['Description'] != null && s['Description'].toString().isNotEmpty 
                                  ? s['Description'] 
                                  : 'Không có ghi chú thêm'
                              ),
                              trailing: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                                ),
                                onPressed: () => _showRentDialog(context, service: s),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text("${s['CustomPricePerHour']} đ/h", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                    const Text("THUÊ", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }
                      ),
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
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1,
                        ),
                        itemCount: gallery.length,
                        itemBuilder: (context, i) {
                          return ClipRRect(borderRadius: BorderRadius.circular(16), child: _buildImage(gallery[i]));
                        },
                      ),
                      const SizedBox(height: 30),
                    ],

                    const Divider(thickness: 1, height: 40),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Đánh giá & Nhận xét", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        TextButton(
                          onPressed: () async {
                            final bool? success = await showDialog<bool>(
                              context: context,
                              builder: (context) => ReviewDialog(revieweeId: widget.profile['UserID']),
                            );
                            if (success == true) _fetchReviews(); 
                          },
                          child: const Text("Viết đánh giá", style: TextStyle(fontWeight: FontWeight.bold)),
                        )
                      ],
                    ),
                    const SizedBox(height: 10),
                    
                    if (_isLoadingReviews)
                      const Center(child: CircularProgressIndicator())
                    else if (_reviewSummary == null || _reviewSummary!['TotalReviews'] == 0)
                      Container(
                        padding: const EdgeInsets.all(20),
                        width: double.infinity,
                        decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(15)),
                        child: const Text("Chưa có đánh giá nào.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                      )
                    else ...[
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 32),
                          const SizedBox(width: 8),
                          Text(
                            (_reviewSummary!['AverageRating'] as double).toStringAsFixed(1), 
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)
                          ),
                          const SizedBox(width: 8),
                          Text("(${_reviewSummary!['TotalReviews']} đánh giá)", style: const TextStyle(color: Colors.grey, fontSize: 16))
                        ],
                      ),
                      const SizedBox(height: 20),
                      ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _reviews.length,
                        itemBuilder: (context, index) {
                          final review = _reviews[index];
                          return Card(
                            elevation: 0,
                            color: Colors.grey[50],
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: Colors.grey[300],
                                        child: ClipOval(child: _buildImage(review['ReviewerAvatar'], fit: BoxFit.cover)),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(review['ReviewerName'] ?? "Người dùng", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                      const Spacer(),
                                      Row(
                                        children: List.generate(5, (i) => Icon(
                                          i < review['Rating'] ? Icons.star : Icons.star_border, 
                                          color: Colors.amber, size: 16
                                        )),
                                      )
                                    ],
                                  ),
                                  if (review['Comment'] != null && review['Comment'].toString().isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(review['Comment'], style: const TextStyle(color: Colors.black87, height: 1.4)),
                                  ]
                                ],
                              ),
                            ),
                          );
                        },
                      )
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
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              onPressed: () {
                // 🚀 ĐÃ SỬA: Truyền tên User thật sang giao diện Chat
                Navigator.push(context, MaterialPageRoute(
                    builder: (context) => ChatScreen(partnerId: widget.profile['UserID'], partnerName: displayUsername),
                ));
              },
              icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
              label: const Text("NHẮN TIN NGAY", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.1)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.lightBlue,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}