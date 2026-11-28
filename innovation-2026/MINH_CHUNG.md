# DANH MỤC MINH CHỨNG SÁNG KIẾN VNPT MONITOR CORE

Tài liệu này là checklist thu thập minh chứng. Trạng thái “cần bổ sung” không có nghĩa minh chứng đã tồn tại hoặc đã được xác nhận.

## A. Minh chứng về quá trình hình thành và sản phẩm

| Mã | Minh chứng cần có | Nguồn dự kiến | Trạng thái |
|---|---|---|---|
| A01 | Repository mã nguồn, lịch sử commit và ngày cập nhật | GitHub VNPT-Monitor-Haivn.qnh | Có repository; cần chốt commit/release làm mốc |
| A02 | File VERSION thể hiện phiên bản package | Repository | Cần chụp/lưu bản tại commit phát hành |
| A03 | Cấu trúc mã nguồn, module và kiến trúc | Repository/docs | Tài liệu đã bổ sung; cần đối chiếu mã nguồn trước khi nộp |
| A04 | Script cài đặt/gỡ cài đặt và cấu hình mẫu | Repository | Có trong package; cần xác nhận bản cuối |
| A05 | Hướng dẫn cài đặt, cấu hình, sử dụng | Repository/docs | Đã tạo bản tài liệu; cần rà soát thực tế |

## B. Minh chứng vận hành trên router

| Mã | Minh chứng cần có | Cách thu thập an toàn | Trạng thái |
|---|---|---|---|
| B01 | Model router và phiên bản ImmortalWrt | Ảnh trang System hoặc đầu ra lệnh hệ thống | Cần bổ sung |
| B02 | Dashboard thực tế | Ảnh chụp màn hình, che IP/SSID/thông tin riêng nếu cần | Cần bổ sung |
| B03 | Trạng thái dịch vụ nền | Đầu ra status của init scripts | Cần bổ sung |
| B04 | Dữ liệu Internet (ping, jitter, loss, DNS, HTTP) | JSON/log đã loại bỏ thông tin nhạy cảm | Cần bổ sung |
| B05 | Dữ liệu Wi-Fi (interface, channel, rate, noise) | Dashboard/JSON đã làm sạch | Cần bổ sung |
| B06 | Lịch sử và sự kiện | Ảnh giao diện hoặc bản ghi mẫu | Cần bổ sung |
| B07 | Service Quality | Kết quả kiểm tra các dịch vụ | Cần bổ sung |
| B08 | Telegram | Ảnh thông báo/lệnh, che token và định danh cá nhân | Cần bổ sung |
| B09 | Uplink LAN ưu tiên | Log thể hiện LAN được chọn khi khả dụng | Cần bổ sung |
| B10 | Wi-Fi fallback | Log thể hiện fallback khi LAN không khả dụng và uplink được ghi nhận | Cần bổ sung |

## C. Minh chứng hiệu quả nghiệp vụ

| Mã | Minh chứng cần có | Cách đo | Trạng thái |
|---|---|---|---|
| C01 | Quy trình kiểm tra trước khi có hệ thống | Mô tả và đo thời gian trên một số tình huống đại diện | Cần đơn vị xác nhận |
| C02 | Quy trình sau khi có hệ thống | Đo thời gian trên tình huống tương đương | Cần bổ sung |
| C03 | Số lượt sử dụng trong giai đoạn đánh giá | Nhật ký sử dụng/phiếu công việc | Cần bổ sung |
| C04 | Ví dụ hỗ trợ phân tích sự cố | Case thực tế, đã ẩn thông tin khách hàng | Cần bổ sung |
| C05 | Giá trị làm lợi gián tiếp | Công thức giờ công tiết kiệm × đơn giá giờ công | Chưa tính; chờ dữ liệu và xác nhận |

## D. Minh chứng tính mới và quyền sử dụng

| Mã | Minh chứng cần có | Nội dung |
|---|---|---|
| D01 | So sánh với cách làm hiện tại tại đơn vị | Chỉ rõ điểm khác biệt, phần việc được tích hợp/tự động hóa |
| D02 | Rà soát giải pháp tương tự | Ghi rõ phạm vi khảo sát; không tuyên bố chưa từng có nếu chưa khảo sát |
| D03 | Quyền sở hữu và quyền công bố mã nguồn | Xác nhận tác giả, đơn vị và quy định VNPT liên quan |
| D04 | Thành phần bên thứ ba | Liệt kê thư viện/package/phần mềm bên thứ ba và giấy phép tương ứng |
| D05 | Sử dụng nhãn hiệu/tên VNPT | Xin ý kiến theo quy định thương hiệu và công bố thông tin của VNPT |

## E. Quy tắc bảo vệ dữ liệu khi làm minh chứng

Tuyệt đối không đưa lên GitHub hoặc hồ sơ minh chứng công khai:
- Telegram Bot Token, Chat ID riêng, mật khẩu và khóa truy cập.
- File cấu hình runtime chứa thông tin xác thực.
- Backup toàn bộ router hoặc bản sao lưu vùng overlay.
- Dữ liệu nhận diện khách hàng, số thuê bao, địa chỉ hoặc thông tin mạng riêng tư.
- Log có URL chứa token hoặc thông tin đăng nhập.

Ảnh chụp và log dùng cho hồ sơ cần được rà soát, che/loại bỏ thông tin nhạy cảm trước khi upload lên cổng sáng kiến.

## F. Bộ minh chứng tối thiểu nên ưu tiên hoàn thiện trước khi đăng ký

1. Ảnh Dashboard đang chạy trên router.
2. Thông tin model/firmware và trạng thái dịch vụ.
3. Một bộ JSON/log thực tế cho Internet, Wi-Fi và Service Quality.
4. Hai tình huống log uplink: LAN được ưu tiên và Wi-Fi fallback.
5. Ảnh History/Events và Telegram nếu có sử dụng.
6. Link repository và commit/version tương ứng.
7. Mô tả quy trình trước/sau và ít nhất một tình huống áp dụng thực tế đã ẩn dữ liệu khách hàng.
8. Xác nhận tác giả, ngày áp dụng thử, địa điểm và phạm vi áp dụng.
