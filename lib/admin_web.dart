import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(
  home: LoginPage(), // Đổi trang khởi động thành Trang Đăng Nhập
  debugShowCheckedModeBanner: false,
));

// ==========================================
// TRANG 1: MÀN HÌNH ĐĂNG NHẬP
// ==========================================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _login() async {
    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          "Email": _emailController.text,
          "Password": _passwordController.text
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final token = data['access_token'];

        // LƯU TOKEN VÀO BỘ NHỚ TẠM CỦA ĐIỆN THOẠI/TRÌNH DUYỆT
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('admin_token', token);

        if (!mounted) return;
        // Chuyển hướng sang trang Admin
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminDashboard()),
        );
      } else {
        final errorData = json.decode(response.body);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorData['detail'] ?? "Đăng nhập thất bại")),
        );
      }
    } catch (e) {
      debugPrint("Lỗi kết nối: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Đăng nhập Hệ thống"), backgroundColor: Colors.redAccent),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400), // Giao diện web nhìn cho đẹp
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.admin_panel_settings, size: 80, color: Colors.redAccent),
                const SizedBox(height: 20),
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mật khẩu', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                    child: _isLoading 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("ĐĂNG NHẬP", style: TextStyle(color: Colors.white, fontSize: 16)),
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

// ==========================================
// TRANG 2: TRANG QUẢN TRỊ (ĐÃ TÍCH HỢP TOKEN ĐỘNG)
// ==========================================
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  List profiles = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchProfiles();
  }

  Future<void> fetchProfiles() async {
    setState(() => isLoading = true);
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final url = 'http://127.0.0.1:8000/api/profiles?limit=100&t=$timestamp';
      
      final response = await http.get(Uri.parse(url)); 
      
      if (response.statusCode == 200) {
        setState(() {
          profiles = json.decode(response.body);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Lỗi API: $e");
      setState(() => isLoading = false);
    }
  }

  // 2. Hàm Xóa Hồ sơ TỰ ĐỘNG LẤY TOKEN
  Future<void> deleteProfile(int profileId) async {
    try {
      // 🚀 LẤY TOKEN TỪ BỘ NHỚ LÊN
      final prefs = await SharedPreferences.getInstance();
      final adminToken = prefs.getString('admin_token');

      if (adminToken == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi: Không tìm thấy Token! Vui lòng đăng nhập lại.")));
        return;
      }

      final response = await http.delete(
        Uri.parse('http://127.0.0.1:8000/api/admin/profiles/$profileId'),
        headers: {
          'Authorization': 'Bearer $adminToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Đã xóa hồ sơ ID: $profileId")),
        );
        fetchProfiles(); 
      } else {
        final errorData = json.decode(response.body);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Lỗi: ${errorData['detail']}")),
        );
      }
    } catch (e) {
      debugPrint("Lỗi xóa: $e");
    }
  }

  // Hàm Đăng xuất
  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('admin_token'); // Xóa token
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Trang Quản Trị Hệ Thống"), 
        backgroundColor: Colors.redAccent,
        actions: [
          IconButton(onPressed: fetchProfiles, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)), // Thêm nút Đăng xuất
        ],
      ),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: profiles.length,
            itemBuilder: (context, index) {
              final profile = profiles[index];
              return Card(
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  leading: CircleAvatar(child: Text(profile['UserID'].toString())),
                  title: Text("Giá: ${profile['PricePerHour']} VNĐ/giờ"),
                  subtitle: Text(profile['Bio'] ?? "Không có mô tả"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        profile['IsActive'] ? Icons.check_circle : Icons.pause_circle,
                        color: profile['IsActive'] ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text("Xác nhận"),
                              content: const Text("Bạn có chắc muốn xóa hồ sơ này?"),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    deleteProfile(profile['ProfileID']);
                                  }, 
                                  child: const Text("Xóa", style: TextStyle(color: Colors.red))
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      floatingActionButton: FloatingActionButton(
        onPressed: fetchProfiles,
        child: const Icon(Icons.sync),
      ),
    );
  }
}