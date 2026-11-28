# MÔ TẢ SÁNG KIẾN – VNPT MONITOR CORE

> Dự thảo theo cấu trúc Phụ lục 01 – Yêu cầu công nhận sáng kiến (loại sáng kiến không tính được giá trị làm lợi trực tiếp bằng tiền). Các thông tin trong ngoặc vuông cần tác giả xác nhận. Không tự điền ngày áp dụng, phạm vi hoặc số liệu chưa có minh chứng.

## THÔNG TIN ĐĂNG KÝ

**Kính gửi:** Hội đồng Sáng kiến

**Tên sáng kiến:** Nghiên cứu, xây dựng hệ thống giám sát và đánh giá chất lượng kết nối Internet trên nền tảng ImmortalWrt phục vụ chủ động phát hiện và hỗ trợ xử lý sự cố mạng truy nhập.

**Tác giả/chủ trì:** [Họ và tên – xác nhận]

**Đồng tác giả:** [Nếu có; ghi rõ tỷ lệ đóng góp. Mỗi tác giả tối thiểu 20% theo mẫu]

**Chức vụ, đơn vị công tác:** [Bổ sung theo hồ sơ cán bộ]

**Trình độ chuyên môn:** [Bổ sung]

**Điện thoại / Email / Địa chỉ bưu điện:** [Bổ sung]

**Ngày sáng kiến được áp dụng lần đầu hoặc áp dụng thử:** [Ngày/tháng/năm – cần đối chiếu log, commit hoặc biên bản thử nghiệm]

**Địa điểm áp dụng:** [Đơn vị/địa điểm thực tế – cần xác nhận]

---

## I. Lý do đề xuất sáng kiến

Trong quá trình kiểm tra chất lượng kết nối Internet, người thực hiện kỹ thuật cần đánh giá nhiều thành phần như trạng thái đường truyền, độ trễ, mất gói, phân giải DNS, khả năng truy cập HTTP, chất lượng Wi-Fi và khả năng truy cập các dịch vụ Internet. Các chỉ tiêu này có thể cần nhiều thao tác hoặc công cụ riêng lẻ; việc xem xét diễn biến theo thời gian cũng phụ thuộc vào dữ liệu đã được ghi nhận.

Từ nhu cầu đó, tác giả nghiên cứu xây dựng VNPT Monitor Core – hệ thống giám sát chạy trên router nền tảng ImmortalWrt/OpenWrt. Mục tiêu là thu thập và hiển thị tập trung dữ liệu kỹ thuật, lưu lịch sử/sự kiện và hỗ trợ thông báo, qua đó cung cấp thêm căn cứ cho quá trình kiểm tra, đánh giá và xử lý ban đầu.

## II. Mục tiêu của sáng kiến

1. Xây dựng hệ thống giám sát có thể vận hành trực tiếp trên router tương thích.
2. Tự động thu thập một số chỉ số Internet, Wi-Fi và chất lượng truy cập dịch vụ.
3. Hiển thị dữ liệu qua giao diện Dashboard web.
4. Lưu dữ liệu lịch sử và sự kiện để xem lại diễn biến.
5. Có cơ chế lựa chọn uplink ưu tiên LAN, fallback Wi-Fi/WWAN khi LAN không khả dụng; thể hiện uplink được dùng trong kết quả.
6. Hỗ trợ gửi cảnh báo/nhận lệnh Telegram khi được cấu hình.
7. Chuẩn hóa mã nguồn và tài liệu triển khai để thuận lợi cho việc duy trì và nhân rộng sau khi đánh giá tương thích.

## III. Nội dung sáng kiến

### 1. Khảo sát và xác định yêu cầu

Xác định các nhóm thông tin cần giám sát: trạng thái Internet, độ trễ, jitter, packet loss, gateway, DNS, HTTP, Wi-Fi và khả năng truy cập dịch vụ. Xác định yêu cầu vận hành trên nền tảng router có tài nguyên hạn chế, sử dụng shell tương thích BusyBox và giao diện web nhẹ.

### 2. Thiết kế kiến trúc

Tổ chức hệ thống theo mô hình phân lớp:

```text
Trình duyệt
    ↓
Web UI
    ↓
uHTTPd / CGI
    ↓
Collector / tiến trình nền
    ↓
Core Libraries
    ↓
Lệnh hệ thống, ubus, interface mạng
    ↓
ImmortalWrt / OpenWrt
```

Cách tổ chức này tách giao diện, đầu cuối CGI, tiến trình thu thập và thư viện lõi, giúp các thành phần có trách nhiệm riêng và thuận lợi khi bảo trì.

### 3. Xây dựng module thu thập và đánh giá

Các nhóm module được tổ chức trong mã nguồn gồm:
- Internet: kiểm tra trạng thái kết nối và các đích kiểm tra.
- Wi-Fi: thu thập thông tin interface và thông số vô tuyến mà thiết bị cung cấp.
- System: thu thập một số thông tin tài nguyên hệ thống.
- History/Events: lưu và cung cấp dữ liệu lịch sử, sự kiện.
- Service Quality: kiểm tra khả năng truy cập một số dịch vụ, tổng hợp chỉ số chất lượng.
- Telegram: thông báo và tiếp nhận lệnh khi được bật cấu hình.

Chỉ tiêu và dữ liệu thực tế hiển thị phụ thuộc module, cấu hình và khả năng hỗ trợ của router.

### 4. Xây dựng cơ chế lựa chọn uplink

Giải pháp có yêu cầu ưu tiên đường LAN khi thực hiện các phép kiểm tra dịch vụ. Khi LAN không khả dụng, hệ thống mới chuyển sang interface Wi-Fi/WWAN. Mã nguồn có cơ chế truy vấn trạng thái interface WWAN qua ubus để lấy thiết bị lớp 3 (`l3_device`) trước khi dùng interface dự phòng trong cấu hình.

Kết quả kiểm tra cần thể hiện đường uplink đã sử dụng để tránh nhầm lẫn giữa kết quả đo qua LAN và Wi-Fi. Khi cả hai đường không đáp ứng, hệ thống cần trả trạng thái không có uplink phù hợp thay vì gán kết quả thành công.

### 5. Xây dựng Dashboard và CGI

Giao diện web hiển thị dữ liệu do CGI cung cấp. Các CGI đọc dữ liệu runtime/cache và trả về cho trình duyệt; JavaScript cập nhật các vùng thông tin. Cách tổ chức này hạn chế việc trình duyệt phải trực tiếp thực hiện lệnh hệ thống trên router.

### 6. Lưu trữ lịch sử và cảnh báo

Hệ thống lưu dữ liệu vận hành trong runtime root dưới `/overlay/vnpt-monitor/`, gồm các vùng cache, history, log, report và dữ liệu phục vụ tiến trình. Telegram là kênh tùy chọn, chỉ hoạt động khi người quản trị tự cấu hình thông tin bot và bật chức năng.

### 7. Đóng gói và tài liệu hóa

Mã nguồn được quản lý tại repository GitHub; package có script cài đặt/gỡ cài đặt, cấu hình mẫu và tài liệu hướng dẫn. Việc triển khai trên router khác cần kiểm tra phiên bản firmware, kiến trúc, interface và dependency; tài liệu hiện tại không khẳng định package đã được kiểm chứng trên mọi model router.

### 8. Quy trình áp dụng/kiểm tra đề xuất

1. Kiểm tra model, firmware, kiến trúc và dung lượng router.
2. Sao lưu cấu hình thiết bị.
3. Kiểm tra các dependency mà installer yêu cầu.
4. Cài package theo tài liệu.
5. Cấu hình interface LAN/Wi-Fi phù hợp thiết bị.
6. Kiểm tra Dashboard, dữ liệu Internet/Wi-Fi, History/Events và Telegram (nếu dùng).
7. Kiểm tra tình huống LAN hoạt động, LAN mất khả năng probe và Wi-Fi fallback; lưu lại uplink được báo trong kết quả.
8. Ghi nhận thời gian thao tác, lỗi phát hiện và kết quả trước/sau để đánh giá hiệu quả.

Các bước kiểm tra trên là quy trình đề xuất; chỉ ghi là đã thực hiện khi có log/ảnh/biên bản xác nhận.

## IV. Kết quả áp dụng / Lợi ích thu được

### 1. Mô tả trước khi áp dụng

[Người viết bổ sung hiện trạng thực tế tại đơn vị: cách kiểm tra đang dùng, số công cụ/thao tác, thời gian trung bình, cách lưu kết quả và khó khăn khi cần xem lại diễn biến. Không dùng nhận định chung nếu chưa có ví dụ thực tế.]

### 2. Mô tả sau khi áp dụng

Mã nguồn hiện có các thành phần Dashboard, CGI, collector, module Internet/Wi-Fi, Service Quality, Uplink, History/Events và Telegram. Hệ thống được thiết kế để tập trung dữ liệu giám sát trên router và hỗ trợ xem lại lịch sử. Cần đính kèm ảnh Dashboard, log chạy, cấu hình đã ẩn thông tin nhạy cảm và kết quả kiểm tra uplink để xác nhận trạng thái triển khai.

### 3. Hiệu quả kỹ thuật

- Tập trung một số chỉ tiêu kết nối và Wi-Fi trong một giao diện.
- Có dữ liệu lịch sử/sự kiện hỗ trợ xem lại tình trạng.
- Có phép kiểm tra một số dịch vụ Internet và cơ chế lựa chọn uplink.
- Có tài liệu và cấu hình mẫu hỗ trợ duy trì.

### 4. Hiệu quả nghiệp vụ và kinh tế

Có tiềm năng giảm thao tác thu thập thông tin thủ công và hỗ trợ phân tích ban đầu. Chưa có dữ liệu định lượng được xác nhận trong bộ hồ sơ hiện tại để kết luận số phút tiết kiệm, số sự cố giảm hoặc giá trị làm lợi bằng tiền.

Nếu đơn vị yêu cầu ước tính gián tiếp, cần thu thập:
- Số lượt kiểm tra/tháng trước và sau khi áp dụng.
- Thời gian trung bình mỗi lượt trước và sau (phút).
- Số nhân sự tham gia.
- Đơn giá giờ công được đơn vị chấp thuận.

Công thức tham khảo sau khi có dữ liệu:

`Giờ công tiết kiệm/năm = (Thời gian trước - Thời gian sau) × Số lượt/năm ÷ 60`

`Giá trị làm lợi gián tiếp = Giờ công tiết kiệm/năm × Đơn giá giờ công`

Không điền kết quả ước tính nếu chưa có nguồn số liệu và xác nhận của đơn vị.

## V. Tác giả tự đánh giá các tiêu chí xét công nhận sáng kiến

> Đây là gợi ý để tác giả cân nhắc; các lựa chọn cuối cùng phải phù hợp phạm vi áp dụng có minh chứng và quy định của Hội đồng.

### 1. Tính mới

Đề xuất xem xét mục **1.1 – Giải pháp có nội dung mới tại đơn vị** nếu tác giả chứng minh được cách làm này chưa được áp dụng tại đơn vị trước đó. Chưa đủ căn cứ để chọn mục 1.2 (mới tại Tập đoàn).

### 2. Tính sáng tạo, đột phá

Có thể trình bày điểm tích hợp kỹ thuật: giám sát nhiều nhóm chỉ tiêu trên router; tổ chức module theo lớp; lịch sử/sự kiện; đánh giá dịch vụ; lựa chọn uplink và ghi nhận đường đo. Không tự nhận là “hoàn toàn mới trên thị trường” hoặc “tạo bước nhảy vọt” nếu chưa có khảo sát đối chứng.

### 3. Phạm vi đã triển khai áp dụng

Chọn một trong bốn mức 3.1–3.4 theo phạm vi thực tế có xác nhận. Nếu mới vận hành/thử nghiệm cá nhân trên một router, cần hỏi Hội đồng xem phạm vi đó được phân loại thế nào; không tự đánh dấu 3.2 hoặc mức rộng hơn.

### 4. Tính hiệu quả – lợi ích thu được

Đề xuất cân nhắc mục **4.1 – Mang lại hiệu quả trong đơn vị** nếu có minh chứng sử dụng tại đơn vị. Chỉ điền giá trị làm lợi gián tiếp khi có số liệu thời gian và đơn giá được chấp nhận. Không chọn 4.2 nếu chưa có triển khai liên đơn vị/toàn Tập đoàn.

### 5. Khả năng duy trì

Có thể đề xuất đánh dấu tiêu chí duy trì từ 1 năm trở lên khi có kế hoạch vận hành, người phụ trách, thiết bị duy trì, quy trình sao lưu/cập nhật và bằng chứng hệ thống tiếp tục hoạt động. Nếu chưa đủ, để Hội đồng/tác giả xem xét trước khi đánh dấu.

## VI. Tài liệu chứng minh

Danh mục minh chứng dự kiến nằm trong `innovation-2026/MINH_CHUNG.md`. Các minh chứng cần được thu thập từ router thực tế, repository và xác nhận của đơn vị. Không đưa token Telegram, mật khẩu, IP công khai nhạy cảm, thông tin thuê bao hoặc dữ liệu khách hàng lên hồ sơ công khai.

## CAM ĐOAN

Tác giả chỉ ký cam đoan sau khi đã kiểm tra tính chính xác của toàn bộ thông tin, phạm vi áp dụng, số liệu và quyền sử dụng các thành phần phần mềm. Các nội dung trong ngoặc vuông phải được hoàn thiện trước khi nộp.
