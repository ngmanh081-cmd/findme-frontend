### 2. File README.md cho Repository Frontend (Flutter)

markdown
# FindMe Frontend - Flutter Application

Day la ma nguon ung dung di dong FindMe, duoc phat trien bang Flutter. Ung dung cho phep nguoi dung dang nhap, dang ky, khoi phuc mat khau, gui yeu cau thue ban be va quan ly thong bao theo thoi gian thuc qua he thong radar.

## Cong nghe su dung
* Framework: Flutter
* Ngôn ngữ: Dart
* Giao tiếp mạng: thư viện `http`
* Lưu trữ cục bộ: thư viện `shared_preferences`

## Yeu cau he thong
* Flutter SDK (phiên bản 3.x trở lên)
* Android Studio hoặc Visual Studio Code (đã cài đặt Flutter extension)
* Thiết bị di động thật hoặc máy ảo (Emulator/Simulator)

## Huong dan cai dat va khoi chay

### 1. Cai dat ma nguon
Mở terminal và chạy lệnh sau để tải dự án:

git bash
git clone [https://github.com/ngmanh081-cmd/findme-frontend.git](https://github.com/ngmanh081-cmd/findme-frontend.git)
cd findme-frontend
flutter pub get
2. Cau hinh dia chi IP ket noi API
Theo mặc định, ứng dụng đang được cấu hình gọi API tới http://127.0.0.1:8000. Tùy thuộc vào môi trường chạy, bạn cần thay đổi địa chỉ này trong mã nguồn (ví dụ: trong file main.dart hoặc các file service).

Nếu chạy trên máy ảo Android (Emulator) cùng máy tính với server: Thay 127.0.0.1 thành 10.0.2.2.

Nếu chạy trên thiết bị thật: Mở terminal máy tính (nơi đang chạy Backend), gõ ipconfig (Windows) hoặc ifconfig (macOS/Linux) để lấy địa chỉ IPv4 (ví dụ: 192.168.1.x). Thay 127.0.0.1 thành địa chỉ IPv4 này. Điện thoại và máy tính phải dùng chung một mạng Wi-Fi.
(Toi chi dang test tren trinh duyet thoi nhe)
3. Khoi chay ung dung
Đảm bảo bạn đã mở máy ảo hoặc cắm thiết bị thật, sau đó chạy lệnh:

Bash
flutter run
