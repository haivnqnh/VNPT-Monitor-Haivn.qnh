# Telegram

1. Tạo bot Telegram và lấy bot token.
2. Xác định chat ID cần nhận thông báo.
3. Sửa `/overlay/vnpt-monitor/config/monitor.conf` trên router; điền `TG_BOT_TOKEN`, `TG_CHAT_ID` và đặt `TG_ENABLE=1`.
4. Khởi động lại dịch vụ: `/etc/init.d/vnpt-telegramd restart`.

Không gửi token hoặc chat ID vào issue công khai, ảnh chụp màn hình hay repository.

Các lệnh được xử lý trong mã nguồn hiện tại: `/status`, `/internet`, `/wifi`, `/events`, `/clear`, `/help`, `/uplinktest`, `/report HH:MM HH:MM`. Kết quả thực tế tùy cấu hình và khả năng kết nối Internet của router.
