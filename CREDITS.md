# Nguồn tham khảo

NANO MacVietKey dùng AppKit và InputMethodKit từ SDK macOS. Bản đầu triển khai quy tắc Telex và VNI bằng Swift. Các dự án dưới đây cung cấp căn cứ để chọn kiến trúc và xây dựng ca kiểm thử.

* [XKey](https://github.com/xmannv/xkey/tree/840b2968f340d539ad2c5f8eeb952642d6af80d9) đặt MIT ở gốc repo. [VNEngine.swift](https://github.com/xmannv/xkey/blob/840b2968f340d539ad2c5f8eeb952642d6af80d9/XKey/Core/Engine/VNEngine.swift) mô tả phần này là bản chuyển từ [OpenKey](https://github.com/tuyenvm/OpenKey/blob/89c2fd3bf258562f2349f89b49d81e2f140c3fc3/LICENSE), dự án dùng GPL-3.0. NANO giữ XKey làm đối chứng và không đóng gói lõi hoặc từ điển XKey.
* [Gõ Nhanh](https://github.com/khaphanspace/gonhanh.org/tree/16157ac4c8879dc3da36893e8d970a7cdae0ef13) đặt BSD 3-Clause ở gốc repo. Riêng [manifest của lõi Rust](https://github.com/khaphanspace/gonhanh.org/blob/16157ac4c8879dc3da36893e8d970a7cdae0ef13/core/Cargo.toml) khai GPL-3.0-or-later. NANO không đóng gói crate này.
* [cmdX](https://github.com/YONN2222/cmdX/tree/1a77a759f432f62440627eb5a6a180a4bebfd8e7) minh họa vấn đề clipboard cập nhật chậm trong Finder. [Tài liệu Apple](https://support.apple.com/en-us/102650) mô tả phím Option + Command + V để di chuyển các mục đã sao chép.

Biểu tượng chữ N và bàn phím được tạo bằng GPT Image trong Codex CLI từ [mô tả thiết kế](docs/art-style.md). [Ảnh gốc dùng để đóng gói](Resources/Artwork/nano-n-keyboard.png).
