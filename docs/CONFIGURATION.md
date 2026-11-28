# Cấu hình

Các file `.example` được installer sao chép thành file cấu hình thực tế nếu chưa tồn tại.

## monitor.conf

Thiết lập chu kỳ thu thập, đích ping/DNS/HTTP, ngưỡng cảnh báo, lịch sử và Telegram. Telegram mặc định tắt. Khi bật, điền token và chat ID riêng; không chia sẻ file này công khai.

## service-quality.conf

Thiết lập timeout, số mẫu RTT, dung lượng kiểm tra băng thông, interface LAN và interface Wi-Fi dự phòng. `SQ_WIFI_IF` là giá trị fallback; mã nguồn hiện truy vấn `network.interface.wwan` để lấy `l3_device` trước.

## testpath.conf

`TESTPATH_MODE` nhận `AUTO`, `LAN` hoặc `WIFI5G`. Với `AUTO`, mã nguồn kiểm tra LAN trước và chỉ fallback Wi-Fi khi LAN không khả dụng. Interface Wi-Fi được phát hiện từ `network.interface.wwan` trước khi dùng giá trị fallback.

## services.conf

Mỗi dòng theo định dạng `NAME|GROUP|URL`. Có thể thêm/bớt dòng theo nhu cầu nhưng giữ đúng định dạng.
