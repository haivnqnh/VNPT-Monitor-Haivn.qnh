# Nền tảng và phần cứng

## 1. Nền tảng mục tiêu

Mã nguồn hướng tới router chạy ImmortalWrt/OpenWrt với:

- BusyBox ash hoặc POSIX shell.
- uHTTPd có CGI.
- rc.common/procd cho dịch vụ nền.
- Các công cụ hệ thống được installer kiểm tra.

## 2. Lệnh phụ thuộc

Installer kiểm tra các lệnh:

`sh`, `awk`, `sed`, `grep`, `cut`, `head`, `tail`, `date`, `sleep`, `logger`, `curl`, `ping`, `ip`, `ubus`, `jsonfilter`, `iw`, `nslookup`.

Tên gói cung cấp các lệnh này có thể khác theo firmware, phiên bản và kiến trúc. Đối chiếu feeds/package list của thiết bị; không cài package nhị phân dành cho kiến trúc khác.

## 3. Tài nguyên

Dung lượng lưu trữ cần đủ cho mã nguồn, cache, lịch sử, log và report. CPU/RAM cần đáp ứng đồng thời tiến trình giám sát và các dịch vụ mạng khác.

Repository chưa định nghĩa một cấu hình phần cứng tối thiểu chung. Khi triển khai cần căn cứ model, kiến trúc CPU, flash/RAM và phiên bản firmware thực tế.

## 4. Thông tin nên ghi nhận

- Hãng/model router.
- Phiên bản ImmortalWrt/OpenWrt và kiến trúc.
- RAM/flash.
- Interface LAN và interface Wi-Fi client/WWAN.
- Các dependency hiện có.
- Trạng thái dịch vụ và khả năng truy cập Dashboard.

## 5. Khác biệt interface

Tên interface Wi-Fi có thể khác nhau. Mã nguồn ưu tiên phát hiện WWAN L3 device qua ubus, sau đó mới dùng giá trị fallback. Không mặc định `phy0-sta0` hoặc `phy1-sta0` đúng cho mọi router.
