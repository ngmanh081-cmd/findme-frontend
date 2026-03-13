import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';

// BẠN CẦN CHỈNH SỬA ĐƯỜNG DẪN NÀY CHO ĐÚNG VỚI NƠI CHỨA UserLoginScreen CỦA BẠN
import '../main.dart'; 

// ==========================================
// TRANG TỔNG QUẢN TRỊ ADMIN (ĐÃ TÍCH HỢP ĐỦ 4 TAB)
// ==========================================
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _currentIndex = 0;

  // 🚀 ĐÃ THÊM TAB DOANH THU VÀO ĐÂY
  final List<Widget> _adminScreens = [
    const AdminProfilesTab(),
    const AdminPendingTransactionsTab(),
    const AdminTransactionHistoryTab(),
    const AdminWalletTab(), // Tab thứ 4: Két sắt
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _adminScreens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.grey[900], // Nền đen cho Admin
        selectedItemColor: Colors.redAccent, // Đỏ quyền lực
        unselectedItemColor: Colors.grey[500],
        selectedFontSize: 12, // Giữ font nhỏ để không bị ép chữ
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.people), label: "Hồ sơ"),
          BottomNavigationBarItem(icon: Icon(Icons.pending_actions), label: "Duyệt GD"),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: "Lịch sử"),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: "Doanh thu"), // 🚀 NÚT MỚI
        ],
      ),
    );
  }
}

// ==========================================
// TAB 1: QUẢN LÝ VÀ XÓA HỒ SƠ 
// ==========================================
class AdminProfilesTab extends StatefulWidget {
  const AdminProfilesTab({super.key});

  @override
  State<AdminProfilesTab> createState() => _AdminProfilesTabState();
}

class _AdminProfilesTabState extends State<AdminProfilesTab> {
  List<dynamic> _profiles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProfiles();
  }

  Future<void> _fetchProfiles() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/profiles'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        setState(() {
          _profiles = json.decode(res.body);
        });
      }
    } catch (e) {
      debugPrint("Lỗi tải hồ sơ: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteProfile(int profileId) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("CẢNH BÁO", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: const Text("Bạn có chắc chắn muốn xóa vĩnh viễn hồ sơ này không? Hành động này không thể hoàn tác!"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Hủy")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("XÓA NGAY", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');

      final res = await http.delete(
        Uri.parse('http://127.0.0.1:8000/api/admin/profiles/$profileId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã xóa hồ sơ thành công!"), backgroundColor: Colors.green));
        _fetchProfiles(); 
      } else {
        final error = json.decode(res.body);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: ${error['detail']}"), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi hệ thống: $e"), backgroundColor: Colors.red));
    }
  }

  Widget _buildThumbnail(String? base64String) {
    if (base64String == null || base64String.isEmpty) return const Icon(Icons.person);
    try {
      final pureBase64 = base64String.split(',').last;
      return Image.memory(base64Decode(pureBase64), fit: BoxFit.cover);
    } catch (e) {
      return const Icon(Icons.broken_image);
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_token');
    await prefs.remove('user_role'); // Clear luôn Role cho chắc
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const UserLoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("QUẢN LÝ HỒ SƠ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.red[800],
        actions: [
          IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _logout, tooltip: "Đăng xuất")
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.red))
        : ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _profiles.length,
            itemBuilder: (context, index) {
              final p = _profiles[index];
              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey[300],
                    child: ClipOval(child: _buildThumbnail(p['Avatar'])),
                  ),
                  title: Text("ID: ${p['UserID']} - Giới tính: ${p['Gender']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("${p['PricePerHour']} VNĐ/h\nBio: ${p['Bio'] ?? 'Không có'}", maxLines: 2, overflow: TextOverflow.ellipsis),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_forever, color: Colors.red, size: 30),
                    onPressed: () => _deleteProfile(p['ProfileID']), 
                  ),
                ),
              );
            },
          ),
    );
  }
}

// ==========================================
// TAB 2: DUYỆT GIAO DỊCH 
// ==========================================
class AdminPendingTransactionsTab extends StatefulWidget {
  const AdminPendingTransactionsTab({super.key});

  @override
  State<AdminPendingTransactionsTab> createState() => _AdminPendingTransactionsTabState();
}

class _AdminPendingTransactionsTabState extends State<AdminPendingTransactionsTab> {
  List<dynamic> _pendingList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPendingTransactions();
  }

  Future<void> _fetchPendingTransactions() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/admin/transactions/pending'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        if (mounted) setState(() => _pendingList = json.decode(res.body));
      }
    } catch (e) {
      debugPrint("Lỗi tải giao dịch pending: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _processTransaction(int txId, String action) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(action == 'APPROVE' ? "XÁC NHẬN DUYỆT" : "TỪ CHỐI", style: TextStyle(color: action == 'APPROVE' ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
        content: Text("Bạn có chắc chắn muốn ${action == 'APPROVE' ? 'duyệt' : 'từ chối'} giao dịch này?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Hủy")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: action == 'APPROVE' ? Colors.green : Colors.red),
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("Đồng ý", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      final res = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/admin/transactions/$txId/process'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json'
        },
        body: json.encode({"Action": action}), 
      );

      final data = json.decode(res.body);
      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message']), backgroundColor: Colors.green));
        _fetchPendingTransactions(); 
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['detail']), backgroundColor: Colors.red));
      }
    } catch (e) {
      debugPrint("Lỗi xử lý giao dịch: $e");
    }
  }

  String _formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("DUYỆT GIAO DỊCH", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.red[800],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.red))
        : _pendingList.isEmpty
          ? const Center(child: Text("Tuyệt vời! Không có giao dịch nào đang chờ.", style: TextStyle(color: Colors.grey, fontSize: 16)))
          : RefreshIndicator(
              onRefresh: _fetchPendingTransactions,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _pendingList.length,
                itemBuilder: (context, index) {
                  final tx = _pendingList[index];
                  final isDeposit = tx['Type'] == 'NAP_TIEN';
                  
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(isDeposit ? "NẠP TIỀN" : "RÚT TIỀN", style: TextStyle(fontWeight: FontWeight.bold, color: isDeposit ? Colors.green : Colors.orange, fontSize: 16)),
                              Text("${_formatCurrency((tx['Amount'] ?? 0).toDouble())} VNĐ", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text("User ID: ${tx['UserID']} - ${tx['Username'] ?? tx['Email']}", style: const TextStyle(fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Text("Phương thức: ${tx['PaymentMethod'] ?? 'Không rõ'}"),
                          Text("Chi tiết: ${tx['PaymentDetails'] ?? 'Không rõ'}"),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _processTransaction(tx['TransactionID'], 'REJECT'),
                                icon: const Icon(Icons.cancel, color: Colors.red),
                                label: const Text("Từ chối", style: TextStyle(color: Colors.red)),
                                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton.icon(
                                onPressed: () => _processTransaction(tx['TransactionID'], 'APPROVE'),
                                icon: const Icon(Icons.check_circle, color: Colors.white),
                                label: const Text("DUYỆT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                              ),
                            ],
                          )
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

// ==========================================
// TAB 3: LỊCH SỬ GIAO DỊCH 
// ==========================================
class AdminTransactionHistoryTab extends StatefulWidget {
  const AdminTransactionHistoryTab({super.key});

  @override
  State<AdminTransactionHistoryTab> createState() => _AdminTransactionHistoryTabState();
}

class _AdminTransactionHistoryTabState extends State<AdminTransactionHistoryTab> {
  List<dynamic> _historyList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/admin/transactions/history'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        if (mounted) setState(() => _historyList = json.decode(res.body));
      }
    } catch (e) {
      debugPrint("Lỗi tải lịch sử: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("LỊCH SỬ HỆ THỐNG", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.red[800],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.red))
        : _historyList.isEmpty
          ? const Center(child: Text("Hệ thống chưa có giao dịch nào.", style: TextStyle(color: Colors.grey)))
          : RefreshIndicator(
              onRefresh: _fetchHistory,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _historyList.length,
                itemBuilder: (context, index) {
                  final tx = _historyList[index];
                  final isDeposit = tx['Type'] == 'NAP_TIEN';
                  final isSuccess = tx['Status'] == 'SUCCESS';

                  return Card(
                    child: ListTile(
                      leading: Icon(
                        isDeposit ? Icons.arrow_downward : Icons.arrow_upward,
                        color: isDeposit ? Colors.green : Colors.orange,
                        size: 30,
                      ),
                      title: Text("${isDeposit ? 'NẠP' : 'RÚT'} - ${_formatCurrency((tx['Amount'] ?? 0).toDouble())} VNĐ", style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("User ID: ${tx['UserID']}\n${tx['PaymentMethod']} - ${tx['PaymentDetails']}"),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(isSuccess ? Icons.check_circle : Icons.cancel, color: isSuccess ? Colors.green : Colors.red),
                          Text(isSuccess ? "Thành công" : "Thất bại", style: TextStyle(color: isSuccess ? Colors.green : Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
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

// ==========================================
// TAB 4: VÍ HỆ THỐNG (KÉT SẮT CỦA ADMIN)
// ==========================================
class AdminWalletTab extends StatefulWidget {
  const AdminWalletTab({super.key});

  @override
  State<AdminWalletTab> createState() => _AdminWalletTabState();
}

class _AdminWalletTabState extends State<AdminWalletTab> {
  double _balance = 0.0;
  List<dynamic> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAdminWallet();
  }

  Future<void> _fetchAdminWallet() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/wallet'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (mounted) {
          setState(() {
            _balance = (data['balance'] ?? 0).toDouble();
            _transactions = data['transactions'] ?? [];
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi tải ví Admin: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
        title: const Text("DOANH THU NỀN TẢNG", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.red[800],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.red))
        : RefreshIndicator(
            onRefresh: _fetchAdminWallet,
            color: Colors.red,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.red[700]!, Colors.red[900]!]
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 8))]
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Tổng tiền kiếm được (28%)", style: TextStyle(color: Colors.white70, fontSize: 16)),
                          Icon(Icons.savings, color: Colors.amber, size: 28),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text("${_formatCurrency(_balance)} đ", style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 25),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tính năng Rút Doanh Thu ra thẻ ngân hàng đang được cập nhật!")));
                          },
                          icon: const Icon(Icons.account_balance, color: Colors.red),
                          label: const Text("RÚT DOANH THU VỀ TÀI KHOẢN", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
                        ),
                      )
                    ],
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0), 
                  child: Text("Biến động số dư", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))
                ),

                _transactions.isEmpty 
                ? const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: Text("Hệ thống chưa thu được đồng phí nào.", style: TextStyle(color: Colors.grey))))
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _transactions.length,
                    itemBuilder: (context, index) {
                      final tx = _transactions[index];
                      final bool isFee = tx['Type'] == 'THU_PHI';
                      
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isFee ? Colors.green[100] : Colors.grey[200],
                            child: Icon(isFee ? Icons.monetization_on : Icons.receipt, color: isFee ? Colors.green : Colors.grey),
                          ),
                          title: Text(tx['Description'] ?? "Giao dịch", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          subtitle: Text(tx['CreatedAt']?.toString().substring(0, 10) ?? ""),
                          trailing: Text(
                            "+${_formatCurrency((tx['Amount'] ?? 0).toDouble())}đ",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isFee ? Colors.green : Colors.black),
                          ),
                        ),
                      );
                    },
                  )
              ],
            ),
          ),
    );
  }
}