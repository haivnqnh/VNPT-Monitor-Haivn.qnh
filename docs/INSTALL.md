# Hướng dẫn cài đặt

## Trước khi cài

1. Xác nhận thiết bị chạy ImmortalWrt/OpenWrt và có uHTTPd CGI.
2. Sao lưu thư mục `/overlay/vnpt-monitor`, hai init script và các symlink `/www` hiện tại.
3. Giải nén package đầy đủ, không chỉ chép riêng `install.sh`.

## Cài đặt

```sh
cd /đường-dẫn-thư-mục-package
sh ./install.sh
```

Installer yêu cầu quyền root. Nó cài mã vào `/overlay/vnpt-monitor`, tạo cấu hình mặc định nếu chưa có, cài hai init script và tạo symlink cho web/5 CGI endpoint. Không thay đổi cấu hình uHTTPd.

## Sau cài đặt

- Kiểm tra `/overlay/vnpt-monitor/config/`.
- Kiểm tra hai dịch vụ bằng `/etc/init.d/vnpt-monitor status` và `/etc/init.d/vnpt-telegramd status`.
- Mở `http://IP_ROUTER/vnpt-monitor/`.
- Nếu trang không tải, kiểm tra quyền CGI, symlink và log hệ thống.

## Lưu ý

Đây là package chưa được kiểm thử trên router sạch. Cần thử trên thiết bị dự phòng trước khi triển khai diện rộng.
