# VNPT Monitor Core

**Hệ thống giám sát và đánh giá chất lượng kết nối Internet trên router ImmortalWrt/OpenWrt.**

- **Phiên bản nền tảng:** v5.1.2-STABLE
- **Nền tảng mục tiêu:** ImmortalWrt / OpenWrt
- **Môi trường chạy:** BusyBox ash / POSIX Shell, uhttpd CGI
- **Trạng thái:** Công bố mã nguồn nền tảng. Việc cài đặt trên router sạch chưa được kiểm chứng độc lập.

## 1. Giới thiệu

VNPT Monitor Core là dự án xây dựng hệ thống giám sát hoạt động kết nối Internet và một số chỉ số chất lượng mạng ngay trên router chạy ImmortalWrt/OpenWrt.

Mục tiêu của dự án là hỗ trợ người quản trị theo dõi trạng thái đường truyền, nhận biết bất thường, xem thông tin Wi-Fi và tra cứu lịch sử giám sát; từ đó có thêm dữ liệu phục vụ kiểm tra, đánh giá và xử lý sự cố mạng.

## 2. Các chức năng chính

- Theo dõi trạng thái kết nối Internet và kiểm tra khả năng truy cập các dịch vụ.
- Thu thập một số chỉ số chất lượng kết nối và Wi-Fi.
- Hỗ trợ lựa chọn đường kết nối LAN/Wi-Fi và hiển thị thông tin uplink được sử dụng.
- Giao diện Dashboard để xem thông tin giám sát.
- Các CGI phục vụ truy xuất dữ liệu, lịch sử và sự kiện.
- Hỗ trợ gửi thông báo qua Telegram khi được cấu hình.

*Chức năng cụ thể phụ thuộc phiên bản mã nguồn, cấu hình và khả năng hỗ trợ của thiết bị.*

## 3. Kiến trúc hệ thống

```text
Trình duyệt
    ↓
   CGI
    ↓
 Collector
    ↓
Thư viện lõi (Core Libraries)
    ↓
Hệ điều hành ImmortalWrt / OpenWrt
```

Dự án định hướng giữ kiến trúc phân lớp, tách giao diện, xử lý CGI, thu thập dữ liệu, thư viện lõi và hệ điều hành.

## 4. Tài liệu

- [Hướng dẫn cài đặt](docs/INSTALL.md)
- [Hướng dẫn cấu hình](docs/CONFIGURATION.md)
- [Cấu hình thông báo Telegram](docs/TELEGRAM.md)
- [Xử lý sự cố thường gặp](docs/TROUBLESHOOTING.md)

Các tài liệu sẽ tiếp tục được hoàn thiện theo mã nguồn và kết quả triển khai thực tế.

## 5. Yêu cầu bảo mật

- Chỉ sử dụng các tệp cấu hình mẫu làm cơ sở cấu hình.
- Tự tạo và nhập Telegram Bot Token, Chat ID của cá nhân trên router.
- **Không đưa lên GitHub** token thật, mật khẩu, URL thuê bao riêng, thông tin truy cập, bản sao lưu router, log vận hành hoặc dữ liệu mạng có thể nhận diện cá nhân.
- Trước khi công khai bất kỳ tệp cấu hình nào, cần kiểm tra và loại bỏ thông tin nhạy cảm.

## 6. Phạm vi mã nguồn và khả năng khôi phục

Repository này lưu trữ mã nguồn dự án và tài liệu triển khai; **không phải bản sao lưu toàn bộ router**. Firmware, cấu hình riêng theo thiết bị, các gói phụ thuộc và thông tin kết nối cá nhân cần được chuẩn bị riêng.

Khả năng cài đặt/khôi phục phụ thuộc model router, phiên bản ImmortalWrt, kiến trúc phần cứng, các gói phụ thuộc và cấu hình thực tế. Không nên mặc định mọi router cùng tên model đều tương thích hoàn toàn.

## 7. Giấy phép

Dự án được công bố theo giấy phép MIT. Xem [LICENSE](LICENSE).
