# VNPT Monitor Core

**Hệ thống giám sát và đánh giá chất lượng kết nối Internet trên router ImmortalWrt/OpenWrt.**

- **Phiên bản package:** v5.1.2-STABLE
- **Nền tảng mục tiêu:** ImmortalWrt / OpenWrt
- **Môi trường chạy:** BusyBox ash / POSIX Shell, uHTTPd CGI
- **Trạng thái package:** Packaging Draft – Not Production Verified

## 1. Giới thiệu

VNPT Monitor Core là dự án xây dựng hệ thống giám sát kết nối Internet và một số chỉ số chất lượng mạng ngay trên router chạy ImmortalWrt/OpenWrt.

Mục tiêu là hỗ trợ người quản trị theo dõi trạng thái đường truyền, nhận biết bất thường, xem thông tin Wi-Fi và tra cứu lịch sử giám sát; từ đó có thêm dữ liệu phục vụ kiểm tra, đánh giá và xử lý sự cố mạng.

## 2. Chức năng chính

- Theo dõi trạng thái kết nối Internet và kiểm tra khả năng truy cập dịch vụ.
- Thu thập một số chỉ số chất lượng kết nối và Wi-Fi.
- Hỗ trợ lựa chọn đường kết nối LAN/Wi-Fi và ghi nhận uplink được sử dụng.
- Dashboard, CGI, History và Events.
- Đánh giá chất lượng dịch vụ trong nước và quốc tế.
- Hỗ trợ thông báo/điều khiển qua Telegram khi được cấu hình.

*Chức năng hiển thị phụ thuộc dữ liệu, cấu hình và khả năng hỗ trợ của thiết bị.*

## 3. Kiến trúc

```text
Trình duyệt
    ↓
Giao diện Web
    ↓
uHTTPd / CGI
    ↓
Collector và tiến trình nền
    ↓
Core Libraries
    ↓
ImmortalWrt / OpenWrt
```

## 4. Tài liệu hướng dẫn

- [Cài đặt](docs/INSTALL.md)
- [Cấu hình](docs/CONFIGURATION.md)
- [Hướng dẫn sử dụng](docs/USER_GUIDE.md)
- [Telegram](docs/TELEGRAM.md)
- [Khắc phục sự cố](docs/TROUBLESHOOTING.md)
- [Kiến trúc hệ thống](docs/ARCHITECTURE.md)
- [Nền tảng và phần cứng](docs/HARDWARE.md)

## 5. Lựa chọn uplink

Mã nguồn Uplink được thiết kế ưu tiên interface LAN; khi LAN không đáp ứng probe, hệ thống thử interface Wi-Fi/WWAN. Interface WWAN thực tế được ưu tiên phát hiện qua ubus (`network.interface.wwan`, trường `l3_device`), sau đó mới dùng giá trị fallback trong cấu hình.

## 6. Lưu ý về phiên bản mã nguồn

File `VERSION` xác định tên package là **v5.1.2-STABLE** và trạng thái package là **Packaging Draft - Not Production Verified**. Một số chú thích trong mã nguồn và giao diện có nhãn phiên bản khác nhau. Các nhãn này chưa được đồng bộ trong lần công bố này; không nên suy diễn rằng chúng là phiên bản phát hành độc lập.

## 7. Bảo mật

- Chỉ sử dụng file cấu hình mẫu làm cơ sở cấu hình.
- Tự tạo và nhập Telegram Bot Token, Chat ID riêng trên router.
- **Không đưa lên GitHub** token thật, mật khẩu, URL thuê bao riêng, thông tin truy cập, bản sao lưu router, log vận hành hoặc dữ liệu mạng có thể nhận diện cá nhân.
- Không công khai file cấu hình runtime.

## 8. Phạm vi repository

Repository lưu trữ mã nguồn package và tài liệu; **không phải bản sao lưu toàn bộ router**. Firmware, cấu hình riêng theo thiết bị và các dependency cần được chuẩn bị phù hợp với từng thiết bị.

## 9. Giấy phép

Dự án được công bố theo giấy phép MIT. Xem [LICENSE](LICENSE).


## 10. Hồ sơ sáng kiến năm 2026

Bộ hồ sơ dự thảo được lưu trong thư mục [innovation-2026](innovation-2026/):

- [Đề xuất sáng kiến](innovation-2026/DE_XUAT_SANG_KIEN.md)
- [Mô tả giải pháp theo Phụ lục 01](innovation-2026/MO_TA_GIAI_PHAP.md)
- [Danh mục minh chứng cần thu thập](innovation-2026/MINH_CHUNG.md)
- [Biểu mẫu đánh giá hiệu quả áp dụng](innovation-2026/HIEU_QUA_AP_DUNG.md)

Các nội dung cần tác giả xác nhận được để trong ngoặc vuông hoặc ghi rõ là cần bổ sung. Không sử dụng số liệu hiệu quả giả định làm kết quả thực tế.
