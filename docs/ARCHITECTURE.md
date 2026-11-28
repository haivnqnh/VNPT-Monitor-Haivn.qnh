# Kiến trúc VNPT Monitor Core

## 1. Mô hình phân lớp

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
Lệnh hệ thống / ubus / network interfaces
    ↓
ImmortalWrt / OpenWrt
```

## 2. Vai trò thư mục

| Thư mục | Vai trò |
|---|---|
| `web/` | Giao diện HTML, CSS, JavaScript |
| `cgi/` | CGI endpoint cung cấp dữ liệu |
| `bin/` | Collector, monitor, report, uplink và Telegram scripts |
| `lib/` | Module Internet, Wi-Fi, system, history, events, service quality, uplink |
| `config/` | Cấu hình runtime và cấu hình mẫu |
| `init.d/` | Dịch vụ khởi động rc.common/procd |
| `docs/` | Tài liệu cài đặt, cấu hình và vận hành |

## 3. Runtime root

```text
/overlay/vnpt-monitor/
├── bin/  cgi/  lib/  web/
├── config/
├── cache/
├── history/
├── log/
├── report/
├── run/
└── tmp/
```

## 4. Dịch vụ nền

- `vnpt-monitor` chạy `/overlay/vnpt-monitor/bin/monitord.sh`.
- `vnpt-telegramd` chạy `/overlay/vnpt-monitor/bin/telegramd-loop.sh`.

Hai init script sử dụng procd quản lý tiến trình và respawn.

## 5. Luồng dữ liệu

1. Tiến trình nền gọi module thu thập.
2. Module đọc cấu hình và gọi công cụ hệ thống/ubus.
3. Kết quả được ghi vào cache/runtime data.
4. CGI đọc dữ liệu đã tạo và trả JSON cho trình duyệt.
5. JavaScript cập nhật Dashboard.

## 6. Lựa chọn uplink

Module Uplink kiểm tra interface LAN trước. Nếu LAN không đáp ứng probe, hệ thống thử interface Wi-Fi/WWAN. Interface WWAN được ưu tiên phát hiện qua ubus và trường `l3_device`; interface cấu hình là fallback. Mục tiêu là ưu tiên LAN và chỉ fallback Wi-Fi khi LAN không khả dụng.

## 7. Nguyên tắc phát triển

- Giữ kiến trúc phân lớp hiện có.
- Không thay đổi module không liên quan.
- Review trước khi sửa; kiểm tra trước khi tuyên bố phát hành ổn định.
- Không đưa cache, log, report, token hoặc cấu hình cá nhân vào repository.
