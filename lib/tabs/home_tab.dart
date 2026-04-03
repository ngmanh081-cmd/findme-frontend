import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data';
import '../profile_detail_screen.dart'; // Import trang chi tiết

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  // 🚀 NHỚ ĐỔI IP NÀY NẾU CHẠY TRÊN MÁY ẢO/ĐIỆN THOẠI THẬT
  final String baseUrl = 'http://127.0.0.1:8000'; 

  String _selectedGenderFilter = 'Tất cả';
  bool _isLoading = true;
  
  List<dynamic> _allProfiles = [];
  String _myGender = 'Khác'; 
  int? _myUserId; 

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userToken = prefs.getString('user_token');
      if (userToken == null) return;

      // 1. Lấy thông tin bản thân
      final myRes = await http.get(
        Uri.parse('$baseUrl/api/profiles/me'),
        headers: {'Authorization': 'Bearer $userToken'},
      );
      if (myRes.statusCode == 200) {
        final myData = json.decode(myRes.body);
        _myGender = myData['Gender'] ?? 'Khác';
        _myUserId = myData['UserID']; 
      }

      // 2. Lấy danh sách toàn bộ hồ sơ
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final profilesRes = await http.get(
        Uri.parse('$baseUrl/api/profiles?limit=100&t=$timestamp'),
        headers: {'Authorization': 'Bearer $userToken'}, 
      );
      
      if (profilesRes.statusCode == 200) {
        final List<dynamic> data = json.decode(profilesRes.body);
        
        setState(() {
          if (_myUserId != null) {
            _allProfiles = data.where((p) => p['UserID'].toString() != _myUserId.toString()).toList();
          } else {
            _allProfiles = data;
          }
        });
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi Server: ${profilesRes.statusCode}")));
      }
    } catch (e) {
      debugPrint("Lỗi tải danh sách: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filteredProfiles {
    if (_selectedGenderFilter == 'Tất cả') return _allProfiles;
    
    return _allProfiles.where((p) {
      String pGender = p['Gender'] ?? 'Khác';
      if (_selectedGenderFilter == 'Cùng giới') {
        return pGender == _myGender;
      } else if (_selectedGenderFilter == 'Khác giới') {
        if (_myGender == 'Khác' || pGender == 'Khác') return true; 
        return pGender != _myGender;
      }
      return true;
    }).toList();
  }

  // 🚀 ĐÃ SỬA: Xử lý cả Base64 cũ và Link URL mới
  Widget _buildAvatar(String? imageSource) {
    if (imageSource == null || imageSource.isEmpty) {
      return Container(color: Colors.grey[200], child: const Icon(Icons.person, size: 80, color: Colors.grey));
    }
    
    // Nếu là Base64 cũ (bắt đầu bằng data:image...)
    if (imageSource.startsWith('data:image')) {
      try {
        final pureBase64 = imageSource.split(',').last;
        final Uint8List bytes = base64Decode(pureBase64);
        return Image.memory(bytes, fit: BoxFit.cover, width: double.infinity, height: double.infinity);
      } catch (e) {
        return Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 80, color: Colors.grey));
      }
    } 
    // Nếu là đường dẫn mạng mới tải lên qua Multer (/uploads/...)
    else {
      String fullUrl = imageSource.startsWith('http') ? imageSource : '$baseUrl$imageSource';
      return Image.network(
        fullUrl, 
        fit: BoxFit.cover, 
        width: double.infinity, 
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
           return Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 80, color: Colors.grey));
        },
      );
    }
  }

  Icon _getGenderIcon(String gender) {
    if (gender == 'Nam') return const Icon(Icons.male, color: Colors.blueAccent, size: 22);
    if (gender == 'Nữ') return const Icon(Icons.female, color: Colors.pinkAccent, size: 22);
    return const Icon(Icons.transgender, color: Colors.purpleAccent, size: 22);
  }

  @override
  Widget build(BuildContext context) {
    final displayList = _filteredProfiles;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("FindMe", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, letterSpacing: 1.2)),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['Tất cả', 'Cùng giới', 'Khác giới'].map((filter) {
                  bool isSelected = _selectedGenderFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ChoiceChip(
                      label: Text(filter, style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                      selected: isSelected,
                      selectedColor: Colors.lightBlue[400],
                      backgroundColor: Colors.white,
                      elevation: isSelected ? 3 : 0,
                      onSelected: (bool selected) {
                        setState(() => _selectedGenderFilter = filter);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.lightBlue))
        : displayList.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 10),
                  const Text("Chưa tìm thấy ai phù hợp!", style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchData, 
              color: Colors.lightBlue,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                itemCount: displayList.length,
                itemBuilder: (context, index) {
                  final profile = displayList[index];
                  final cardHeight = MediaQuery.of(context).size.height * 0.70;

                  return Container(
                    height: cardHeight,
                    margin: const EdgeInsets.only(bottom: 24), 
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5))
                      ]
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildAvatar(profile['Avatar']),
                          Positioned(
                            bottom: 0, left: 0, right: 0,
                            child: Container(
                              height: cardHeight * 0.45,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [Colors.black.withOpacity(0.9), Colors.transparent]
                                )
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 20, left: 20, right: 20,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      "${profile['PricePerHour']}đ/h", 
                                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: 1)
                                    ),
                                    const SizedBox(width: 12),
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                                      child: _getGenderIcon(profile['Gender'] ?? 'Khác'),
                                    )
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  profile['Bio'] ?? "Xin chào, hãy thuê tôi nhé!",
                                  maxLines: 3, 
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: ElevatedButton(
                                    onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => ProfileDetailScreen(profile: profile), 
                                            ),
                                          );
                                        },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.lightBlue,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                    child: const Text("XEM CHI TIẾT", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                  ),
                                )
                              ],
                            ),
                          ),
                          Positioned(
                            top: 16, right: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(20)),
                              child: const Row(
                                children: [
                                  Icon(Icons.circle, color: Colors.greenAccent, size: 12),
                                  SizedBox(width: 6),
                                  Text("Sẵn sàng", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))
                                ],
                              ),
                            ),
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