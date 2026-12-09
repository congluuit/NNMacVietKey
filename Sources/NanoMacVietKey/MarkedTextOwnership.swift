import Foundation

struct MarkedTextOwnership {
    private let start: Int?
    private var confirmedStart: Int?

    init(selection: NSRange) {
        start = selection.location == NSNotFound ? nil : selection.location
    }

    mutating func stillOwns(marked: NSRange, selected: NSRange, textLength: Int) -> Bool {
        if marked.location != NSNotFound {
            let (end, overflow) = marked.location.addingReportingOverflow(marked.length)
            guard !overflow, marked.length == textLength,
                  (confirmedStart ?? start ?? marked.location) == marked.location,
                  selected.location == NSNotFound || selected == marked ||
                    (selected.location == end && selected.length == 0) else {
                return false
            }
            confirmedStart = marked.location
            return true
        }

        guard confirmedStart == nil else { return false }
        if let start, selected.location != NSNotFound {
            let (end, overflow) = start.addingReportingOverflow(textLength)
            guard !overflow, selected.length == 0,
                  selected.location == start || selected.location == end else { return false }
        }
        // Some IMKit clients handle inline composition without exposing document ranges.
        return true
    }
}
