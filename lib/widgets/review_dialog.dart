
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewDialog extends StatefulWidget {
  final int revieweeId; // ID của người được đánh giá
  final int? requestId; // ID của lịch hẹn (nếu có)

  const ReviewDialog({
    super.key, 
    required this.revieweeId, 
    this.requestId
  });

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  final String baseUrl = 'http://127.0.0.1:8000';
  
  int _rating = 5; // Mặc định 5 sao
  final TextEditingController _commentCtrl = TextEditingController();
  bool _isSubmitting = false;

  Future<void> _submitReview() async {
    setState(() => _isSubmitting = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userToken = prefs.getString('user_token');
      
      if (userToken == null) throw Exception("Chưa đăng nhập");

      final response = await http.post(
        Uri.parse('$baseUrl/api/reviews'),
        headers: {
          'Authorization': 'Bearer $userToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          "RequestID": widget.requestId,
          "RevieweeID": widget.revieweeId,
          "Rating": _rating,
          "Comment": _commentCtrl.text.trim(),
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 201) {
        Navigator.of(context).pop(true); // Trả về true báo hiệu thành công
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Cảm ơn bạn đã gửi đánh giá!"), backgroundColor: Colors.green)
        );
      } else {
        final error = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error['detail'] ?? "Lỗi gửi đánh giá"), backgroundColor: Colors.redAccent)
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Lỗi hệ thống: $e"))
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // Hàm tự build dãy sao không cần cài thêm thư viện
  Widget _buildStarRating() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        return IconButton(
          iconSize: 40,
          icon: Icon(
            index < _rating ? Icons.star : Icons.star_border,
            color: Colors.amber,
          ),
          onPressed: () {
            setState(() {
              _rating = index + 1;
            });
          },
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("Đánh giá trải nghiệm", textAlign: TextAlign.center),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Bạn chấm người này mấy sao?"),
            const SizedBox(height: 10),
            _buildStarRating(),
            const SizedBox(height: 20),
            TextField(
              controller: _commentCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Nhận xét của bạn (không bắt buộc)...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text("Hủy", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.lightBlue,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _isSubmitting ? null : _submitReview,
          child: _isSubmitting 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text("Gửi đánh giá", style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}