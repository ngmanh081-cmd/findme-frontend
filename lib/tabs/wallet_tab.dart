import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class WalletTab extends StatefulWidget {
  const WalletTab({super.key});

  @override
  State<WalletTab> createState() => _WalletTabState();
}

class _WalletTabState extends State<WalletTab> {
  double _balance = 0.0;
  List<dynamic> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchWalletData();
  }

  Future<void> _fetchWalletData() async {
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
      debugPrint("Lỗi tải ví: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // GỬI LÊN SERVER (CÓ THÊM PAYMENT METHOD & DETAILS)
  Future<void> _submitTransaction(String type, double amount, String method, String details) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/wallet/request'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json'
        },
        body: json.encode({
          "Type": type,
          "Amount": amount,
          "PaymentMethod": method,
          "PaymentDetails": details
        }),
      );

      final responseData = json.decode(res.body);

      if (res.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(responseData['message']), backgroundColor: Colors.green));
        _fetchWalletData(); 
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(responseData['detail'] ?? "Lỗi"), backgroundColor: Colors.red));
      }
    } catch (e) {
      debugPrint("Lỗi giao dịch: $e");
    }
  }

  // BƯỚC 1: HIỆN MENU CHỌN PHƯƠNG THỨC
  void _showPaymentMethodSelector(String type) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text("Chọn phương thức ${type == 'NAP_TIEN' ? 'nạp' : 'rút'} tiền", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet, color: Colors.pinkAccent, size: 30),
                title: const Text("Ví điện tử (Momo / ZaloPay)", style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  _showMethodSpecificForm(type, "Ví điện tử");
                },
              ),
              ListTile(
                leading: const Icon(Icons.account_balance, color: Colors.blueAccent, size: 30),
                title: const Text("Chuyển khoản Ngân hàng", style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  _showMethodSpecificForm(type, "Ngân hàng");
                },
              ),
              ListTile(
                leading: const Icon(Icons.credit_card, color: Colors.orangeAccent, size: 30),
                title: const Text("Thẻ ghi nợ / Thẻ tín dụng", style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  _showMethodSpecificForm(type, "Thẻ Tín dụng/Ghi nợ");
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      }
    );
  }

  // BƯỚC 2: HIỆN FORM NHẬP THÔNG TIN (TÙY THEO PHƯƠNG THỨC VỪA CHỌN)
  void _showMethodSpecificForm(String type, String method) {
    final TextEditingController amountCtrl = TextEditingController();
    final TextEditingController detailsCtrl = TextEditingController();
    final bool isDeposit = type == 'NAP_TIEN';

    // Thay đổi câu gợi ý tùy theo phương thức
    String detailHint = "";
    if (method == "Ví điện tử") {
      detailHint = isDeposit ? "SĐT Momo/ZaloPay bạn dùng để nạp" : "SĐT Momo/ZaloPay để nhận tiền";
    } else if (method == "Ngân hàng") {
      detailHint = isDeposit ? "Tên Ngân hàng & STK bạn dùng chuyển" : "Tên Ngân hàng & STK để nhận tiền";
    } else {
      detailHint = isDeposit ? "4 số cuối Thẻ & Tên chủ thẻ" : "Số thẻ nhận tiền & Tên chủ thẻ";
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom, 
            left: 20, right: 20, top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "${isDeposit ? 'NẠP QUA' : 'RÚT VỀ'} ${method.toUpperCase()}", 
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDeposit ? Colors.lightBlue : Colors.orange)
              ),
              const SizedBox(height: 20),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Nhập số tiền (VNĐ)",
                  prefixIcon: const Icon(Icons.attach_money),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: detailsCtrl,
                decoration: InputDecoration(
                  labelText: detailHint,
                  prefixIcon: const Icon(Icons.info_outline),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    final amount = double.tryParse(amountCtrl.text) ?? 0;
                    final details = detailsCtrl.text.trim();

                    if (amount <= 0 || details.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập đủ số tiền và thông tin!")));
                      return;
                    }
                    Navigator.pop(context); 
                    _submitTransaction(type, amount, method, details); 
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDeposit ? Colors.lightBlue : Colors.orange,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: const Text("XÁC NHẬN GỬI YÊU CẦU", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      }
    );
  }

  String _formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("FindMe", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, letterSpacing: 1.2)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.lightBlue))
        : RefreshIndicator(
            onRefresh: _fetchWalletData,
            color: Colors.lightBlue,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.lightBlue[400]!, Colors.lightBlue[700]!]
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.lightBlue.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 8))]
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Số dư khả dụng", style: TextStyle(color: Colors.white70, fontSize: 16)),
                          Icon(Icons.account_balance_wallet, color: Colors.white, size: 28),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text("${_formatCurrency(_balance)} đ", style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 25),
                      
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _showPaymentMethodSelector('NAP_TIEN'),
                              icon: const Icon(Icons.add_circle_outline, color: Colors.lightBlue),
                              label: const Text("NẠP TIỀN", style: TextStyle(color: Colors.lightBlue, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _showPaymentMethodSelector('RUT_TIEN'),
                              icon: const Icon(Icons.remove_circle_outline, color: Colors.white),
                              label: const Text("RÚT TIỀN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.white, width: 2),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0), 
                  child: Text("Lịch sử giao dịch", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87))
                ),

                _transactions.isEmpty 
                ? Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.receipt_long, size: 80, color: Colors.grey[300]),
                          const SizedBox(height: 10),
                          const Text("Chưa có giao dịch nào", style: TextStyle(color: Colors.grey, fontSize: 16)),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _transactions.length,
                    itemBuilder: (context, index) {
                      final tx = _transactions[index];
                      final bool isDeposit = tx['Type'] == 'NAP_TIEN';
                      final bool isPending = tx['Status'] == 'PENDING';
                      final bool isSuccess = tx['Status'] == 'SUCCESS';
                      
                      Color statusColor = isPending ? Colors.orange : (isSuccess ? Colors.green : Colors.red);
                      IconData typeIcon = isDeposit ? Icons.arrow_downward : Icons.arrow_upward;
                      Color iconColor = isDeposit ? Colors.green : Colors.orange;

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: iconColor.withOpacity(0.1),
                            child: Icon(typeIcon, color: iconColor),
                          ),
                          title: Text(tx['Description'] ?? "Giao dịch", style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 🚀 Hiển thị thêm chi tiết thanh toán ở đây
                              if (tx['PaymentDetails'] != null && tx['PaymentDetails'].toString().isNotEmpty)
                                Text("Chi tiết: ${tx['PaymentDetails']}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              Text(
                                "Trạng thái: ${isPending ? 'Đang chờ duyệt' : (isSuccess ? 'Thành công' : 'Thất bại')}", 
                                style: TextStyle(color: statusColor, fontWeight: FontWeight.w500, fontSize: 13)
                              ),
                            ],
                          ),
                          trailing: Text(
                            "${isDeposit ? '+' : '-'}${_formatCurrency((tx['Amount'] ?? 0).toDouble())}đ",
                            style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16,
                              color: isDeposit ? Colors.green : Colors.black87
                            ),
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