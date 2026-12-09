import Carbon
import Foundation

let installedApp = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Input Methods/NANO MacVietKey.app", isDirectory: true)

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("\(message)\n".utf8))
    exit(EXIT_FAILURE)
}

guard let bundle = Bundle(url: installedApp),
      let bundleID = bundle.bundleIdentifier,
      bundle.object(forInfoDictionaryKey: "InputMethodConnectionName") as? String
        == bundleID + "_Connection" else {
    fail("Cần cài NANO MacVietKey.app tại ~/Library/Input Methods trước.")
}

let filter = [kTISPropertyInputSourceID as String: bundleID] as CFDictionary
func installedSource() -> TISInputSource? {
    (TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource])?.first
}

if installedSource() == nil {
    let registration = TISRegisterInputSource(installedApp as CFURL)
    guard registration == noErr else {
        fail("macOS trả mã \(registration) khi đăng ký NANO MacVietKey.")
    }
}

guard let source = installedSource() else {
    fail("macOS chưa liệt kê NANO MacVietKey. Đăng xuất rồi đăng nhập lại sau lần cài đầu tiên.")
}

let enabled = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsEnabled).map {
    CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque($0).takeUnretainedValue())
} == true
if !enabled {
    let enablement = TISEnableInputSource(source)
    guard enablement == noErr else {
        fail("macOS trả mã \(enablement) khi bật NANO MacVietKey.")
    }
}

func isSelected() -> Bool {
    guard let current = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
          let property = TISGetInputSourceProperty(current, kTISPropertyInputSourceID) else { return false }
    return Unmanaged<CFString>.fromOpaque(property).takeUnretainedValue() as String == bundleID
}

if !isSelected() {
    let selection = TISSelectInputSource(source)
    guard isSelected() else {
        fail("macOS chưa chọn NANO MacVietKey (mã \(selection)). Hãy chọn NANO trong menu bàn phím.")
    }
}

print("NANO MacVietKey đang là nguồn nhập hiện tại.")
