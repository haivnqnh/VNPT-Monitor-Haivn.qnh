# ĐÁNH GIÁ HIỆU QUẢ ÁP DỤNG – VNPT MONITOR CORE

## 1. Mục đích

Tài liệu dùng để ghi nhận hiệu quả thực tế của hệ thống VNPT Monitor Core khi áp dụng vào công việc kiểm tra, theo dõi chất lượng kết nối Internet. Đây là biểu mẫu thu thập dữ liệu; chưa phải báo cáo kết quả đã được xác nhận.

## 2. Nhóm chỉ tiêu đánh giá

| Nhóm | Chỉ tiêu | Cách thu thập |
|---|---|---|
| Khả năng giám sát | Số chỉ tiêu được hệ thống thu thập ổn định | Kiểm tra dashboard/JSON theo từng module |
| Tính liên tục | Tỷ lệ chu kỳ thu thập có dữ liệu hợp lệ | Số mẫu hợp lệ / tổng số chu kỳ quan sát |
| Phát hiện bất thường | Số tình huống bất thường được ghi nhận | Đối chiếu log, sự kiện và kiểm tra thực tế |
| Uplink | Tỷ lệ chọn đúng LAN khi LAN khả dụng; fallback Wi-Fi khi LAN không khả dụng | Thử nghiệm theo kịch bản và lưu log |
| Thời gian thao tác | Thời gian thu thập thông tin cho một lượt kiểm tra | Bấm giờ quy trình trước/sau trên tình huống tương đương |
| Sử dụng thực tế | Số lượt/ngày hoặc tháng có sử dụng hệ thống | Nhật ký công việc |
| Duy trì | Thời gian hệ thống hoạt động và dung lượng lưu trữ | Theo dõi uptime, log, cache và lịch sử |

## 3. So sánh trước và sau

Điền dữ liệu từ các phép đo thực tế. Nên dùng cùng loại tình huống, cùng điều kiện mạng và cùng phương pháp tính.

| Chỉ tiêu | Trước áp dụng | Sau áp dụng | Minh chứng |
|---|---:|---:|---|
| Thời gian trung bình một lượt kiểm tra (phút) | [đo] | [đo] | [mã minh chứng] |
| Số thao tác/công cụ phải mở | [ghi nhận] | [ghi nhận] | [mã minh chứng] |
| Số lượt kiểm tra trong kỳ | [ghi nhận] | [ghi nhận] | [mã minh chứng] |
| Tỷ lệ mẫu giám sát hợp lệ | Chưa có/ [nếu có] | [đo] | [mã minh chứng] |
| Khả năng xem lại diễn biến lịch sử | [mô tả] | [mô tả] | [mã minh chứng] |
| Khả năng xác định uplink cho phép đo | [mô tả] | [mô tả] | [mã minh chứng] |

Không điền số 0 cho dữ liệu chưa đo; ghi “chưa có dữ liệu” để tránh hiểu nhầm là kết quả bằng 0.

## 4. Ước tính giá trị làm lợi gián tiếp

Chỉ tính khi đơn vị chấp nhận phương pháp và có số liệu đầu vào.

- Thời gian tiết kiệm mỗi lượt (phút) = thời gian trung bình trước − thời gian trung bình sau.
- Số giờ tiết kiệm trong năm = thời gian tiết kiệm mỗi lượt × số lượt thực tế trong năm ÷ 60.
- Giá trị làm lợi gián tiếp = số giờ tiết kiệm trong năm × đơn giá giờ công do đơn vị xác nhận.

| Dữ liệu đầu vào | Giá trị | Nguồn/xác nhận |
|---|---:|---|
| Thời gian trước (phút/lượt) | [ ] | [ ] |
| Thời gian sau (phút/lượt) | [ ] | [ ] |
| Số lượt áp dụng/năm | [ ] | [ ] |
| Đơn giá giờ công | [ ] | [ ] |
| Giá trị làm lợi ước tính | [chưa tính] | [chờ xác nhận] |

Không sử dụng ví dụ minh họa trong mẫu Phụ lục 01 làm số liệu của sáng kiến này.

## 5. Hiệu quả định tính có thể đánh giá

- **Kỹ thuật:** tập trung các chỉ tiêu kết nối và Wi-Fi; lưu lịch sử; bổ sung dữ liệu kiểm tra dịch vụ; ghi nhận uplink của phép đo.
- **Nghiệp vụ:** hỗ trợ nhân viên kỹ thuật tra cứu thông tin và có thêm dữ liệu khi phân tích ban đầu.
- **Tổ chức:** mã nguồn và tài liệu có thể giúp chuẩn hóa cách cài đặt/cấu hình trên thiết bị tương thích.
- **Khả năng duy trì:** có cấu trúc module, cấu hình mẫu, repository và hướng dẫn vận hành.

Các lợi ích trên là khả năng của giải pháp; chỉ chuyển thành kết quả đã đạt được sau khi có minh chứng vận hành và xác nhận của đơn vị.

## 6. Kết luận đánh giá

[Điền sau khi thu thập đủ dữ liệu: giai đoạn đánh giá, số lượt áp dụng, kết quả đo, giới hạn, phạm vi và ý kiến xác nhận của đơn vị.]

Người lập: [ ]  
Đơn vị: [ ]  
Thời gian đánh giá: [ ]  
Người xác nhận: [ ]
