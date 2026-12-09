# Kiểm thử NANO MacVietKey

## Bản 0.3.6

- 46 bài XCTest đạt. Ca mới xác minh URL tham chiếu tệp của Finder được phân giải sang đường dẫn.
- Đã dùng trình kiểm thử có sẵn quyền trên máy để đưa hai sự kiện vào cùng bộ xử lý Command + X và Command + V của NANO. Finder thực sự di chuyển tệp thử sang thư mục tạm đích, banner báo “Đã cắt 1 mục”, và clipboard được khôi phục. Ca này kiểm tra bộ xử lý và Finder, chưa kiểm tra phím vật lý qua tiến trình NANO đã cài.

## Bản 0.3.2

- Đã chụp và kiểm tra sáu mục Cài đặt trong cửa sổ AppKit thử nghiệm có tài nguyên đóng gói. Đã đổi Sáng/Tối bằng nút có icon ở chân thanh bên, đổi Telex sang VNI và đổi cách đặt dấu bằng điều khiển hai lựa chọn.
- Đã gõ thử Telex, bật công tắc theo nguồn nhập và lưu mục gõ tắt trong giao diện mới.

## Bản 0.3.1

- 45 bài XCTest đạt. Các ca mới xác minh chỉ thay vùng từ và gợi ý đã chọn, giữ nguyên văn bản khi con trỏ đổi chỗ, nhận diện nhóm ứng dụng tương thích, khôi phục từ tiếng Anh và viết hoa đầu câu.
- Đã mở đủ bảy trang Cài đặt trong cửa sổ thử AppKit, đổi Sáng và Tối, thử các công tắc, gõ một đoạn Telex và lưu một mục gõ tắt.
- Đã kiểm tra macOS khai báo ABC là bố cục tiếng Anh và Simple Telex là bộ gõ riêng. Cây Trợ năng của Chrome trên máy trả về ô địa chỉ dưới dạng AXTextField, kèm nhãn “Address and search bar”. Việc thay chữ đã được kiểm tra bằng trình nhập mô phỏng. Chưa xác nhận từng ô địa chỉ Chrome, tìm kiếm Spotlight, lịch sử Arc, Claude Code và JetBrains bằng bàn phím thật trên máy này.
- Bản 0.3.0 tải và xác minh gói 0.3.1 từ GitHub. Quá trình tự cài trong nền chưa hoàn tất trong lúc theo dõi. Sau đó đã dùng trình cài của NANO với gói đã xác minh để thay cả hai ứng dụng và xác nhận nguồn nhập NANO được chọn.

## Bản 0.3.0

- Kiểm thử tự động bao gồm Telex nhanh, khôi phục phím gốc, xác minh chữ ký Ed25519 và từ chối nội dung tải về sai mã băm.
- Ô gõ thử AppKit xử lý “chào bạn, tiếng Việt!”. Kiểm tra điều hướng năm mục, lưu và xóa một mục gõ tắt, nhớ ngôn ngữ theo ứng dụng và công tắc Finder ngoài màn hình.
- Ảnh trong README chụp từ các cửa sổ AppKit dựng đúng giao diện bản phát hành, dùng nội dung mẫu.
- 40 bài XCTest đạt. Đã cài đè cả hai gói trên máy phát triển và xác nhận nguồn nhập NANO được chọn. macOS yêu cầu cấp lại quyền Giám sát bàn phím và Trợ năng cho bản ký ad hoc.
- Đường tải của bộ cập nhật tìm được v0.3.0 từ GitHub Releases khi mô phỏng bản cũ hơn, xác minh chữ ký và mã băm, giải nén, rồi kiểm tra chữ ký của cả hai gói ứng dụng. Bản v0.3.0 được đóng gói và đăng từ máy phát triển sau khi công việc GitHub Actions chờ runner macOS.

## Bản 0.2.0

- 38 bài XCTest đạt. Ca mới kiểm tra vùng đánh dấu rỗng tại con trỏ, khôi phục từ nguyên văn và gõ tắt bằng dấu cách.
- Ô gõ thử AppKit cho kết quả “tiếng Việt” từ `tieengs Vieetj`. Đã đọc menu của bản cài thực và kiểm tra bố cục ba tab ngoài màn hình.
- macOS đã xác nhận chọn nguồn nhập NANO sau khi cập nhật. Chưa xác nhận gõ bằng bàn phím thật trong ứng dụng khác. Phép thử sự kiện nội bộ không ghép dấu ngay cả khi đối chiếu với Simple Telex tích hợp của macOS.
- Bản cài 0.2.0 cần cấp lại quyền giám sát bàn phím và trợ năng. Trên máy thử, menu đã hiện mục Thiết lập quyền cho Finder. Chưa thử di chuyển tệp qua Command + X và Command + V.

## Bản thử ban đầu

Ngày 09/12/2026. Môi trường kiểm thử: Xcode 27.2, Swift Package, macOS arm64. Không cài bộ gõ, không bật trình nghe phím toàn hệ thống, không thay đổi clipboard hoặc cài đặt người dùng trong lượt kiểm thử này.

## Kiểm thử tự động

Lệnh `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` đạt 35 bài XCTest, không có lỗi. Các ca bao gồm:

- Telex, VNI, dấu mới và dấu cũ, chữ hoa, xóa lùi, lặp phím để trả chữ và một số từ tiếng Việt thường gặp, gồm `thuở` và `thưởng`.
- Chuỗi trộn tiếng Việt và tiếng Anh, gồm `ví dụ Windows, Office!`, dấu câu, Enter, Escape, chuyển sang tiếng Anh và bảo toàn phần văn bản đứng trước. Các ca mô phỏng đối tượng nhận văn bản, không tương đương thử trong ứng dụng thật.
- Hai thứ tự Ctrl và Shift với 100 chu kỳ mỗi thứ tự, cùng các trường hợp hủy khi có phím hoặc modifier khác.
- Trạng thái Finder: clipboard phải đổi và khớp vùng chọn, không chấp nhận kết quả cũ, không dùng lại lượt đã hủy hoặc đã dán, và từ chối một số URL không an toàn. Các ca này không thao tác Finder hay clipboard thật.

Agent triển khai cũng báo đã thử `NSTextView` ngoài màn hình: từ tiền tố `Đoạn trước. `, đánh dấu `W`, thay bằng `Windows`, rồi chốt `Windows,`, kết quả là `Đoạn trước. Windows,`. Đây là thử AppKit cục bộ, chưa phải thử một bộ gõ đã cài trong ứng dụng khác.

Agent Astra báo kiểm thử độc lập với client giả không cung cấp vùng đánh dấu: gõ `vis` thành `ví`, chuyển sang trạng thái Secure Input, rồi phím `a` được chuyển tiếp và `ví` được giữ nguyên. Đây là mô phỏng, chưa phải thử Secure Input trên hệ thống.

Agent triển khai báo thử định tuyến thao tác AppKit ngoài màn hình cho Telex, VNI, cách đặt dấu, ô bật Finder, hai nút quyền và hai tab. Chưa kiểm tra hiển thị thực tế trên màn hình.

## Bundle

Bundle `dist/NANO MacVietKey.app` có ba tệp với tổng kích thước nội dung 428.156 byte, chiếm 424 KiB theo `du`. Tệp thực thi là Mach-O arm64, kích thước 424.448 byte. `codesign --verify --deep --strict` đạt. Chữ ký là ad hoc, không có Team ID, chưa xác nhận notarization. Lần dựng lại sau sửa dấu mất 6,22 giây trên máy này, bao gồm build, đóng gói và kiểm tra; thời gian có thể thay đổi theo cache.

Agent triển khai báo kiểm tra `--smoke-test-server` đạt trên bundle cuối.

## Chưa xác minh trên máy thật

- Cài, kích hoạt và gỡ Input Method; quyền Accessibility và Input Monitoring, Secure Input, khởi động lại và ngủ máy.
- Gõ và so sánh với XKey trong TextEdit, trình duyệt, VS Code và Terminal, nhất là chọn văn bản, di chuyển con trỏ, autocomplete và chuyển ứng dụng.
- Các phím hai bên bàn phím, bàn phím ngoài và Karabiner khi chạy thực tế.
- Finder với dữ liệu thử, bao gồm quyền bị từ chối, nhiều mục, clipboard bị ghi đè, dán nhanh, hai lần cắt liên tiếp, trùng tên, ổ ngoài, thư mục chỉ đọc và văn bản trong ô đổi tên.
- Kiểm tra trực quan giao diện, VoiceOver và mọi nút. Delivery Gate giao diện: chưa thể xác nhận PASS khi chưa chạy và kiểm tra trực tiếp.
- RAM và CPU khi chạy: chưa đo. Có thể mở Activity Monitor sau khi người dùng chủ động khởi chạy ứng dụng, tìm `NanoMacVietKey`, quan sát cột Memory và CPU trong điều kiện sử dụng cần so sánh.
