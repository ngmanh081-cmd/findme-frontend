import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ManageServicesScreen extends StatefulWidget {
  const ManageServicesScreen({super.key});

  @override
  State<ManageServicesScreen> createState() => _ManageServicesScreenState();
}

class _ManageServicesScreenState extends State<ManageServicesScreen> {
  final String baseUrl = 'http://127.0.0.1:8000'; 
  
  bool _isLoading = true;
  List<dynamic> _categories = [];
  List<dynamic> _myServices = [];

  int? _selectedCategoryId;
  final TextEditingController _priceCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');

      // 1. Tải danh sách Danh mục gốc từ Admin
      final catRes = await http.get(Uri.parse('$baseUrl/api/categories'));
      if (catRes.statusCode == 200) {
        _categories = json.decode(catRes.body);
      }

      // 2. Tải danh sách dịch vụ của user này
      if (token != null) {
        final servRes = await http.get(
          Uri.parse('$baseUrl/api/profile/services'),
          headers: {'Authorization': 'Bearer $token'},
        );
        if (servRes.statusCode == 200) {
          _myServices = json.decode(servRes.body);
        }
      }
    } catch (e) {
      debugPrint("Lỗi tải dữ liệu dịch vụ: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addService() async {
    if (_selectedCategoryId == null || _priceCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng chọn dịch vụ và nhập giá!")));
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.post(
        Uri.parse('$baseUrl/api/profile/services'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json'
        },
        body: json.encode({
          "CategoryID": _selectedCategoryId,
          "CustomPricePerHour": double.parse(_priceCtrl.text),
          "Description": _descCtrl.text
        }),
      );

      final data = json.decode(res.body);
      if (!mounted) return;

      if (res.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Thêm thành công!"), backgroundColor: Colors.green));
        _priceCtrl.clear();
        _descCtrl.clear();
        _selectedCategoryId = null;
        _fetchData(); // Tải lại danh sách
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['detail']), backgroundColor: Colors.red));
      }
    } catch (e) {
      debugPrint("Lỗi thêm dịch vụ: $e");
    }
  }

  Future<void> _deleteService(int serviceId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      
      final res = await http.delete(
        Uri.parse('$baseUrl/api/profile/services/$serviceId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        _fetchData(); 
      }
    } catch (e) {
      debugPrint("Lỗi xóa dịch vụ: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Dịch vụ của tôi", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.lightBlue))
        : Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // === KHU VỰC THÊM DỊCH VỤ MỚI ===
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Thêm dịch vụ mới", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.lightBlue)),
                      const SizedBox(height: 15),
                      
                      DropdownButtonFormField<int>(
                        decoration: InputDecoration(
                          labelText: 'Chọn kỹ năng / Dịch vụ',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        value: _selectedCategoryId,
                        items: _categories.map((c) {
                          return DropdownMenuItem<int>(
                            value: c['CategoryID'],
                            child: Text(c['CategoryName']),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedCategoryId = val),
                      ),
                      const SizedBox(height: 15),
                      
                      TextField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Giá thuê / giờ (VNĐ)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          prefixIcon: const Icon(Icons.attach_money),
                        ),
                      ),
                      const SizedBox(height: 15),

                      TextField(
                        controller: _descCtrl,
                        decoration: InputDecoration(
                          labelText: 'Ghi chú thêm (Tùy chọn)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          prefixIcon: const Icon(Icons.description),
                        ),
                      ),
                      const SizedBox(height: 15),
                      
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _addService, 
                          icon: const Icon(Icons.add, color: Colors.white),
                          label: const Text("THÊM DỊCH VỤ NÀY", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.lightBlue,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                          ),
                        ),
                      )
                    ],
                  ),
                ),
                
                const SizedBox(height: 25),
                const Text("Các dịch vụ đang cung cấp", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),

                // === KHU VỰC DANH SÁCH ===
                Expanded(
                  child: _myServices.isEmpty 
                    ? const Center(child: Text("Bạn chưa cung cấp dịch vụ nào.", style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        itemCount: _myServices.length,
                        itemBuilder: (context, index) {
                          final serv = _myServices[index];
                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.lightBlue[50],
                                child: const Icon(Icons.star, color: Colors.lightBlue),
                              ),
                              title: Text(serv['CategoryName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                "Giá: ${serv['CustomPricePerHour']} đ/h\n${serv['Description'] ?? ''}", 
                                style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)
                              ),
                              isThreeLine: serv['Description'] != null && serv['Description'].toString().isNotEmpty,
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                onPressed: () => _deleteService(serv['ProfileServiceID']),
                              ),
                            ),
                          );
                        }
                      )
                )
              ],
            ),
          ),
    );
  }
}