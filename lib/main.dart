import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:async';

// Tùy thuộc vào cấu trúc thư mục của bạn, hãy giữ nguyên các import này
import 'admin/admin_dashboard.dart';
import 'tabs/home_tab.dart';
import 'tabs/profile_tab.dart';
import 'tabs/wallet_tab.dart';
import 'tabs/settings_tab.dart';
import 'tabs/message_tab.dart';
import 'tabs/appointments_tab.dart';

void main() => runApp(const FindMeApp());

class FindMeApp extends StatelessWidget {
  const FindMeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FindMe - Connect',
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        primaryColor: Colors.lightBlue[300],
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.lightBlue),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.lightBlue,
          elevation: 0.5,
        ),
        fontFamily: 'Roboto',
      ),
      home: const UserLoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
// ==========================================
// MÀN HÌNH QUÊN MẬT KHẨU (HOÀN CHỈNH)
// ==========================================
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  
  bool _isLoading = false;
  bool _isOtpSent = false; // Trạng thái kiểm tra xem đã gửi OTP chưa

  // GỌI API: YÊU CẦU GỬI OTP
  Future<void> _requestOTP() async {
    if (_emailCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập Email")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({"Email": _emailCtrl.text}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() => _isOtpSent = true);
        
        // Hiện thông báo kèm mã OTP (dành cho mục đích Test)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Mã OTP của bạn là: ${data['test_otp']}"), 
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 10),
          )
        );
      } else {
        final data = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['detail'] ?? "Lỗi xảy ra")));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi kết nối máy chủ")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // GỌI API: XÁC NHẬN ĐẶT LẠI MẬT KHẨU
  Future<void> _resetPassword() async {
    if (_otpCtrl.text.isEmpty || _newPassCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập OTP và Mật khẩu mới")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          "Email": _emailCtrl.text,
          "OTP": _otpCtrl.text,
          "NewPassword": _newPassCtrl.text
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đổi mật khẩu thành công! Hãy đăng nhập lại."), backgroundColor: Colors.green));
        Navigator.pop(context); // Trở về trang Đăng nhập
      } else {
        final data = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['detail'] ?? "Lỗi xác nhận OTP")));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi kết nối máy chủ")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Khôi phục mật khẩu'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_reset_rounded, size: 80, color: Colors.lightBlue[400]),
                const SizedBox(height: 20),
                Text(_isOtpSent ? "Nhập mã xác nhận" : "Tìm tài khoản", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.lightBlue)),
                const SizedBox(height: 10),
                Text(
                  _isOtpSent 
                    ? "Mã OTP gồm 6 chữ số đã được gửi đến email của bạn." 
                    : "Nhập email đã đăng ký để nhận mã khôi phục mật khẩu.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 30),

                // Ô nhập Email (Sẽ khóa lại nếu đã gửi OTP thành công)
                TextField(
                  controller: _emailCtrl, 
                  keyboardType: TextInputType.emailAddress, 
                  enabled: !_isOtpSent, // Vô hiệu hóa khi đã gửi OTP
                  decoration: InputDecoration(
                    labelText: 'Email của bạn', 
                    prefixIcon: const Icon(Icons.email, color: Colors.lightBlue), 
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))
                  )
                ),
                
                // NẾU ĐÃ GỬI OTP -> HIỆN FORM OTP VÀ MẬT KHẨU MỚI
                if (_isOtpSent) ...[
                  const SizedBox(height: 15),
                  TextField(
                    controller: _otpCtrl, 
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Mã OTP (6 số)', 
                      prefixIcon: const Icon(Icons.pin, color: Colors.lightBlue), 
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))
                    )
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _newPassCtrl, 
                    obscureText: true, 
                    decoration: InputDecoration(
                      labelText: 'Mật khẩu mới', 
                      prefixIcon: const Icon(Icons.lock, color: Colors.lightBlue), 
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))
                    )
                  ),
                ],
                
                const SizedBox(height: 25),

                // Nút Xử lý (Thay đổi text và hàm gọi tùy theo trạng thái)
                SizedBox(
                  width: double.infinity, height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : (_isOtpSent ? _resetPassword : _requestOTP),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightBlue[400],
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: _isLoading 
                        ? const CircularProgressIndicator(color: Colors.white) 
                        : Text(_isOtpSent ? "ĐẶT LẠI MẬT KHẨU" : "GỬI MÃ OTP", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                
                if (_isOtpSent) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => setState(() => _isOtpSent = false),
                    child: const Text("Gửi lại mã / Nhập email khác", style: TextStyle(color: Colors.grey)),
                  )
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }
}
// ==========================================
// MÀN HÌNH ĐĂNG NHẬP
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
        body: json.encode({"Email": _emailCtrl.text.trim(), "Password": _passCtrl.text.trim()}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_token', data['access_token']);
        
        final String userRole = data['role'] ?? 'User';
        
        if (!mounted) return;
        
        if (userRole == 'Admin') {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AdminDashboard()));
        } else {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MainDashboard()));
        }
      } else {
        // 🚀 ĐÃ SỬA: ĐỌC LỖI TỪ BACKEND GỬI VỀ
        if (!mounted) return;
        
        String errorMessage = "Sai tài khoản hoặc mật khẩu"; // Mặc định
        try {
          final errorData = json.decode(response.body);
          if (errorData['detail'] != null) {
            errorMessage = errorData['detail'];
          }
        } catch (e) {
          debugPrint("Không parse được lỗi: $e");
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 4), // Hiển thị lâu hơn 1 chút để user kịp đọc
          )
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi kết nối máy chủ"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.handshake_rounded, size: 90, color: Colors.lightBlue[400]),
                const SizedBox(height: 10),
                const Text("FindMe", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.lightBlue)),
                const SizedBox(height: 5),
                const Text("Đăng nhập để kết nối", style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 40),
                
                TextField(
                  controller: _emailCtrl, 
                  decoration: InputDecoration(
                    labelText: 'Email', 
                    prefixIcon: const Icon(Icons.email, color: Colors.lightBlue),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  )
                ),
                const SizedBox(height: 15),
                
                TextField(
                  controller: _passCtrl, 
                  obscureText: true, 
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu', 
                    prefixIcon: const Icon(Icons.lock, color: Colors.lightBlue),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  )
                ),
                const SizedBox(height: 25),
                
                SizedBox(
                  width: double.infinity, height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightBlue[400],
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: _isLoading 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text("ĐĂNG NHẬP", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 15),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () {
                        // Điều hướng sang trang Quên Mật Khẩu
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()));
                      },
                      child: const Text("Quên mật khẩu?", style: TextStyle(color: Colors.lightBlue)),
                    ),
                    TextButton(
                      onPressed: () {
                        // Điều hướng sang trang Đăng ký
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const UserRegisterScreen()));
                      },
                      child: const Text("Đăng ký ngay", style: TextStyle(color: Colors.lightBlue, fontWeight: FontWeight.bold)),
                    ),
                  ],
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
// MÀN HÌNH ĐĂNG KÝ
// ==========================================
class UserRegisterScreen extends StatefulWidget {
  const UserRegisterScreen({super.key});

  @override
  State<UserRegisterScreen> createState() => _UserRegisterScreenState();
}

class _UserRegisterScreenState extends State<UserRegisterScreen> {
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _isLoading = false;

  Future<void> _register() async {
    if (_passCtrl.text != _confirmPassCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mật khẩu xác nhận không khớp!")));
      return;
    }

    if (_usernameCtrl.text.isEmpty || _emailCtrl.text.isEmpty || _passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập đầy đủ thông tin")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          "Username": _usernameCtrl.text,
          "Email": _emailCtrl.text,
          "Password": _passCtrl.text,
          "Role": "User"
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đăng ký thành công! Vui lòng đăng nhập.")));
        Navigator.pop(context);
      } else {
        final data = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['detail'] ?? "Lỗi đăng ký")));
      }
    } catch (e) {
       if (!mounted) return;
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi kết nối đến máy chủ")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đăng ký tài khoản'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.person_add_alt_1_rounded, size: 80, color: Colors.lightBlue[400]),
                const SizedBox(height: 20),
                const Text("Tạo tài khoản mới", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.lightBlue)),
                const SizedBox(height: 30),

                TextField(controller: _usernameCtrl, decoration: InputDecoration(labelText: 'Tên hiển thị', prefixIcon: const Icon(Icons.person, color: Colors.lightBlue), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
                const SizedBox(height: 15),
                TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: 'Email', prefixIcon: const Icon(Icons.email, color: Colors.lightBlue), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
                const SizedBox(height: 15),
                TextField(controller: _passCtrl, obscureText: true, decoration: InputDecoration(labelText: 'Mật khẩu', prefixIcon: const Icon(Icons.lock, color: Colors.lightBlue), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
                const SizedBox(height: 15),
                TextField(controller: _confirmPassCtrl, obscureText: true, decoration: InputDecoration(labelText: 'Xác nhận mật khẩu', prefixIcon: const Icon(Icons.lock_outline, color: Colors.lightBlue), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity, height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightBlue[400],
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("ĐĂNG KÝ", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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

// MÀN HÌNH CHÍNH (DASHBOARD CÓ RADAR)
// ==========================================
class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _currentIndex = 0;
  Timer? _notiTimer;
  final Set<int> _notifiedRequestIds = {};

  final List<Widget> _screens = [
    const HomeTab(),            // 0: Khám phá
    const MessagesTab(),        // 1: Tin nhắn
    const AppointmentsTab(),    // 2: Lịch hẹn
    const ProfileTab(),         // 3: Hồ sơ
    const WalletTab(),          // 4: Ví tiền
    const SettingsTab(),        // 5: Cài đặt (Không có trong BottomNavBar nhưng vẫn giữ ở đây)
  ];

  @override
  void initState() {
    super.initState();
    _initRadar();
  }

  @override
  void dispose() {
    _notiTimer?.cancel();
    super.dispose();
  }

  Future<void> _initRadar() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token');
    if (token == null) return;

    _notiTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _scanForNewRequests(token);
    });
    _scanForNewRequests(token); 
  }

  Future<void> _scanForNewRequests(String token) async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/rent/my-requests'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        final List<dynamic> requests = json.decode(res.body);
        for (var req in requests) {
          if (req['AmISender'] == false && req['Status'] == 'PENDING') {
            int reqId = req['RequestID'];
            if (!_notifiedRequestIds.contains(reqId)) {
              _notifiedRequestIds.add(reqId); 
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.notifications_active, color: Colors.white),
                      const SizedBox(width: 10),
                      Expanded(child: Text("Yêu cầu thuê mới từ ${req['SenderName'] ?? 'Ai đó'}!")),
                    ],
                  ),
                  backgroundColor: Colors.green[600],
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 8),
                  action: SnackBarAction(
                    label: 'XEM NGAY',
                    textColor: Colors.yellow,
                    onPressed: () => setState(() => _currentIndex = 2),
                  ),
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Lỗi radar quét yêu cầu: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: Colors.lightBlue[600],
        unselectedItemColor: Colors.grey[400],
        selectedFontSize: 12,
        unselectedFontSize: 12,
        elevation: 10,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.explore), label: "Khám phá"),
          BottomNavigationBarItem(icon: Icon(Icons.message), label: "Tin nhắn"),
          BottomNavigationBarItem(icon: Icon(Icons.event_available), label: "Lịch hẹn"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Hồ sơ"),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: "Ví"),
          // 🚀 THÊM DÒNG NÀY ĐỂ HIỂN THỊ TAB SETTING
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Cài đặt"), 
        ],
      ),
    );
  }
}