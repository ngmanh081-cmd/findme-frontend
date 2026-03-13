import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart'; 

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_token');
    if (!context.mounted) return;
    Navigator.pushReplacement(
      context, 
      MaterialPageRoute(builder: (context) => const UserLoginScreen())
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("FindMe", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, letterSpacing: 1.2)),
        centerTitle: true,
        elevation: 0.5,
      ),
      body: ListView(
        children: [
          ListTile(leading: const Icon(Icons.language, color: Colors.lightBlue), title: const Text("Ngôn ngữ"), trailing: const Text("Tiếng Việt"), onTap: () {}),
          ListTile(leading: const Icon(Icons.format_size, color: Colors.lightBlue), title: const Text("Cỡ chữ"), trailing: const Text("Vừa"), onTap: () {}),
          const Divider(height: 30),
          ListTile(leading: const Icon(Icons.privacy_tip, color: Colors.lightBlue), title: const Text("Quyền riêng tư"), onTap: () {}),
          ListTile(leading: const Icon(Icons.description, color: Colors.lightBlue), title: const Text("Điều khoản sử dụng"), onTap: () {}),
          const Divider(height: 30),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8), 
              decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(10)), 
              child: const Icon(Icons.logout, color: Colors.red)
            ),
            title: const Text("Đăng xuất", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}