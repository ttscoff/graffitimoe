import AppKit

/// Minimal SGR parser for graffiti.moe `?color=always` output.
enum AnsiParser {
    private static let escape: Character = "\u{001B}"

    private static let palette: [Int: NSColor] = [
        30: NSColor(calibratedRed: 0.15, green: 0.15, blue: 0.15, alpha: 1),
        31: NSColor(calibratedRed: 0.93, green: 0.29, blue: 0.29, alpha: 1),
        32: NSColor(calibratedRed: 0.35, green: 0.78, blue: 0.40, alpha: 1),
        33: NSColor(calibratedRed: 0.95, green: 0.82, blue: 0.28, alpha: 1),
        34: NSColor(calibratedRed: 0.35, green: 0.55, blue: 0.95, alpha: 1),
        35: NSColor(calibratedRed: 0.85, green: 0.40, blue: 0.85, alpha: 1),
        36: NSColor(calibratedRed: 0.30, green: 0.85, blue: 0.90, alpha: 1),
        37: NSColor(calibratedWhite: 0.92, alpha: 1),
        90: NSColor(calibratedWhite: 0.55, alpha: 1),
        91: NSColor(calibratedRed: 1.0, green: 0.45, blue: 0.45, alpha: 1),
        92: NSColor(calibratedRed: 0.45, green: 0.95, blue: 0.50, alpha: 1),
        93: NSColor(calibratedRed: 1.0, green: 0.92, blue: 0.40, alpha: 1),
        94: NSColor(calibratedRed: 0.50, green: 0.70, blue: 1.0, alpha: 1),
        95: NSColor(calibratedRed: 0.95, green: 0.55, blue: 0.95, alpha: 1),
        96: NSColor(calibratedRed: 0.45, green: 0.95, blue: 1.0, alpha: 1),
        97: NSColor.white,
    ]

    static func attributedString(
        from input: String,
        font: NSFont = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular),
        defaultColor: NSColor = .white
    ) -> NSAttributedString {
        let result = NSMutableAttributedString()
        var fg = defaultColor
        var bold = false
        var i = input.startIndex

        while i < input.endIndex {
            if input[i] == escape {
                let next = input.index(after: i)
                guard next < input.endIndex, input[next] == "[" else {
                    result.append(plain(String(input[i]), font: font, color: fg, bold: bold, defaultColor: defaultColor))
                    i = next
                    continue
                }
                var j = input.index(after: next)
                while j < input.endIndex, input[j].isNumber || input[j] == ";" {
                    j = input.index(after: j)
                }
                guard j < input.endIndex, input[j] == "m" else {
                    result.append(plain(String(input[i]), font: font, color: fg, bold: bold, defaultColor: defaultColor))
                    i = next
                    continue
                }
                let codes = String(input[input.index(after: next)..<j])
                    .split(separator: ";")
                    .compactMap { Int($0) }
                if codes.isEmpty {
                    fg = defaultColor
                    bold = false
                } else {
                    for code in codes {
                        switch code {
                        case 0:
                            fg = defaultColor
                            bold = false
                        case 1:
                            bold = true
                        case 22:
                            bold = false
                        case 39:
                            fg = defaultColor
                        default:
                            if let color = palette[code] {
                                fg = color
                            }
                        }
                    }
                }
                i = input.index(after: j)
                continue
            }

            var end = i
            while end < input.endIndex, input[end] != escape {
                end = input.index(after: end)
            }
            result.append(plain(String(input[i..<end]), font: font, color: fg, bold: bold, defaultColor: defaultColor))
            i = end
        }

        return result
    }

    private static func plain(
        _ text: String,
        font: NSFont,
        color: NSColor,
        bold: Bool,
        defaultColor: NSColor
    ) -> NSAttributedString {
        let useFont: NSFont
        if bold, let boldFont = NSFont(descriptor: font.fontDescriptor.withSymbolicTraits(.bold), size: font.pointSize) {
            useFont = boldFont
        } else {
            useFont = font
        }
        return NSAttributedString(string: text, attributes: [
            .font: useFont,
            .foregroundColor: color,
        ])
    }
}
