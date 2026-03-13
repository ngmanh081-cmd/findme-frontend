import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const UserApp());

class UserApp extends StatelessWidget {
  const UserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thuê Người Yêu',
      theme: ThemeData(
        primarySwatch: Colors.pink,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pinkAccent),
      ),
      home: const UserLoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// ==========================================
// 1. LUỒNG XÁC THỰC: ĐĂNG NHẬP & ĐĂNG KÝ
// ==========================================
class UserLoginScreen extends StatefulWidget {
  const UserLoginScreen({super.key});

  @override
  State<UserLoginScreen> createState() => _UserLoginScreenState();
}

class _UserLoginScreenState extends State<UserLoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;

  Future<void> _login() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({"Email": _emailCtrl.text, "Password": _passCtrl.text}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_token', data['access_token']);
        
        if (!mounted) return;
        Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (context) => const MainDashboard()),
        );
      } else {
        final error = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error['detail'])));
      }
    } catch (e) {
      debugPrint("Lỗi: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite, size: 80, color: Colors.pinkAccent),
              const SizedBox(height: 30),
              TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
              const SizedBox(height: 15),
              TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Mật khẩu', border: OutlineInputBorder())),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("ĐĂNG NHẬP"),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterScreen())),
                child: const Text("Chưa có tài khoản? Đăng ký ngay"),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// MÀN HÌNH ĐĂNG KÝ (Rút gọn để bạn dễ hình dung)
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Để tối ưu độ dài code, bạn có thể tự implement các Textfield gọi API /api/register tương tự màn Login nhé.
    return Scaffold(
      appBar: AppBar(title: const Text("Đăng ký tài khoản")),
      body: const Center(child: Text("Giao diện Đăng ký gọi API /api/register")),
    );
  }
}

// ==========================================
// 2. BỘ ĐIỀU HƯỚNG CHÍNH (BOTTOM NAVIGATION BAR)
// ==========================================
class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _currentIndex = 0;

  // Danh sách 4 màn hình chính
  final List<Widget> _screens = [
    const HomeTab(),
    const ProfileTab(),
    const WalletTab(),
    const SettingsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.pinkAccent,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.search), label: "Thuê bạn"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Hồ sơ"),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: "Ví tiền"),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Cài đặt"),
        ],
      ),
    );
  }
}

// ==========================================
// 3. CÁC TAB CHỨC NĂNG CHÍNH
// ==========================================

// TAB 1: THUÊ BẠN (HOME)
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String _selectedFilter = 'Tất cả';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tìm kiếm nửa kia"),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                const Text("Lọc theo: ", style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: _selectedFilter,
                  dropdownColor: Colors.pink[100],
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                  items: ['Tất cả', 'Cùng giới', 'Khác giới'].map((String value) {
                    return DropdownMenuItem<String>(value: value, child: Text(value));
                  }).toList(),
                  onChanged: (newValue) => setState(() => _selectedFilter = newValue!),
                ),
              ],
            ),
          ),
        ),
      ),
      body: const Center(child: Text("Danh sách các Profiles sẽ được gọi API GET /api/profiles và vẽ ra GridView ở đây")),
    );
  }
}

// TAB 2: HỒ SƠ CÁ NHÂN (PROFILE)
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _isForRent = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Hồ sơ của tôi")),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const CircleAvatar(radius: 50, child: Icon(Icons.camera_alt, size: 40)),
          const SizedBox(height: 20),
          SwitchListTile(
            title: const Text("Bật chế độ Cho Thuê", style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text("Khi bật, hồ sơ của bạn sẽ hiển thị trên bảng tin"),
            value: _isForRent,
            activeColor: Colors.pinkAccent,
            onChanged: (bool value) => setState(() => _isForRent = value), // Sẽ gọi API PUT cập nhật IsActive
          ),
          const Divider(),
          const ListTile(title: Text("Giới thiệu bản thân:"), subtitle: Text("Best Yasuo gánh team...")),
          const ListTile(title: Text("Sở thích:"), subtitle: Text("Chơi game, dạo phố, cà phê")),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () {}, child: const Text("Chỉnh sửa hồ sơ"))
        ],
      ),
    );
  }
}

// TAB 3: VÍ TIỀN (WALLET)
class WalletTab extends StatelessWidget {
  const WalletTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ví của tôi")),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.pinkAccent, borderRadius: BorderRadius.circular(15)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Số dư khả dụng", style: TextStyle(color: Colors.white70, fontSize: 16)),
                    SizedBox(height: 8),
                    Text("500,000 VNĐ", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () {}, // Gọi màn hình Nạp tiền
                  icon: const Icon(Icons.add),
                  label: const Text("Nạp tiền"),
                  style: ElevatedButton.styleFrom(foregroundColor: Colors.pink, backgroundColor: Colors.white),
                )
              ],
            ),
          ),
          const Padding(padding: EdgeInsets.all(16.0), child: Align(alignment: Alignment.centerLeft, child: Text("Lịch sử giao dịch", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)))),
          Expanded(
            child: ListView.builder(
              itemCount: 5,
              itemBuilder: (context, index) => ListTile(
                leading: const Icon(Icons.compare_arrows, color: Colors.green),
                title: const Text("Nạp tiền từ Momo"),
                subtitle: Text("Ngày: 08/03/2026"),
                trailing: const Text("+100,000đ", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              ),
            ),
          )
        ],
      ),
    );
  }
}

// TAB 4: CÀI ĐẶT (SETTINGS)
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_token');
    if (!context.mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const UserLoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Cài đặt")),
      body: ListView(
        children: [
          ListTile(leading: const Icon(Icons.language), title: const Text("Ngôn ngữ"), trailing: const Text("Tiếng Việt"), onTap: () {}),
          ListTile(leading: const Icon(Icons.format_size), title: const Text("Cỡ chữ"), trailing: const Text("Vừa"), onTap: () {}),
          const Divider(),
          ListTile(leading: const Icon(Icons.privacy_tip), title: const Text("Quyền riêng tư"), onTap: () {}),
          ListTile(leading: const Icon(Icons.description), title: const Text("Điều khoản sử dụng"), onTap: () {}),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Đăng xuất", style: TextStyle(color: Colors.red)),
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}