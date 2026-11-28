# Khắc phục sự cố

## 1. Installer báo thiếu lệnh

Installer kiểm tra `sh awk sed grep cut head tail date sleep logger curl ping ip ubus jsonfilter iw nslookup`.

```sh
for c in sh awk sed grep cut head tail date sleep logger curl ping ip ubus jsonfilter iw nslookup; do
    command -v "$c" >/dev/null 2>&1 || echo "THIEU: $c"
done
```

Bổ sung dependency phù hợp firmware và kiến trúc thiết bị. Installer không tự cài package.

## 2. Dashboard không mở

```sh
ls -l /www/vnpt-monitor
ls -l /www/cgi-bin/dashboard.sh
```

Đường dẫn web dự kiến là `/www/vnpt-monitor -> /overlay/vnpt-monitor/web`. CGI endpoint được liên kết từ `/www/cgi-bin/` tới `/overlay/vnpt-monitor/cgi/`.

Kiểm tra cấu hình uHTTPd, quyền thực thi CGI và log hệ thống. Sao lưu trước khi thay đổi cấu hình uHTTPd.

## 3. Dashboard thiếu dữ liệu

```sh
/etc/init.d/vnpt-monitor status
ls -l /overlay/vnpt-monitor/cache/
```

Kiểm tra file `monitor.conf` và các lệnh phụ thuộc như `curl`, `ping`, `ip`, `ubus`, `jsonfilter`, `iw`.

## 4. Telegram không phản hồi

- Xác nhận `TG_ENABLE=1`.
- Kiểm tra token và chat ID.
- Kiểm tra Internet/DNS từ router.
- Kiểm tra `/etc/init.d/vnpt-telegramd status`.
- Không chia sẻ token nơi công khai.

## 5. AUTO không chọn được uplink

```sh
cat /overlay/vnpt-monitor/config/testpath.conf
cat /overlay/vnpt-monitor/config/service-quality.conf
ubus call network.interface.wwan status
ip -4 route show default
```

Mã nguồn ưu tiên lấy interface WWAN thực tế qua ubus, sau đó mới dùng interface fallback. Kiểm tra interface có địa chỉ IPv4, route và khả năng ping đích probe.

## 6. Installer báo xung đột đường dẫn

Installer từ chối ghi đè một số file hoặc symlink web/CGI đã tồn tại không đúng đích. Dừng cài đặt, xác định thành phần đang sở hữu đường dẫn. Không xóa file/symlink khi chưa rõ nguồn gốc.

## 7. Thông tin cần cung cấp khi yêu cầu hỗ trợ

- Model router, phiên bản ImmortalWrt/OpenWrt và kiến trúc.
- Nội dung VERSION.
- Thông báo lỗi đã loại bỏ thông tin nhạy cảm.
- Trạng thái dịch vụ và các đường dẫn liên quan.

Không gửi backup router, mật khẩu, Telegram Token, Chat ID hoặc dữ liệu cá nhân.
