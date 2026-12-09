# Thử NANO trên máy cá nhân

Các bước dưới đây dành cho lần đầu chủ máy bật NANO. Bản build và unit test không tự thay đổi nguồn nhập, cấp quyền hoặc thao tác với tệp trong Finder.

## Đối chiếu bộ gõ

1. Trước khi bật NANO, mở TextEdit và gõ một đoạn ngắn bằng XKey 1.2.32. Ghi lại kiểu gõ, ví dụ gặp lỗi và vị trí con trỏ. Chỉ dùng văn bản tự tạo để thử.
2. Khi thử NANO, tạm dừng trình xử lý bàn phím khác và chọn đúng nguồn nhập NANO. Không cần gỡ XKey. Kiểm tra Telex với `tieengs Vieetj`, VNI với `tie6ng1 Vie6t5`. Cả hai phải cho “tiếng Việt”.
3. Gõ `ddawng` để được “đăng”. Thử tiếp Backspace, bấm vào giữa từ, chọn một đoạn rồi gõ đè, đổi cửa sổ khi đang gõ dở. Mỗi lần kiểm tra cả nội dung và vị trí con trỏ.
4. Nhấn rồi nhả Ctrl + Shift, sau đó gõ nguyên văn `as is`. Ở chế độ EN chữ phải giữ nguyên. Nhấn lại để trở về VI. Nhấn Ctrl + Shift + Tab trong trình duyệt và kiểm tra trạng thái VI/EN vẫn giữ nguyên.
5. Lặp lại các ca có sửa dấu trong thanh địa chỉ Safari, ô nhập trên web, trình soạn thảo VS Code và dòng lệnh Terminal chưa thực thi. Ghi riêng kết quả từng app. Mục tiêu là phát hiện cả lỗi tương tác với autocomplete.

## Chat xen tiếng Anh khi vẫn ở VI

Gõ từng phím trong TextEdit, rồi lặp lại trong đúng ô chat thường dùng. Với Telex, thử chuỗi `vis duj Windows` để được “ví dụ Windows”. Dừng ngay sau chữ s để xem từ đang soạn, sau đó thử riêng ba cách kết thúc: dấu cách, dấu phẩy và Enter. Enter trong ứng dụng chat có thể gửi tin, hãy dùng cuộc trò chuyện thử hoặc bản nháp.

Thử tiếp “dùng Windows rồi”, “Windows, Windows.” và “Windows 11”. Đổi một chữ bằng Backspace giữa lúc gõ Windows, di chuyển con trỏ bằng chuột rồi gõ chèn cạnh đoạn có sẵn. Kiểm tra nội dung trước và sau con trỏ, số lần xuất hiện của mỗi từ và vị trí dấu cách. Khi có lỗi, ghi ứng dụng, kiểu gõ và chuỗi phím ngắn nhất tái hiện được.

## Kiểm tra Finder với dữ liệu thử

Tạo hai thư mục rỗng tên Nguồn và Đích. Trong Nguồn, tạo hai tệp trống có tên khác nhau. Dùng hai tệp này cho toàn bộ lần thử đầu tiên. Trong Karabiner, tạm tắt riêng rule cắt và dán của Finder nếu đang bật.

1. Khi tùy chọn Finder của NANO đang tắt, kiểm tra các phím tắt của Finder giữ nguyên. Bật tùy chọn, chọn hai tệp rồi nhấn Command + X. Thông báo cần xác nhận đúng hai mục. Hai tệp vẫn phải nằm trong Nguồn.
2. Mở Đích, nhấn Command + V một lần. Kiểm tra đúng hai mục có trong Đích và không còn trong Nguồn. Khi thử lại với một tệp trùng tên, hủy từ hộp thoại Finder và xác minh cả hai bản gốc còn nguyên.
3. Nhấn Return để sửa tên tệp, bôi đen một phần tên rồi nhấn Command + X. Chỉ phần chữ đã chọn được cắt. Thử tương tự trong ô tìm kiếm.
4. Cắt một mục, sau đó sao chép nội dung khác trước khi dán. NANO không được di chuyển mục cũ. Lặp lại với Esc, hai lần X liên tiếp và nhấn V ngay sau X.
5. Kiểm tra với Finder mở nhiều cửa sổ, Desktop và đích chỉ đọc. Ghi trường hợp NANO chọn bỏ qua vì không nhận diện được vùng chọn. Chỉ thử trên ổ ngoài hoặc iCloud sau khi các ca cục bộ đạt.

## Đo tài nguyên

Trên cùng máy, vào Activity Monitor, tìm tiến trình của từng bộ gõ. Chạy từng bộ gõ riêng với cùng tài liệu và cùng kiểu gõ. Ghi Memory và % CPU sau một phút không gõ, trong lúc gõ liên tục và sau khi ngừng. Với NANO, lặp lại khi tắt và bật tùy chọn Finder. Ghi cả phiên bản macOS, máy và bộ gõ, tránh suy từ kích thước bundle sang RAM thực dùng.

## Trở về cấu hình trước

Chọn lại nguồn nhập trước đó trong menu bàn phím macOS, tắt tùy chọn Finder của NANO rồi khôi phục rule Karabiner nếu cần. Đối chiếu bằng đoạn văn ở bước đầu và thử lại Cut/Paste văn bản.
