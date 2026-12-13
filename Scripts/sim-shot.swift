// Prints the CGWindowID of the Simulator's window, one per line, largest first.
//
// Used by Scripts/sim-shot.sh. System Events can read a window's position and size but not its
// window number, and `screencapture -l <id>` is the only capture that is safe on a machine being
// used: it copies the window's own buffer, so an occluding or full-screen browser cannot end up
// in the screenshot (which is exactly what happened with region capture).

import CoreGraphics
import Foundation

let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
guard let windows = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
    exit(2)
}

struct Row {
    let id: Int
    let area: Double
    let title: String
}

var rows: [Row] = []
for window in windows {
    let owner = window[kCGWindowOwnerName as String] as? String ?? ""
    guard owner.contains("Corona") || owner.contains("Solar2D") else { continue }
    let bounds = window[kCGWindowBounds as String] as? [String: Any] ?? [:]
    let width = bounds["Width"] as? Double ?? 0
    let height = bounds["Height"] as? Double ?? 0
    // Skip the 1x1 helper windows some Cocoa apps keep around.
    guard width > 100, height > 100 else { continue }
    let id = window[kCGWindowNumber as String] as? Int ?? 0
    let title = window[kCGWindowName as String] as? String ?? ""
    rows.append(Row(id: id, area: width * height, title: title))
}

// One line per window: id, then the title (spaces intact), then the area. The caller picks by
// title — the Simulator keeps a *launcher* window ("Projects", "New Project", …) next to the
// project window, and it is the larger of the two.
for row in rows.sorted(by: { $0.area > $1.area }) {
    print("\(row.id)\t\(row.title.replacingOccurrences(of: "\t", with: " "))\t\(Int(row.area))")
}
