import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// Đừng quên import file ReviewDialog mà bạn đã tạo
import '../widgets/review_dialog.dart'; 

class AppointmentsTab extends StatefulWidget {
  const AppointmentsTab({super.key});

  @override
  State<AppointmentsTab> createState() => _AppointmentsTabState();
}

class _AppointmentsTabState extends State<AppointmentsTab> {
  // 🚀 ĐỔI IP Ở ĐÂY NẾU CẦN
  final String baseUrl = 'http://127.0.0.1:8000';
  
  List<dynamic> _requests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  // 1. LẤY DANH SÁCH LỊCH HẸN 
  Future<void> _fetchRequests() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');

      final res = await http.get(
        Uri.parse('$baseUrl/api/rent/my-requests'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        if (mounted) setState(() => _requests = json.decode(res.body));
      }
    } catch (e) {
      debugPrint("Lỗi tải lịch hẹn: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 2. HÀM XỬ LÝ API DÙNG CHUNG (ACCEPT, REJECT HOẶC CONFIRM-MEET)
  Future<void> _processAction(String endpoint, int requestId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.post(
        Uri.parse('$baseUrl/api/rent/$endpoint/$requestId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      final data = json.decode(res.body);

      if (!mounted) return;
      if (res.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message']), backgroundColor: Colors.green));
        _fetchRequests(); // Cập nhật lại giao diện
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['detail']), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi hệ thống!"), backgroundColor: Colors.red));
    }
  }

  String _formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Lịch Hẹn Của Tôi", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.lightBlue))
        : _requests.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_busy, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 10),
                  const Text("Chưa có lịch hẹn nào.", style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchRequests,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _requests.length,
                itemBuilder: (context, index) {
                  final req = _requests[index];
                  
                  final bool amIRenter = req['AmIRenter'] == true || req['AmIRenter'] == 1; 
                  final String partnerName = amIRenter ? (req['ReceiverName'] ?? 'Người dùng') : (req['RenterName'] ?? 'Người dùng');
                  final int partnerId = amIRenter ? (req['ReceiverID'] ?? 0) : (req['RenterID'] ?? 0); 
                  
                  final String status = req['Status'] ?? 'PENDING';
                  
                  final bool iHaveMet = amIRenter 
                      ? (req['RenterMet'] == true || req['RenterMet'] == 1) 
                      : (req['ReceiverMet'] == true || req['ReceiverMet'] == 1);

                  final int hours = req['Hours'] ?? 1;
                  final double totalAmount = (req['TotalAmount'] ?? 0 as num).toDouble();

                  Color statusColor = Colors.grey;
                  String statusText = "";
                  if (status == 'PENDING') {
                    statusColor = Colors.orange;
                    statusText = "Đang chờ duyệt";
                  } else if (status == 'ACCEPTED') {
                    statusColor = Colors.lightBlue;
                    statusText = "Đã chốt kèo";
                  } else if (status == 'COMPLETED') {
                    statusColor = Colors.green;
                    statusText = "Đã hoàn thành";
                  } else if (status == 'REJECTED') {
                    statusColor = Colors.red;
                    statusText = "Đã bị từ chối";
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(amIRenter ? "Đang thuê:" : "Được thuê bởi:", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                child: Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                              )
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(partnerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Thời gian: $hours giờ", style: const TextStyle(fontWeight: FontWeight.w500)),
                              Text("${_formatCurrency(totalAmount)}đ", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.lightBlue, fontSize: 16)),
                            ],
                          ),
                          const Divider(height: 24),

                          // BỘ NÚT ĐIỀU KHIỂN THÔNG MINH
                          if (status == 'PENDING' && !amIRenter) ...[
                            // 🚀 ĐÃ SỬA: Hiển thị 2 nút Từ chối và Chấp nhận chia đôi màn hình
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _processAction('reject', req['RequestID']),
                                    icon: const Icon(Icons.cancel, color: Colors.redAccent),
                                    label: const Text("TỪ CHỐI", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      side: const BorderSide(color: Colors.redAccent, width: 2),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _processAction('accept', req['RequestID']),
                                    icon: const Icon(Icons.check_circle, color: Colors.white),
                                    label: const Text("CHẤP NHẬN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      backgroundColor: Colors.green, 
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                                    ),
                                  ),
                                ),
                              ],
                            )
                          ] else if (status == 'PENDING' && amIRenter) ...[
                            const Center(child: Text("Đang chờ đối phương xác nhận...", style: TextStyle(color: Colors.orange, fontStyle: FontStyle.italic)))
                          ] else if (status == 'ACCEPTED') ...[
                            if (!iHaveMet)
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () => _processAction('confirm-meet', req['RequestID']),
                                  icon: const Icon(Icons.handshake, color: Colors.white),
                                  label: const Text("XÁC NHẬN ĐÃ GẶP MẶT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.lightBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                ),
                              )
                            else
                              const Center(child: Text("Đã xác nhận gặp! Đang chờ đối phương...", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)))
                          ] else if (status == 'COMPLETED') ...[
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final bool? reviewSuccess = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => ReviewDialog(
                                      revieweeId: partnerId,
                                      requestId: req['RequestID'],
                                    ),
                                  );
                                  if (reviewSuccess == true) {
                                    _fetchRequests(); 
                                  }
                                },
                                icon: const Icon(Icons.star, color: Colors.amber),
                                label: const Text("ĐÁNH GIÁ ĐỐI TÁC", style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.amber, width: 2),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                                ),
                              ),
                            )
                          ] else if (status == 'REJECTED') ...[
                            // Nếu bị từ chối thì chỉ hiển thị chữ thông báo mờ
                            const Center(child: Text("Giao dịch này đã bị hủy bỏ", style: TextStyle(color: Colors.redAccent, fontStyle: FontStyle.italic)))
                          ]
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}