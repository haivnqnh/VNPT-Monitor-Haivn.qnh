# Hướng dẫn sử dụng VNPT Monitor Core

## 1. Truy cập Dashboard

Mở trình duyệt:

```text
http://DIA-CHI-IP-ROUTER/vnpt-monitor/
```

Thay `DIA-CHI-IP-ROUTER` bằng địa chỉ quản trị router.

## 2. Các nhóm thông tin

Tùy dữ liệu module thu thập và khả năng thiết bị, giao diện có thể hiển thị:

- **Chất lượng Internet:** trạng thái kết nối, độ trễ, jitter, packet loss, gateway, DNS và HTTP.
- **Wi-Fi:** SSID, interface, channel, frequency, TX/RX rate và noise.
- **History:** dữ liệu lịch sử dạng biểu đồ.
- **Service Quality:** điểm/trạng thái theo nhóm dịch vụ, độ trễ, jitter, mất gói, dịch vụ tốt/kém và uplink sử dụng.
- **System:** một số chỉ số hệ thống được Dashboard hỗ trợ.

Tên và cách hiển thị có thể thay đổi theo phiên bản giao diện và dữ liệu có sẵn.

## 3. Theo dõi uplink

Logic lựa chọn đường kiểm tra dịch vụ:

1. Kiểm tra interface LAN được cấu hình.
2. Nếu LAN khả dụng, sử dụng LAN.
3. Nếu LAN không khả dụng, thử interface Wi-Fi/WWAN phát hiện qua ubus.
4. Nếu cả hai không khả dụng, trả trạng thái không có uplink.

Interface Wi-Fi thực tế được ưu tiên lấy từ `network.interface.wwan` qua trường `l3_device`; giá trị cấu hình là fallback. Cần cấu hình đúng interface LAN theo thiết bị.

## 4. Service Quality

Module Service Quality kiểm tra các dịch vụ nội địa và quốc tế được định nghĩa trong mã nguồn. Kết quả có thể gồm RTT, jitter, packet loss, điểm, trạng thái và uplink sử dụng.

Khi ICMP không có mẫu hợp lệ, module có nhánh kiểm tra HTTPS. Do đó ICMP không khả dụng không nhất thiết đồng nghĩa dịch vụ hoàn toàn không truy cập được.

## 5. History và Events

Dashboard có khu vực History để xem các mẫu lịch sử. Dữ liệu sự kiện và lịch sử nằm trong runtime root; không xóa thủ công nếu chưa sao lưu và hiểu rõ tác động.

## 6. Telegram

Nếu đã cấu hình Telegram, người quản trị có thể nhận thông báo và sử dụng các lệnh được liệt kê trong [hướng dẫn Telegram](TELEGRAM.md).

## 7. Vận hành

- Sao lưu cấu hình trước khi thay đổi.
- Không chỉnh sửa nhiều file cùng lúc khi chưa xác định nguyên nhân.
- Không công khai dữ liệu router cá nhân.
- Theo dõi dung lượng lưu trữ vì cache, history, log và report có thể tăng theo thời gian.
