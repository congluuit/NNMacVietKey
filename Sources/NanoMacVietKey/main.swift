import ApplicationServices
import AppKit
import Darwin
import InputMethodKit

switch CommandLine.arguments.dropFirst().first {
case "--smoke-test", "--smoke-test-server":
    guard Bundle.main.bundleIdentifier == InputSource.bundleID,
          Bundle.main.object(forInfoDictionaryKey: "InputMethodConnectionName") as? String
            == InputSource.connectionName,
          Bundle.main.object(forInfoDictionaryKey: "InputMethodServerControllerClass") as? String
            == "NanoInputController",
          NSClassFromString("NanoInputController") === NanoInputController.self else {
        print("Không đọc được cấu hình InputMethodKit trong gói ứng dụng.")
        exit(EXIT_FAILURE)
    }
    if CommandLine.arguments[1] == "--smoke-test-server" {
        guard let server = IMKServer(name: InputSource.connectionName, bundleIdentifier: InputSource.bundleID) else {
            print("Không khởi tạo được máy chủ InputMethodKit.")
            exit(EXIT_FAILURE)
        }
        withExtendedLifetime(server) {
            print("Đã khởi tạo máy chủ InputMethodKit.")
        }
    } else {
        print("Gói NANO MacVietKey và lớp InputMethodKit hợp lệ.")
    }
    exit(EXIT_SUCCESS)
case "--check-input-source":
    if InputSource.isRegistered {
        print("NANO MacVietKey đã có trong danh sách nguồn nhập của macOS.")
        exit(EXIT_SUCCESS)
    }
    print("Chưa thấy NANO MacVietKey trong danh sách nguồn nhập của macOS.")
    exit(EXIT_FAILURE)
case "--check-permissions":
    print("inputMonitoring=\(CGPreflightListenEventAccess())")
    print("accessibility=\(AXIsProcessTrusted())")
    print("postEvents=\(CGPreflightPostEventAccess())")
    exit(EXIT_SUCCESS)
default:
    break
}

let app = NSApplication.shared
let delegate: NSApplicationDelegate = Bundle.main.bundleIdentifier == SettingsLauncher.bundleID
    ? SettingsLauncher() : AppDelegate()
app.delegate = delegate
app.run()
