# ĐỀ XUẤT ĐĂNG KÝ SÁNG KIẾN NĂM 2026

> Bản dự thảo nội dung để nhập lên cổng sáng kiến VNPT. Các trường đặt trong ngoặc vuông cần tác giả xác nhận/bổ sung trước khi gửi. Không sử dụng bản này như hồ sơ đã được phê duyệt.

## 1. Tên sáng kiến

**Nghiên cứu, xây dựng hệ thống giám sát và đánh giá chất lượng kết nối Internet trên nền tảng ImmortalWrt phục vụ chủ động phát hiện và hỗ trợ xử lý sự cố mạng truy nhập.**

Tên rút gọn dùng trong tài liệu: **VNPT Monitor Core**.

## 2. Nhóm nội dung trọng tâm

Đề xuất xếp vào nhóm **Nâng cao trải nghiệm khách hàng** và có liên quan đến **Tiết giảm chi phí & Nâng cao hiệu quả** theo Công văn số 2514/VNPT-QNH-KHCN-SK ngày 15/11/2026.

Lý do: giải pháp cung cấp công cụ theo dõi liên tục một số chỉ tiêu kết nối, hỗ trợ nhận biết bất thường và cung cấp dữ liệu kỹ thuật khi kiểm tra chất lượng Internet. Khả năng rút ngắn thời gian xử lý hoặc giảm chi phí cần được đo lường khi áp dụng thực tế.

## 3. Tóm tắt giải pháp

Nghiên cứu và xây dựng một hệ thống phần mềm giám sát chạy trực tiếp trên router sử dụng ImmortalWrt/OpenWrt. Hệ thống thu thập và tổng hợp các thông tin về trạng thái Internet, độ trễ, jitter, mất gói, DNS/HTTP, thông tin Wi-Fi và chất lượng truy cập một số dịch vụ; hiển thị qua Dashboard web, lưu dữ liệu lịch sử/sự kiện và hỗ trợ gửi thông báo qua Telegram khi người quản trị cấu hình.

Giải pháp được tổ chức theo các lớp giao diện web, CGI, collector, thư viện lõi và công cụ hệ điều hành. Module lựa chọn uplink có cơ chế ưu tiên LAN; khi LAN không khả dụng mới chuyển sang Wi-Fi/WWAN theo cấu hình/phát hiện interface. Kết quả cần thể hiện đường kết nối được sử dụng để người vận hành phân biệt nguồn đo.

## 4. Vấn đề cần giải quyết

Trong công tác kiểm tra chất lượng kết nối Internet, việc đánh giá tại thời điểm phát sinh phản ánh có thể chưa phản ánh đầy đủ diễn biến trước đó. Các thông tin như độ trễ, mất gói, trạng thái Wi-Fi, khả năng phân giải DNS và truy cập HTTP thường phải được kiểm tra qua nhiều công cụ hoặc thao tác riêng.

Giải pháp hướng tới tập trung các phép kiểm tra và dữ liệu liên quan vào một hệ thống chạy trên router, giúp người vận hành có thêm thông tin để nhận biết tình trạng kết nối và hỗ trợ phân tích ban đầu. Nội dung này là mô tả nhu cầu nghiệp vụ; tác giả cần bổ sung tình huống thực tế, số lần kiểm tra hoặc ví dụ công việc tại đơn vị.

## 5. Mục tiêu

- Xây dựng công cụ giám sát kết nối Internet chạy trực tiếp trên nền tảng ImmortalWrt/OpenWrt.
- Tổng hợp các chỉ số kết nối và Wi-Fi trên một giao diện Dashboard.
- Lưu dữ liệu lịch sử và sự kiện để hỗ trợ xem lại diễn biến.
- Đánh giá khả năng truy cập một số dịch vụ Internet theo nhóm.
- Ưu tiên sử dụng uplink LAN khi thực hiện phép đo; chỉ dùng Wi-Fi/WWAN khi LAN không khả dụng và ghi nhận uplink đã sử dụng.
- Hỗ trợ thông báo từ xa qua Telegram theo cấu hình của người vận hành.
- Xây dựng tài liệu để có thể triển khai lại trên thiết bị tương thích sau khi kiểm tra điều kiện kỹ thuật.

## 6. Sản phẩm của sáng kiến

1. Mã nguồn VNPT Monitor Core, hiện được quản lý tại repository: https://github.com/haivnqnh/VNPT-Monitor-Haivn.qnh
2. Giao diện Dashboard web và các CGI endpoint.
3. Các module thu thập, kiểm tra Internet/Wi-Fi, Service Quality, Uplink, History/Events và Telegram.
4. Bộ cấu hình mẫu và script cài đặt/gỡ cài đặt.
5. Tài liệu cài đặt, cấu hình, sử dụng, kiến trúc và xử lý sự cố.
6. Bộ minh chứng triển khai/thử nghiệm trên router thực tế do tác giả bổ sung.

## 7. Tính mới và phạm vi

Tác giả đề xuất đánh giá tính mới ở phạm vi **đơn vị/công việc của tác giả**, với nội dung cụ thể là tích hợp các phép đo kết nối, theo dõi lịch sử, đánh giá dịch vụ, lựa chọn uplink và hiển thị tập trung trên một router ImmortalWrt/OpenWrt.

Chưa có đủ căn cứ trong hồ sơ hiện tại để khẳng định đây là giải pháp chưa từng tồn tại trên thị trường hoặc mới ở phạm vi toàn Tập đoàn. Trước khi nộp, tác giả cần rà soát giải pháp tương tự tại đơn vị và bổ sung so sánh với cách làm đang áp dụng.

## 8. Hiệu quả dự kiến và nguyên tắc chứng minh

Hiệu quả có thể xem xét theo các hướng:
- Kỹ thuật: tăng khả năng quan sát diễn biến kết nối; tập trung thông tin kiểm tra; xác định uplink được sử dụng trong phép đo.
- Nghiệp vụ: hỗ trợ nhân viên kỹ thuật có thêm dữ liệu khi kiểm tra chất lượng Internet và phân tích ban đầu.
- Kinh tế: có thể phát sinh tiết kiệm thời gian thao tác/kiểm tra; chỉ quy đổi thành tiền sau khi có số liệu thời gian trước-sau, tần suất áp dụng và đơn giá nhân công được đơn vị chấp nhận.
- Khả năng duy trì: mã nguồn, cấu hình mẫu và hướng dẫn cho phép tiếp tục hoàn thiện, triển khai trên thiết bị tương thích.

**Không đưa số tiền tiết kiệm, tỷ lệ giảm sự cố, số thuê bao hoặc thời gian rút ngắn khi chưa có số liệu đo và xác nhận.**

## 9. Thông tin cần hoàn thiện trước khi đăng ký

- Tác giả/chủ trì và các đồng tác giả; tỷ lệ đóng góp mỗi người không dưới 20% theo mẫu.
- Chức vụ, đơn vị công tác, trình độ chuyên môn, thông tin liên hệ.
- Ngày áp dụng lần đầu hoặc áp dụng thử.
- Địa điểm áp dụng.
- Phạm vi triển khai thực tế (cấp cơ sở, phạm vi đơn vị hay rộng hơn).
- Kết quả đo trước/sau và minh chứng kèm theo.
- Xác nhận quyền sử dụng/công bố mã nguồn, thành phần bên thứ ba và thương hiệu VNPT theo quy định nội bộ.

## 10. Kênh và thời hạn

Theo Công văn số 2514/VNPT-QNH-KHCN-SK ngày 15/11/2026, tác giả đăng ký trực tuyến tại https://sangkien.vnpt.vn/ bằng tài khoản VNPT; tài liệu minh chứng tải lên hệ thống dưới dạng file mềm .docx, chưa cần ký. Hạn đăng ký nêu trong công văn là hết ngày **30/11/2026**. Hồ sơ bản giấy thực hiện sau khi Hội đồng xét duyệt và có quyết định công nhận.
