# Khắc phục sự cố

## Dashboard không mở

- Kiểm tra symlink `/www/vnpt-monitor` trỏ tới `/overlay/vnpt-monitor/web`.
- Kiểm tra các symlink CGI trong `/www/cgi-bin/` trỏ tới `/overlay/vnpt-monitor/cgi/`.
- Kiểm tra `uhttpd.main.home='/www'` và `uhttpd.main.cgi_prefix='/cgi-bin'`.
- Kiểm tra quyền thực thi các CGI và log hệ thống.

## Dashboard báo thiếu dữ liệu

- Kiểm tra `/etc/init.d/vnpt-monitor status`.
- Kiểm tra cấu hình `/overlay/vnpt-monitor/config/monitor.conf`.
- Kiểm tra các lệnh phụ thuộc như `curl`, `ping`, `ip`, `ubus`, `jsonfilter`, `iw`.

## Telegram không phản hồi

- Xác nhận `TG_ENABLE=1`, token và chat ID đúng.
- Kiểm tra DNS/Internet từ router.
- Kiểm tra `/etc/init.d/vnpt-telegramd status` và log hệ thống.
- Không đăng token bot lên nơi công khai.

## AUTO không chọn được uplink

- Kiểm tra interface LAN trong `testpath.conf` và `service-quality.conf`.
- Kiểm tra `ubus call network.interface.wwan status` có trả về `l3_device` khi Wi-Fi uplink đang kết nối.
- Kiểm tra route, địa chỉ IPv4 và khả năng truy cập URL probe.
