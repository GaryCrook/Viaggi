import SwiftUI

/// The game's colours, matching the web version.
enum Palette {
    static let paper = Color(red: 0.953, green: 0.929, blue: 0.882)
    static let card = Color(red: 0.984, green: 0.973, blue: 0.945)
    static let ink = Color(red: 0.110, green: 0.169, blue: 0.227)
    static let ink2 = Color(red: 0.357, green: 0.416, blue: 0.486)
    static let line = Color(red: 0.863, green: 0.824, blue: 0.749)
    static let accent = Color(red: 0.886, green: 0.325, blue: 0.176)
    static let go = Color(red: 0.122, green: 0.478, blue: 0.361)
    static let board = Color(red: 0.071, green: 0.086, blue: 0.110)
    static let board2 = Color(red: 0.106, green: 0.129, blue: 0.165)
    static let amber = Color(red: 1.0, green: 0.761, blue: 0.294)
    static let late = Color(red: 0.788, green: 0.541, blue: 0.420)
    static let cancelled = Color(red: 1.0, green: 0.420, blue: 0.369)
    static let delayed = Color(red: 1.0, green: 0.604, blue: 0.290)
}

func money(_ n: Int) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.locale = Locale(identifier: "en_GB")
    return "£" + (f.string(from: NSNumber(value: n)) ?? "\(n)")
}
