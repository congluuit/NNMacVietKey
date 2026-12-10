# NANO MacVietKey

Bộ gõ tiếng Việt cho macOS với Telex, VNI, gõ tắt, chế độ Việt/Anh theo từng ứng dụng và Command + X trong Finder. NANO chạy trên thanh menu, dùng InputMethodKit của macOS và xử lý nội dung gõ trên máy.

**Tải bản ổn định cho Apple Silicon, macOS 13 trở lên.** [GitHub Releases](https://github.com/congluuit/NNMacVietKey/releases/latest)

![Giao diện HUD tối với icon Motion IconsRoom, công tắc và ô gõ thử](docs/images/settings-typing.png)

Ở đáy thanh bên, chọn **Sáng** hoặc **Tối** ngay trong thanh trượt có icon mặt trời và mặt trăng. Kiểu gõ, cách đặt dấu và ngôn ngữ theo ứng dụng dùng cùng kiểu thanh trượt. [Xem giao diện sáng](docs/images/settings-typing-light.png)

## Cài đặt lần đầu

1. Tải `NANO-MacVietKey-arm64.zip` từ bản phát hành mới nhất và giải nén.
2. Trong Finder, nhấn **Command + Shift + G**, nhập `~/Library/Input Methods`, rồi chép **NANO MacVietKey.app** ở thư mục gốc của gói tải vào đó. Nếu thư mục chưa có, hãy tạo thư mục đó trong `~/Library`.
3. Chép **NANO MacVietKey.app** bên trong thư mục **Launcher** vào `/Applications` hoặc `~/Applications`. Mở ứng dụng này để vào Cài đặt.
4. Trong Cài đặt NANO, bấm **Chọn NANO làm nguồn nhập**. Nếu macOS chưa liệt kê nguồn nhập, hãy đăng xuất rồi đăng nhập lại. Bạn cũng có thể thêm nguồn từ **Cài đặt hệ thống → Bàn phím → Nhập văn bản → Sửa**, trong nhóm tiếng Việt.

Trong **Cài đặt → Gõ tiếng Việt**, bật **Tự mở khi đăng nhập macOS** và **Chọn NANO khi khởi động** để dùng NANO sau khi đăng nhập. Bạn vẫn có thể đổi nguồn nhập trong phiên làm việc từ thanh menu macOS.
5. Mở menu **VI/EN**, chọn Telex hoặc VNI, rồi thử gõ trong TextEdit. **VI** dùng tiếng Việt, **EN** giữ nguyên các phím bạn gõ.

Gói phát hành hiện được ký ad hoc. Nếu macOS chặn lần mở đầu tiên, xác minh nguồn tải và dùng **Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Vẫn mở** nếu macOS cung cấp nút đó. [Hướng dẫn của Apple](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unidentified-developer-mh40616/mac)

## Gõ tiếng Việt

| Tác vụ | Cách dùng |
| --- | --- |
| Telex | Gõ `tieengs Vieetj` để được “tiếng Việt”. |
| VNI | Gõ `tie6ng1 Vie6t5` để được “tiếng Việt”. |
| Đặt dấu | Chọn dấu mới như “hoà” hoặc dấu cũ như “hòa”. |
| Telex nhanh | Bật tùy chọn, rồi dùng `cc`, `gg`, `kk`, `nn`, `pp`, `qq`, `tt` ở đầu từ để ra `ch`, `gi`, `kh`, `ng`, `ph`, `qu`, `th`. |
| Gõ Việt xen Anh | Bật **Tự khôi phục từ tiếng Anh**. Gõ `vis duj Windows, Office!` bằng Telex để thử “ví dụ Windows, Office!”. |
| Trả lại phím gốc | Nhấn **Esc** khi từ vẫn đang soạn. Ví dụ `as` cho “á”, rồi Esc trả về “as”. |
| Viết hoa đầu câu | Bật tùy chọn để viết hoa chữ đầu tiên sau dấu kết câu và dấu cách, hoặc sau Enter. |
| Đổi Việt/Anh | Dùng menu **VI/EN** hoặc nhấn rồi nhả riêng **Ctrl + Shift**. Tổ hợp này cần quyền Giám sát bàn phím. |

### Chế độ theo ứng dụng

Mở **Cài đặt → Theo ứng dụng** và bật **Nhớ Việt/Anh theo từng ứng dụng**. Sau khi bạn đổi VI/EN trong một ứng dụng, NANO sẽ dùng lại chế độ đó khi bạn quay lại. Bạn cũng có thể chọn trực tiếp một ứng dụng trong Cài đặt, chọn Việt hoặc Anh, hoặc xóa lựa chọn riêng để ứng dụng theo chế độ chung.

### Nguồn nhập và ô autocomplete

Mở **Cài đặt → Tương thích**. Công tắc **Tự động theo nguồn nhập** cho phép NANO xử lý các ô văn bản hỗ trợ Trợ năng khi dùng bàn phím tiếng Anh như ABC. NANO tạm dừng khi macOS chuyển sang bộ gõ khác và dùng lại chế độ Việt/Anh của ứng dụng khi quay lại nguồn nhập phù hợp. Cấp quyền **Giám sát bàn phím** và **Trợ năng** để dùng đường gõ theo bàn phím ABC.

**Tương thích ô tìm kiếm và autocomplete** bật mặc định. Đường chèn riêng dùng cho Chrome, Arc, Spotlight và JetBrains khi ứng dụng cung cấp vùng chữ có thể đối chiếu. NANO chỉ thay từ đang gõ và phần gợi ý đang được chọn ở cuối từ. Claude Code CLI dùng cơ chế nhập văn bản của terminal đang chạy. Một số terminal cung cấp vùng soạn thảo qua InputMethodKit, các terminal khác dùng vùng gõ có gạch chân của macOS.

![Công tắc theo nguồn nhập và tương thích](docs/images/settings-compatibility.png)

## Gõ tắt

Mở **Cài đặt → Gõ tắt**. Nhập chữ viết tắt và nội dung, rồi bấm **Lưu mục**. Trong chế độ VI, gõ `dc` rồi nhấn dấu cách để chèn “địa chỉ” nếu bạn đã lưu mục đó.

**Xuất JSON…** lưu danh sách để sao lưu. **Nhập JSON…** thêm các mục mới và giữ nội dung của những chữ viết tắt trùng. Ví dụ tệp tương thích:

```json
{
  "dc": "địa chỉ",
  "lh": "liên hệ"
}
```

![Bảng chỉnh sửa và sao lưu mục gõ tắt](docs/images/settings-replacements.png)

## Command + X trong Finder

1. Chọn **Command + X trong Finder** trong popup **VI/EN**.
2. Nếu popup hiện **Thiết lập quyền cho Finder…**, cấp **Trợ năng** cho bộ gõ trong `~/Library/Input Methods`. Nút **Hiện bộ gõ trong Finder** mở vị trí của bản này. Nếu NANO hiện yêu cầu **Giám sát bàn phím**, cấp thêm quyền đó. Sau khi cấp quyền, thoát rồi mở lại NANO. Nếu Karabiner đang remap cùng hai phím tắt, hãy tắt riêng rule đó.
3. Chọn tệp hoặc thư mục trong Finder rồi nhấn **Command + X**.
4. Khi banner **Đã cắt … mục** xuất hiện, mở thư mục đích và nhấn **Command + V**. Finder xử lý việc di chuyển và các hộp thoại trùng tên.

**Esc** hủy lượt cắt. Trong ô đổi tên hoặc tìm kiếm, phím tắt vẫn hoạt động như khi sửa văn bản.

![Thiết lập quyền cho Command + X trong Finder](docs/images/settings-finder.png)

## Tự cập nhật

NANO kiểm tra bản ổn định trên GitHub Releases khi chạy và kiểm tra lại mỗi bốn giờ. Tùy chọn **Tự động tải và cài bản ổn định** mặc định bật. NANO xác minh chữ ký Ed25519 của thông tin phát hành và SHA-256 của gói tải. Khi bàn phím và chuột đã nghỉ, NANO thay bộ gõ và ứng dụng mở Cài đặt rồi khởi chạy lại. NANO chờ hoàn tất từ đang soạn hoặc lượt cắt Finder trước khi cài.

Mở **Cài đặt → Cập nhật** để kiểm tra thủ công hoặc tắt chế độ tự cài. macOS có thể yêu cầu cấp lại quyền Giám sát bàn phím và Trợ năng sau khi thay bản ký ad hoc.

![Trang kiểm tra bản phát hành và bật tự cập nhật](docs/images/settings-updates.png)

## Dựng và kiểm thử từ mã nguồn

Cần Xcode với SDK macOS 15.4 trở lên để biên dịch. Bản chạy hỗ trợ macOS 13 trở lên.

```sh
swift test
./Scripts/build-app.sh
```

Kết quả gồm `dist/NANO MacVietKey.app` và `dist/Launcher/NANO MacVietKey.app`. Khi cài bản build thay cho bản cũ, thoát NANO trước, thay đúng hai gói tại các vị trí đã cài rồi mở lại. Cài đặt gõ tắt và kiểu gõ được lưu riêng trong tài khoản macOS.

Để tạo bản phát hành, cập nhật phiên bản ở cả hai plist trong `Resources`, kiểm thử rồi đẩy tag dạng `v0.3.1`. GitHub Actions kiểm thử, đóng gói và đăng ZIP cùng hai tệp xác minh bằng secret `NANO_UPDATE_SIGNING_KEY`. Public key được cố định trong bộ cập nhật. Khóa riêng của kênh cập nhật nằm ngoài repo.

[Xem kiểm thử](QA.md) · [Xem nguồn tham khảo và giấy phép thành phần](CREDITS.md)
