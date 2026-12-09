# Phiên triển khai NANO MacVietKey

Chat chính điều phối các tác vụ và nhận kết quả từ ba vai trò. Phân công chỉ áp dụng cho phiên này.

| Vai trò | Model | Effort | Phạm vi |
| :--- | :--- | :--- | :--- |
| Triển khai bộ gõ | GPT-6.2 Sol | High | Tích hợp lõi, giao diện native, đóng gói ứng dụng. |
| Triển khai Finder | GPT-6.2 Sol | High | Xử lý phím trong Finder, xác nhận clipboard và phản hồi trên màn hình. |
| Kiểm thử | GPT-6.1 Terra | High | Viết test độc lập, chạy hồi quy, kiểm tra bundle và phân biệt kết quả tự động với ca cần thử trên máy. |
| Duyệt | GPT-6.2 Astra | High | Đọc bản triển khai và kết quả kiểm thử. Báo lỗi về luồng phím, an toàn dữ liệu, quyền và đóng gói. Không sửa mã. |

Sol nhận lỗi từ Terra và Astra để sửa. Terra chạy lại các ca có liên quan trước khi chốt bản build. Chat chính duy trì tài liệu, điều phối và giao kết quả. Không đổi model mặc định của tài khoản.

## Mốc đối chứng trên máy

Máy phát triển là Apple M1 Max, macOS 26.7.3. XKey.app và XKeyIM.app đã cài đều mang phiên bản 1.2.32. Khi kiểm tra, tiến trình XKey đang chạy và cấu hình HIToolbox đã lưu ghi nhận VietnameseSimpleTelex của Apple. Thông tin này chưa đủ để kết luận bộ gõ nào xử lý từng phím trong từng ứng dụng.

Bản thử dùng định danh riêng. Phiên build không thoát XKey, đổi nguồn nhập, chỉnh Karabiner hay cấp quyền hệ thống thay người dùng. Việc đo trải nghiệm gõ thật cần chọn NANO trong một phiên thử có kiểm soát.

## Kết quả phiên

Sol hoàn thành bản arm64 dùng Swift, AppKit và InputMethodKit. Sau khi rà nguồn gốc hai lõi có sẵn, nhóm triển khai viết lõi Swift riêng. Terra xác nhận 35 bài XCTest đạt trên bản cuối. Astra tái hiện lỗi ghi đè chữ sau Secure Input với trình soạn thảo giả lập, rồi chạy lại cùng ca đó và xác nhận bản sửa giữ nguyên chữ. Kết quả chi tiết và các ca cần thử trong ứng dụng thật có ở [báo cáo QA](../QA.md).
