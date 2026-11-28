# Hướng dẫn cài đặt VNPT Monitor Core

## 1. Phạm vi

Tài liệu này hướng dẫn triển khai gói mã nguồn VNPT Monitor Core v5.1.2-STABLE trên thiết bị chạy ImmortalWrt/OpenWrt có BusyBox ash/POSIX sh và uHTTPd CGI.

Các đường dẫn cố định theo package:

- Chương trình: `/overlay/vnpt-monitor`
- Giao diện web: `/www/vnpt-monitor`
- CGI: `/www/cgi-bin/`

## 2. Chuẩn bị

- Router chạy ImmortalWrt/OpenWrt và quản trị được bằng SSH.
- Có quyền `root`.
- uHTTPd và CGI đã được cấu hình.
- Đã sao lưu cấu hình router và dữ liệu hiện có.
- Đã giải nén đầy đủ package, không chạy riêng `install.sh`.

Installer kiểm tra các lệnh: `sh awk sed grep cut head tail date sleep logger curl ping ip ubus jsonfilter iw nslookup`. Nếu thiếu lệnh, installer dừng và báo dependency. Installer không tự cài các gói phụ thuộc.

## 3. Chép package lên router

Dùng WinSCP/SCP chép toàn bộ thư mục package lên router, ví dụ:

```text
/root/VNPT-Monitor-Core/
├── bin/
├── cgi/
├── config/
├── docs/
├── init.d/
├── lib/
├── web/
├── install.sh
└── ...
```

Giữ nguyên cấu trúc thư mục.

## 4. Kiểm tra dependency

```sh
cd /root/VNPT-Monitor-Core
for c in sh awk sed grep cut head tail date sleep logger curl ping ip ubus jsonfilter iw nslookup; do
    command -v "$c" >/dev/null 2>&1 || echo "THIEU: $c"
done
```

Nếu có dòng `THIEU`, bổ sung thành phần phù hợp firmware/kiến trúc thiết bị trước khi cài. Không chạy `opkg upgrade` để xử lý thiếu dependency.

## 5. Cài đặt

Chạy bằng quyền root:

```sh
sh ./install.sh
```

Installer sẽ tạo runtime root, sao chép `bin`, `cgi`, `lib`, `web`; tạo cấu hình thực tế nếu chưa tồn tại; cài hai init script; tạo symlink web/CGI; enable và restart hai dịch vụ.

Installer từ chối ghi đè một số đường dẫn web/CGI đã tồn tại dưới dạng file hoặc symlink không đúng đích. Nếu báo xung đột, dừng lại và kiểm tra thủ công.

## 6. Sau cài đặt

```sh
/etc/init.d/vnpt-monitor status
/etc/init.d/vnpt-telegramd status
```

Mở:

```text
http://DIA-CHI-IP-ROUTER/vnpt-monitor/
```

Kiểm tra cấu hình tại `/overlay/vnpt-monitor/config/` và các symlink dưới `/www/`.

## 7. Gỡ cài đặt

Trong thư mục package:

```sh
sh ./uninstall.sh
```

Script gỡ dịch vụ và symlink do package tạo nhưng cố ý giữ lại mã nguồn, cấu hình, cache, history, log và report tại `/overlay/vnpt-monitor`. Chỉ xóa dữ liệu còn lại sau khi đã sao lưu và xác định chắc chắn không cần dùng.

## 8. Lưu ý

Không đưa file cấu hình runtime, Telegram Token, Chat ID, backup router hoặc dữ liệu cá nhân lên repository. Repository là mã nguồn package, không phải bản sao lưu firmware/cấu hình router.

Đọc thêm [Cấu hình](CONFIGURATION.md), [Hướng dẫn sử dụng](USER_GUIDE.md) và [Khắc phục sự cố](TROUBLESHOOTING.md).
