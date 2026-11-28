# Hướng dẫn cấu hình

Các file hậu tố `.example` là cấu hình mẫu. Installer chỉ sao chép chúng thành file cấu hình thực tế khi file đích chưa tồn tại.

Thư mục cấu hình runtime: `/overlay/vnpt-monitor/config/`.

## 1. monitor.conf

File thực tế: `/overlay/vnpt-monitor/config/monitor.conf`.

| Nhóm | Tham số tiêu biểu | Ý nghĩa |
|---|---|---|
| Chu kỳ/lịch sử | `INTERVAL`, `KEEP_HISTORY`, `HISTORY_ENABLE`, `HISTORY_MAX` | Chu kỳ thu thập và giới hạn lịch sử |
| Kết nối | `PING_TARGET`, `DNS_TARGET`, `HTTP_TARGET` | Đích kiểm tra Internet |
| Dịch vụ | `CLOUDFLARE_TARGET`, `GOOGLE_TARGET`, `FACEBOOK_TARGET`, `TIKTOK_TARGET` | URL kiểm tra dịch vụ |
| Ngưỡng | `LATENCY_WARNING`, `LATENCY_CRITICAL`, `LOSS_WARNING`, `LOSS_CRITICAL` | Ngưỡng độ trễ và mất gói |
| Wi-Fi | `WIFI_INTERFACE`, `WIFI_TX_WARNING`, `WIFI_RX_WARNING` | Interface và ngưỡng Wi-Fi |
| Telegram | `TG_ENABLE`, `TG_BOT_TOKEN`, `TG_CHAT_ID` | Bật/tắt và thông tin nhận thông báo |
| Dashboard | `DASHBOARD_ENABLE`, `DASHBOARD_REFRESH` | Dashboard và chu kỳ làm mới |

Telegram mặc định tắt (`TG_ENABLE=0`). Chỉ bật sau khi nhập token và chat ID riêng. Không công khai file cấu hình runtime.

## 2. service-quality.conf

File thực tế: `/overlay/vnpt-monitor/config/service-quality.conf`.

- `SQ_CONNECT_TIMEOUT`, `SQ_TOTAL_TIMEOUT`: thời gian chờ.
- `SQ_BANDWIDTH_INTERVAL`: chu kỳ kiểm tra băng thông, giây.
- `SQ_DOWNLOAD_LIMIT`: giới hạn tải kiểm tra, byte.
- `SQ_LAN_IF`: interface LAN/uplink ưu tiên.
- `SQ_WIFI_IF`: interface Wi-Fi dự phòng.
- `SQ_RTT_COUNT`, `SQ_PING_TIMEOUT`, `SQ_PING_TARGET`: tham số RTT.

Mã nguồn Uplink truy vấn `network.interface.wwan` qua ubus để lấy `l3_device` trước khi dùng `SQ_WIFI_IF` fallback. Tên interface có thể khác giữa các thiết bị.

## 3. testpath.conf

File thực tế: `/overlay/vnpt-monitor/config/testpath.conf`.

- `TESTPATH_MODE="AUTO"`: tự chọn đường kiểm tra.
- `TESTPATH_MODE="LAN"`: dùng LAN.
- `TESTPATH_MODE="WIFI5G"`: dùng Wi-Fi 5 GHz.
- `TESTPATH_LAN_IF`: interface LAN.
- `TESTPATH_WIFI_IF`: interface Wi-Fi dự phòng.
- `TESTPATH_PROBE_URL`: URL kiểm tra HTTP.
- `TESTPATH_CONNECT_TIMEOUT`, `TESTPATH_MAX_TIME`: giới hạn thời gian.

Ở chế độ AUTO, logic Test Path ưu tiên LAN và chỉ chuyển Wi-Fi khi LAN không khả dụng.

## 4. services.conf

Mỗi dòng có định dạng:

```text
NAME|GROUP|URL
```

Giữ nguyên dấu phân cách `|` khi chỉnh sửa.

## 5. Nguyên tắc an toàn

1. Sao lưu cấu hình trước khi sửa.
2. Chỉ thay đổi tham số cần thiết.
3. Không công khai file cấu hình runtime.
4. Không đưa token, mật khẩu hoặc thông tin truy cập vào commit/issue/ảnh chụp.
5. Sau khi sửa, kiểm tra dịch vụ và Dashboard.
