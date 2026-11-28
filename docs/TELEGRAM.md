# Hướng dẫn Telegram

## 1. Chuẩn bị

- Tài khoản Telegram.
- Bot do bạn tạo và quản lý.
- Chat ID của tài khoản hoặc nhóm nhận thông báo.
- Router có kết nối Internet và DNS.

## 2. Cấu hình

Mở file trên router:

```sh
vi /overlay/vnpt-monitor/config/monitor.conf
```

Điền thông tin riêng:

```sh
TG_ENABLE=1
TG_BOT_TOKEN="TOKEN_CUA_BAN"
TG_CHAT_ID="CHAT_ID_CUA_BAN"
```

Không dùng giá trị minh họa. Sau đó khởi động lại:

```sh
/etc/init.d/vnpt-telegramd restart
```

## 3. Các lệnh liệt kê trong VERSION

| Lệnh | Mục đích |
|---|---|
| `/status` | Trạng thái tổng quan |
| `/internet` | Thông tin Internet |
| `/wifi` | Thông tin Wi-Fi |
| `/events` | Sự kiện |
| `/report HH:MM HH:MM` | Báo cáo theo khoảng thời gian |
| `/clear` | Lệnh được liệt kê trong VERSION |
| `/uplinktest` | Lệnh được liệt kê trong VERSION |
| `/help` | Trợ giúp |

Danh sách trên được lấy từ file VERSION trong package. Kết quả thực tế phụ thuộc cấu hình và trạng thái runtime.

## 4. Bảo mật

- Không commit file `monitor.conf` thực tế lên GitHub.
- Không gửi Bot Token hoặc Chat ID vào issue công khai.
- Nếu token bị lộ, thu hồi và tạo token mới.
- Không chụp/chia sẻ ảnh có chứa token hoặc URL API bot.
