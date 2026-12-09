# Kế hoạch phát triển NANO MacVietKey

Ngày khảo sát: 09/12/2026. Phạm vi hiện tại là chọn nền mã và thống nhất hành vi. Chưa khởi tạo dự án ứng dụng.

**Đề xuất dùng XKey làm nền**, vì đây là bộ gõ cho kết quả tốt nhất trong trải nghiệm của bạn. Bản đầu nên giữ nguyên đường xử lý tiếng Việt đã chạy tốt, thêm cách đổi Việt/Anh bằng Ctrl + Shift và một tùy chọn cắt tệp trong Finder. Tiêu chí đáng để chuyển sang NANO là gõ ít nhất tốt bằng bản XKey bạn đang dùng, đồng thời biết ngay khi nào có thể nhấn Command + V để di chuyển tệp.

## Cập nhật khi bắt đầu triển khai

Kết quả kiểm tra từng thành phần đã thay đổi lựa chọn ban đầu. Lõi XKey mô tả mình là bản chuyển từ OpenKey. Lõi Rust của Gõ Nhanh khai GPL trong manifest dù giấy phép ở gốc repo là BSD. Bản đầu dùng Swift, AppKit và InputMethodKit, tự triển khai quy tắc ghép dấu và giữ XKey 1.2.32 làm đối chứng. Xem [bằng chứng theo từng thành phần](CREDITS.md) và [phân công trong phiên](docs/phien-trien-khai.md). Các đề xuất khảo sát bên dưới được giữ lại để đối chiếu.

## 1. Các mã nguồn đáng dùng

Ngày dưới đây là ngày commit gần nhất trên nhánh mặc định tại thời điểm khảo sát, tính theo giờ Việt Nam. Các liên kết dẫn đến phiên bản đã xem. Đây là khảo sát mã nguồn, chưa phải kết quả chạy thử trên máy.

| Dự án | Cập nhật | Giấy phép của repo | Phần có thể dùng | Điểm cần cân nhắc |
| :--- | :--- | :--- | :--- | :--- |
| [XKey](https://github.com/xmannv/xkey/tree/840b2968f340d539ad2c5f8eeb952642d6af80d9) | 01/12/2026 | MIT | Bộ gõ Swift, giao diện cài đặt và xử lý khác biệt giữa các ứng dụng. Phù hợp nhất để giữ trải nghiệm hiện có. | Có cả app bắt sự kiện bàn phím và input method riêng. Phải xác định bạn đang dùng chế độ nào trước khi chọn mặc định. |
| [Gõ Nhanh](https://github.com/khaphanspace/gonhanh.org/tree/16157ac4c8879dc3da36893e8d970a7cdae0ef13) | 09/12/2026 | BSD 3-Clause | [Lõi Rust và các ca kiểm thử](https://github.com/khaphanspace/gonhanh.org/blob/16157ac4c8879dc3da36893e8d970a7cdae0ef13/core/tests/engine_test.rs) giúp đối chiếu cách xử lý chuỗi phím. Là ứng viên dự phòng nếu XKey không đạt thử nghiệm. | Chọn lõi này cho app Swift sẽ thêm phần tích hợp Rust và phải kiểm tra lại hành vi gõ trong từng app. |
| [OpenKey](https://github.com/tuyenvm/OpenKey/tree/89c2fd3bf258562f2349f89b49d81e2f140c3fc3) | 15/06/2026 | GPL-3.0 | [Engine.cpp](https://github.com/tuyenvm/OpenKey/blob/89c2fd3bf258562f2349f89b49d81e2f140c3fc3/Sources/OpenKey/engine/Engine.cpp) là nguồn tham khảo khi phân tích một quy tắc dấu cho kết quả khác nhau giữa hai bộ gõ. | Chỉ so sánh hành vi trong hướng đề xuất. Không đưa mã GPL vào NANO khi chưa chốt giấy phép phân phối. |
| [cmdX](https://github.com/YONN2222/cmdX/tree/1a77a759f432f62440627eb5a6a180a4bebfd8e7) | 21/11/2026 | MIT | [KeyInterceptor.swift](https://github.com/YONN2222/cmdX/blob/1a77a759f432f62440627eb5a6a180a4bebfd8e7/cmdX/KeyInterceptor.swift) kiểm tra Finder đang ở trước, tránh ô sửa văn bản và đợi clipboard đổi trước khi phát âm báo. | Phần xác nhận dựa vào bộ đếm thay đổi clipboard. Với NANO, cần đối chiếu cả các mục tệp trước khi báo số lượng hoặc cho di chuyển. |

**XKey có giao diện riêng.** Repo có [cửa sổ Settings](https://github.com/xmannv/xkey/blob/840b2968f340d539ad2c5f8eeb952642d6af80d9/XKey/UI/SettingsView.swift), [bộ xử lý sự kiện bàn phím](https://github.com/xmannv/xkey/blob/840b2968f340d539ad2c5f8eeb952642d6af80d9/XKey/EventHandling/EventTapManager.swift) và [XKeyIM dùng InputMethodKit](https://github.com/xmannv/xkey/blob/840b2968f340d539ad2c5f8eeb952642d6af80d9/XKeyIM/XKeyIMController.swift). Vì vậy, ít nhất với repo này, XKey là một bộ gõ độc lập. Chưa xác minh phiên bản hoặc chế độ đang chạy trên máy bạn. Cần ghi lại hai thông tin đó để tránh lấy nhầm bản làm mốc.

**Quyết định trước khi fork.** Đối chiếu giấy phép từng phần định giữ, kể cả mã có nguồn gốc từ dự án khác, từ điển, tài nguyên, thư viện và bộ cập nhật. Ghi nguồn, phiên bản và thông báo bản quyền cần giữ trong CREDITS.md cùng bản license tương ứng. Dùng bundle ID, mục đăng nhập và cấu hình cập nhật riêng cho NANO. Nếu chưa rõ quyền tái phân phối một thành phần thiết yếu, khoanh phần đó để xác minh trước khi đưa vào bản phát hành.

## 2. Trải nghiệm bản đầu

**Gõ tiếng Việt.** Hỗ trợ Telex, VNI và Unicode dựng sẵn. Giữ hành vi của bản đối chứng với bỏ dấu muộn, sửa dấu, gõ đ và các nguyên âm có mũ hoặc râu, lặp phím để trả chữ, Backspace và chữ hoa. Chuyển sang tiếng Anh phải gõ được nguyên văn ngay cả khi từ trước đang nhập dở. Giữ cách đặt dấu người dùng chọn, chẳng hạn “hòa” hoặc “hoà”. Đưa gõ tắt, bảng mã cũ và tự nhớ chế độ theo ứng dụng vào đợt sau nếu chưa có nhu cầu thực tế. Tắt dịch, tra cứu trực tuyến và kiểm tra cập nhật từ máy chủ của bản gốc trong bản thử.

**Đổi Việt/Anh.** Khi người dùng nhấn rồi nhả riêng Ctrl và Shift, NANO đổi chế độ đúng một lần lúc cả hai đã nhả. Chấp nhận hai thứ tự nhấn và hai bên bàn phím. Nếu có phím khác, nút chuột hoặc modifier thứ ba khi đang giữ, hủy lượt chuyển. Ctrl + Shift + Tab và Ctrl + Shift + mũi tên vẫn đến ứng dụng. Xóa trạng thái phím tạm khi máy ngủ hoặc mất luồng sự kiện. Chốt từ đang gõ rồi đổi chế độ nội bộ, giữ nguyên nguồn bàn phím của macOS trong chế độ app độc lập. Dùng một nơi duy nhất nhận tổ hợp này để tránh app và XKeyIM cùng đảo chế độ.

**Giao diện.** Thanh menu hiện chữ VI hoặc EN. Nhấn vào để đổi ngay hoặc mở Cài đặt. Trang Gõ tiếng Việt có kiểu gõ, cách đặt dấu, phím chuyển và vùng gõ thử. Trang Finder có ô “Dùng Command + X để di chuyển tệp trong Finder”, mặc định tắt, kèm câu giải thích “Chọn tệp, nhấn Command + X, rồi mở thư mục đích và nhấn Command + V.” Cho phép dùng tính năng Finder ngay cả khi bộ gõ ở EN. Phản hồi ngắn trên màn hình không giành focus, không cần mở Trung tâm thông báo, có nội dung đọc được bằng VoiceOver.

## 3. Command + X trong Finder

macOS đã hỗ trợ Command + X để cắt văn bản. Với tệp, Finder cho sao chép bằng Command + C rồi di chuyển sang thư mục hiện tại bằng Option + Command + V. NANO tận dụng chính thao tác này để Finder xử lý xung đột tên, quyền ghi và tiến trình di chuyển. [Phím tắt của Apple](https://support.apple.com/en-us/102650)

| Tình huống | Hành vi của NANO |
| :--- | :--- |
| Chọn ba mục trong Finder, nhấn Command + X | Kiểm tra cửa sổ, vùng chọn và tiêu điểm. Ghi nhận các mục đã chọn, gửi Copy cho Finder rồi đợi clipboard có đúng các URL tệp tương ứng. Khi khớp, hiện **“Đã chọn 3 mục để di chuyển. Nhấn Command + V ở thư mục đích.”** Tệp vẫn ở chỗ cũ. |
| Clipboard chưa kịp cập nhật | Giữ trạng thái chờ trong thời gian ngắn. Không dùng dữ liệu cũ, không báo đã nhận tệp. Nếu người dùng dán ngay trong Finder khi còn chờ, chặn riêng lượt dán đó và báo “Chưa sẵn sàng. Hãy nhấn lại Command + V.” Nếu hết thời gian chờ, hủy lượt cắt và báo không xác nhận được. |
| Nhấn Command + V ở thư mục đích | Kiểm tra lại tiêu điểm, thế hệ clipboard và danh sách tệp. Chỉ khi còn khớp mới gửi Option + Command + V một lần, xóa trạng thái chờ và để Finder xử lý. Không báo “Đã di chuyển” chỉ vì đã gửi phím. |
| Nhấn Esc, sao chép nội dung khác, tắt tính năng hoặc thoát NANO | Hủy trạng thái cắt. Không xóa tệp, không xóa clipboard của người dùng. Command + V sau đó hoạt động bình thường. |
| Đổi tên tệp, gõ trong ô tìm kiếm, dùng hộp thoại hoặc chuyển ra ứng dụng khác | Giữ nguyên Cut/Paste của văn bản và phím tắt ứng dụng. Nếu không xác định được tiêu điểm hay vùng chọn, để Finder xử lý phím gốc. Không gửi phím tổng hợp sang cửa sổ vừa giành focus. |
| Không có mục nào được chọn | Không dùng lại lần cắt trước. Khi xác định chắc chắn đang ở danh sách tệp trống, báo “Hãy chọn tệp hoặc thư mục trước.” |

Chỉ giữ trạng thái lượt cắt trong RAM. Đánh dấu sự kiện NANO tự gửi để nó không nhận lại phím của chính mình. Kiểm tra clipboard ngoài callback bàn phím, gắn mỗi yêu cầu với một số thứ tự để kết quả chậm của lần X trước không ghi đè lần X sau. Không tự di chuyển, xóa, đổi tên hay làm mờ tệp. Khi Finder hỏi thay thế, người dùng vẫn có thể hủy ngay trong hộp thoại của Finder.

**Dùng cùng Karabiner.** Khi bật tùy chọn, hướng dẫn tắt riêng rule Command + X/V dành cho Finder đang dùng. Các rule khác giữ nguyên. NANO không chỉnh cấu hình Karabiner. Nếu muốn tiếp tục dùng rule cũ, để tùy chọn của NANO tắt.

## 4. Trình tự triển khai và nghiệm thu

| Mốc | Việc thực hiện sau khi duyệt hướng | Điều kiện qua mốc |
| :--- | :--- | :--- |
| 1. Lấy mốc đối chứng | Trên M1 Max, ghi phiên bản macOS, bản XKey, chế độ gõ, nguồn bàn phím và các lỗi bạn hay gặp. Lưu chuỗi phím giả lập và kết quả mong muốn. Chạy riêng từng bộ gõ. | Tái hiện được từng lỗi đã biết hoặc ghi rõ trường hợp chưa tái hiện. Có kết quả XKey để so sánh trước và sau khi sửa. |
| 2. Tạo bản NANO dùng thử | Sau khi chốt nguồn và license, fork phiên bản đã chọn. Giữ lõi gõ và cấu hình tương thích cần thiết. Tách cài đặt, thêm menu VI/EN và Ctrl + Shift. | Gõ đúng các ca đối chứng ở bảng dưới. Đổi chế độ liên tiếp 100 lần không bỏ lượt, không đảo hai lần và không nuốt phím tắt có phím thứ ba. Đây là mục tiêu thử nghiệm. |
| 3. Thử tính năng Finder riêng | Kiểm chứng cách lấy vùng chọn và xác nhận clipboard trên bản macOS thực tế. Thử cả khi quyền bị từ chối. Sau đó mới nối vào cùng luồng nhận phím của NANO. | Không báo sẵn sàng khi thiếu bằng chứng, không di chuyển nhầm tệp, không làm hỏng Cut/Paste văn bản. Khi tính năng tắt, Finder hoạt động như trước. |
| 4. Dùng hằng ngày và đóng gói | Dùng NANO thay XKey trong công việc thật. Ghi lỗi bằng chuỗi phím mẫu do người dùng chủ động cung cấp. Thử cài mới, thoát, khởi động lại và gỡ app. | Các ca dưới đây đạt trên phiên bản macOS công bố hỗ trợ. Không còn lỗi mất chữ, lặp chữ hoặc di chuyển nhầm trong bộ thử. Nếu phân phối ngoài máy cá nhân, ký và notarize bản phát hành. |

### Bộ ca kiểm thử tối thiểu

* **Chuỗi phím.** Telex với `tieengs Vieetj` và VNI với `tie6ng1 Vie6t5` đều phải cho “tiếng Việt”. Thử tiếp sửa dấu, xóa giữa từ, dán đoạn tiếng Việt, chọn rồi gõ đè, di chuyển con trỏ bằng chuột và đổi app khi đang gõ dở. Không sửa nhầm văn bản đứng trước con trỏ.
* **Khác biệt giữa ứng dụng.** Dùng TextEdit làm mốc. Trong Safari/Chrome thử riêng thanh địa chỉ có gợi ý và ô soạn web. Trong VS Code thử gõ mã và autocomplete. Trong Terminal thử sửa lệnh đang nhập. So từng trường hợp với XKey cùng cấu hình, lưu cả kết quả thực tế và mong đợi. Đo độ trễ phím đến chữ hiển thị bằng cùng phương pháp trên cùng máy nếu có cảm giác gõ chậm hơn.
* **Phím chuyển.** Thử hai bên Ctrl/Shift, đảo thứ tự nhấn và nhả, giữ lâu, chọn văn bản bằng phím, chuyển tab, khóa rồi mở máy. Thử với bàn phím ngoài và các rule Karabiner còn bật.
* **Tệp và thư mục.** Dùng dữ liệu thử, kiểm tra cả nguồn lẫn đích. Thử một tệp, nhiều mục, thư mục có tệp con, trùng tên rồi hủy, ổ ngoài, đích chỉ đọc, clipboard bị ghi đè, hai lần X liên tiếp và nhấn V thật nhanh. Thử cả đổi tên trong Finder rồi cắt một phần tên. Mỗi ca ghi riêng thông báo NANO, kết quả Finder và vị trí cuối của từng mục.
* **Quyền và riêng tư.** Kiểm tra quyền Accessibility và Input Monitoring thực sự cần cho từng chế độ, chỉ yêu cầu khi dùng phần cần quyền. Nếu thiếu quyền cho phím tắt, cho đổi VI/EN bằng menu khi chế độ gõ còn hoạt động. Với Secure Input hoặc trường mật khẩu, bỏ qua xử lý bàn phím và xóa bộ đệm đang gõ. Không lưu lịch sử phím, nội dung clipboard hay đường dẫn tệp vào log.

**Điểm chốt trước khi viết code:** chọn fork XKey theo đề xuất hoặc đổi nền sau khi đối chiếu bản bạn đang dùng. Bước đầu tiên sau khi chốt là ghi lại hành vi gõ hiện nay và thử ba thao tác trên máy thật: đổi VI/EN giữa một từ, cắt phần chữ trong tên tệp, rồi cắt chính tệp đó. Ba thao tác này giúp phát hiện sớm việc NANO can thiệp sai ngữ cảnh.
