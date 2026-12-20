import Foundation

enum BottleEmulation: String, CaseIterable, Identifiable, Sendable {
    case automatic
    case crossArchitecture
    case fex

    var id: String { rawValue }
    var title: String {
        switch self {
        case .automatic: "Automatic"
        case .crossArchitecture: "CrossArchitecture"
        case .fex: "FEX"
        }
    }
}

enum BottleConfiguration {
    private static let urlKey = "cxbottleConfigurationPath"

    static var url: URL? {
        if let path = ProcessInfo.processInfo.environment["PROTONLESS_CXBOTTLE_CONFIG"], !path.isEmpty {
            return URL(filePath: path)
        }
        guard let path = UserDefaults.standard.string(forKey: urlKey), !path.isEmpty else { return nil }
        return URL(filePath: path)
    }

    static func select(_ url: URL) {
        UserDefaults.standard.set(url.path(percentEncoded: false), forKey: urlKey)
    }

    static func environment(at url: URL? = url) -> [String: String] {
        guard let url else { return [:] }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var inEnvironment = false
        var result: [String: String] = [:]
        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("[") && line.hasSuffix("]") {
                inEnvironment = line.dropFirst().dropLast().lowercased() == "environmentvariables"
                continue
            }
            guard inEnvironment, !line.isEmpty, !line.hasPrefix(";;"),
                  let equal = line.firstIndex(of: "=")
            else { continue }
            let key = line[..<equal].trimmingCharacters(in: .whitespaces)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            var value = line[line.index(after: equal)...].trimmingCharacters(in: .whitespaces)
            guard !key.isEmpty, value.first == "\"", let last = value.lastIndex(of: "\"") else { continue }
            value = String(value[value.index(after: value.startIndex)..<last])
            result[key] = value.replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        return result
    }

    static func emulation(at url: URL? = url) -> BottleEmulation {
        switch environment(at: url)["CX_X86_EMULATOR"]?.lowercased() {
        case "crossarch": .crossArchitecture
        case "fex": .fex
        default: .automatic
        }
    }

    static func setEmulation(_ value: BottleEmulation, at url: URL? = url) throws {
        guard let url else {
            throw StepFailure(step: "Save bottle settings", detail: "Choose a cxbottle.conf file first.")
        }
        let content = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        var lines = content.components(separatedBy: .newlines)
        var environmentSection: Int?
        var sectionEnd = lines.count
        for index in lines.indices {
            let line = lines[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if line.lowercased() == "[environmentvariables]" {
                environmentSection = index
                continue
            }
            if environmentSection != nil, line.hasPrefix("["), line.hasSuffix("]") {
                sectionEnd = index
                break
            }
        }

        let setting = "\"CX_X86_EMULATOR\" = \"\(value == .automatic ? "auto" : value == .crossArchitecture ? "crossarch" : "fex")\""
        if let environmentSection {
            for index in (environmentSection + 1)..<sectionEnd {
                if assignment(lines[index])?.key == "CX_X86_EMULATOR" {
                    lines[index] = setting
                    try atomicReplace(url, with: Data(lines.joined(separator: "\n").utf8), step: "Save bottle settings")
                    return
                }
            }
            lines.insert(setting, at: sectionEnd)
        } else {
            if !lines.isEmpty, lines.last?.isEmpty == false { lines.append("") }
            lines += ["[EnvironmentVariables]", setting]
        }
        try atomicReplace(url, with: Data(lines.joined(separator: "\n").utf8), step: "Save bottle settings")
    }

    private static func assignment(_ line: String) -> (key: String, value: String)? {
        guard let equal = line.firstIndex(of: "=") else { return nil }
        let key = line[..<equal].trimmingCharacters(in: .whitespaces)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\""))
        let value = line[line.index(after: equal)...].trimmingCharacters(in: .whitespaces)
        guard !key.isEmpty, value.first == "\"" else { return nil }
        return (key, String(value.dropFirst().prefix(while: { $0 != "\"" })))
    }
}
