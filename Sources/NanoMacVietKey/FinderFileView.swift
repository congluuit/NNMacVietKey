import AppKit
import ApplicationServices

struct FinderFileView {
    enum Selection: Equatable {
        case empty
        case files(FinderCutState.FileURLs)
    }

    let pid: pid_t
    private let window: AXUIElement
    private let focusedElement: AXUIElement
    private let fileList: AXUIElement
    private let fileListRole: String
    private let windowTitle: String?

    static var frontmostPID: pid_t? {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier == "com.apple.finder" else { return nil }
        return app.processIdentifier
    }

    static func focused(using reader: Reader) -> Self? {
        guard let pid = frontmostPID, AXIsProcessTrusted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        guard reader.value(app, kAXFrontmostAttribute) as? Bool == true,
              let focus = reader.element(app, kAXFocusedUIElementAttribute),
              let window = reader.element(app, kAXFocusedWindowAttribute),
              reader.string(window, kAXRoleAttribute) == kAXWindowRole,
              reader.string(window, kAXSubroleAttribute) == kAXStandardWindowSubrole,
              let children = reader.elements(window, kAXChildrenAttribute) else { return nil }

        for child in children {
            guard let role = reader.string(child, kAXRoleAttribute), role != kAXSheetRole else { return nil }
        }

        guard let list = reader.mainFileList(startingAt: focus, in: window) else { return nil }
        guard frontmostPID == pid else { return nil }

        return Self(pid: pid, window: window, focusedElement: focus, fileList: list.element,
                    fileListRole: list.role, windowTitle: reader.string(window, kAXTitleAttribute))
    }

    func matches(_ other: Self) -> Bool {
        pid == other.pid && windowTitle == other.windowTitle && CFEqual(window, other.window)
            && CFEqual(focusedElement, other.focusedElement) && CFEqual(fileList, other.fileList)
    }

    func selection(using reader: Reader) -> Selection? {
        guard let selected = selectedElements(using: reader) else { return nil }
        if selected.isEmpty { return .empty }

        var urls: [URL] = []
        for item in selected {
            guard let url = reader.itemURL(item, depth: 2),
                  let path = Self.pathURL(for: url) else { return nil }
            urls.append(path)
        }
        guard let files = FinderCutState.FileURLs(urls) else { return nil }
        return .files(files)
    }

    static func pathURL(for url: NSURL) -> URL? {
        url.isFileReferenceURL() ? url.filePathURL : url as URL
    }

    private func selectedElements(using reader: Reader) -> [AXUIElement]? {
        if fileListRole == kAXOutlineRole || fileListRole == kAXTableRole {
            return reader.elements(fileList, kAXSelectedRowsAttribute)
        }

        let direct = reader.elements(fileList, kAXSelectedChildrenAttribute)
        guard fileListRole == "AXCollectionList", direct?.isEmpty != false else { return direct }
        guard let children = reader.elements(fileList, kAXChildrenAttribute) else { return nil }

        var sectionSelections: [AXUIElement] = []
        var foundSection = false
        for child in children {
            guard let role = reader.string(child, kAXRoleAttribute) else { return nil }
            guard role == "AXSectionList" else { continue }
            if let selected = reader.elements(child, kAXSelectedChildrenAttribute) {
                sectionSelections += selected
            } else {
                guard let items = reader.elements(child, kAXChildrenAttribute) else { return nil }
                sectionSelections += items.filter { reader.value($0, kAXSelectedAttribute) as? Bool == true }
            }
            foundSection = true
        }
        return foundSection ? sectionSelections : direct
    }
}

extension FinderFileView {
    struct Reader {
        private static let listRoles: Set<String> = [
            kAXOutlineRole, kAXTableRole, kAXListRole, kAXGridRole, "AXCollectionList"
        ]
        private static let fileViewAncestors: Set<String> = [
            kAXScrollAreaRole, kAXSplitGroupRole, kAXGroupRole, kAXBrowserRole, kAXTabGroupRole
        ]
        private static let fileViewDescendants: Set<String> = [
            kAXRowRole, kAXCellRole, kAXImageRole, kAXStaticTextRole, kAXGroupRole, "AXSectionList"
        ]

        private let deadline = ProcessInfo.processInfo.systemUptime + 0.12

        func mainFileList(startingAt focus: AXUIElement, in window: AXUIElement)
            -> (element: AXUIElement, role: String)? {
            var node = focus
            var list: (element: AXUIElement, role: String)?
            var contentPaneVerified = false

            for _ in 0..<12 {
                if CFEqual(node, window) { return contentPaneVerified ? list : nil }
                guard let role = string(node, kAXRoleAttribute),
                      let parent = element(node, kAXParentAttribute) else { return nil }

                if list == nil {
                    if Self.listRoles.contains(role) {
                        let identifier = string(node, kAXIdentifierAttribute)
                        let isCollection = role == "AXCollectionList" ||
                            (role == kAXListRole && string(node, kAXSubroleAttribute) == "AXCollectionList")
                        list = (node, isCollection ? "AXCollectionList" : role)
                        contentPaneVerified = role == kAXGridRole || isCollection ||
                            identifier == "ListView"
                    } else if !Self.fileViewDescendants.contains(role) {
                        return nil
                    }
                } else if !Self.fileViewAncestors.contains(role) {
                    return nil
                }

                if list?.role == kAXListRole, role == kAXBrowserRole {
                    contentPaneVerified = true
                }

                if !contentPaneVerified, list != nil, role == kAXScrollAreaRole,
                   string(parent, kAXRoleAttribute) == kAXSplitGroupRole {
                    guard let panes = scrollPanes(in: parent),
                          let index = panes.firstIndex(where: { CFEqual($0, node) }) else { return nil }

                    // An outline alone could be the sidebar, even as the only direct scroll child.
                    // Finder's two-pane layout exposes the sidebar first and the main list second.
                    contentPaneVerified = panes.count == 2 && index == 1
                }
                node = parent
            }
            return nil
        }

        private func scrollPanes(in splitGroup: AXUIElement) -> [AXUIElement]? {
            guard let children = elements(splitGroup, kAXChildrenAttribute) else { return nil }
            var panes: [AXUIElement] = []
            for child in children {
                guard let role = string(child, kAXRoleAttribute) else { return nil }
                if role == kAXScrollAreaRole { panes.append(child) }
            }
            return panes
        }

        func itemURL(_ node: AXUIElement, depth: Int) -> NSURL? {
            if let url = url(node, kAXURLAttribute) { return url }
            guard depth > 0, let children = elements(node, kAXChildrenAttribute) else { return nil }

            var found: NSURL?
            for child in children {
                guard let role = string(child, kAXRoleAttribute) else { return nil }
                guard role == kAXCellRole || role == kAXImageRole || role == kAXStaticTextRole ||
                      role == kAXTextFieldRole else { continue }
                guard let url = itemURL(child, depth: depth - 1) else { continue }
                if let found, found != url { return nil }
                found = url
            }
            return found
        }

        func string(_ node: AXUIElement, _ attribute: String) -> String? {
            value(node, attribute) as? String
        }

        func url(_ node: AXUIElement, _ attribute: String) -> NSURL? {
            let raw = value(node, attribute)
            if let url = raw as? NSURL { return url }
            return (raw as? String).flatMap { NSURL(string: $0) }
        }

        func elements(_ node: AXUIElement, _ attribute: String) -> [AXUIElement]? {
            value(node, attribute) as? [AXUIElement]
        }

        func element(_ node: AXUIElement, _ attribute: String) -> AXUIElement? {
            guard let result = value(node, attribute),
                  CFGetTypeID(result) == AXUIElementGetTypeID() else { return nil }
            return unsafeBitCast(result, to: AXUIElement.self)
        }

        fileprivate func value(_ node: AXUIElement, _ attribute: String) -> CFTypeRef? {
            let remaining = deadline - ProcessInfo.processInfo.systemUptime
            guard remaining > 0 else { return nil }
            AXUIElementSetMessagingTimeout(node, Float(min(remaining, 0.02)))
            var result: CFTypeRef?
            guard AXUIElementCopyAttributeValue(node, attribute as CFString, &result) == .success else { return nil }
            return result
        }
    }
}
