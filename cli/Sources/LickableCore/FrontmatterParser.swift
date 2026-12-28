import Foundation

public struct ParsedFrontmatter: Sendable, Equatable {
    public var scalars: [String: String]
    public var lists: [String: [String]]
    public var objectLists: [String: [[String: String]]]
    public var maps: [String: [String: String]]

    public init(
        scalars: [String: String] = [:],
        lists: [String: [String]] = [:],
        objectLists: [String: [[String: String]]] = [:],
        maps: [String: [String: String]] = [:]
    ) {
        self.scalars = scalars
        self.lists = lists
        self.objectLists = objectLists
        self.maps = maps
    }

    public func bool(for key: String) -> Bool? {
        guard let raw = scalars[key]?.lowercased() else { return nil }
        switch raw {
        case "true", "yes", "1": return true
        case "false", "no", "0": return false
        default: return nil
        }
    }

    public func int(for key: String) -> Int? {
        guard let raw = scalars[key] else { return nil }
        return Int(raw.trimmingCharacters(in: .whitespaces))
    }
}

public enum FrontmatterParser {
    public static func parse(markdown: String) -> ParsedFrontmatter? {
        let normalized = markdown.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---" else {
            return nil
        }
        guard let closingIndex = lines.dropFirst().firstIndex(where: {
            $0.trimmingCharacters(in: .whitespaces) == "---"
        }) else {
            return nil
        }

        let yamlLines = Array(lines[1..<closingIndex])
        var result = ParsedFrontmatter()
        var currentBlockKey: String?
        var currentObject: [String: String]?
        var currentObjects: [[String: String]] = []
        var currentSimpleList: [String] = []
        var currentBlockHasListItems = false

        func flushBlock() {
            guard let key = currentBlockKey else { return }
            if currentBlockHasListItems {
                if let obj = currentObject, !obj.isEmpty {
                    currentObjects.append(obj)
                    currentObject = nil
                }
                if !currentObjects.isEmpty {
                    result.objectLists[key] = currentObjects
                    currentObjects = []
                } else if !currentSimpleList.isEmpty {
                    result.lists[key] = currentSimpleList
                    currentSimpleList = []
                }
            } else if let obj = currentObject, !obj.isEmpty {
                result.maps[key] = obj
                currentObject = nil
            }
            currentBlockKey = nil
            currentBlockHasListItems = false
        }

        for rawLine in yamlLines {
            let lineWithoutComment = stripInlineComment(rawLine)
            let trimmed = lineWithoutComment.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }

            let indent = rawLine.prefix(while: { $0 == " " || $0 == "\t" }).count

            if indent == 0 {
                flushBlock()
                guard let colonIdx = trimmed.firstIndex(of: ":") else { continue }
                let key = String(trimmed[..<colonIdx]).trimmingCharacters(in: .whitespaces)
                let valuePart = String(trimmed[trimmed.index(after: colonIdx)...])
                    .trimmingCharacters(in: .whitespaces)

                if valuePart.isEmpty {
                    currentBlockKey = key
                } else if valuePart.hasPrefix("[") && valuePart.hasSuffix("]") {
                    let inner = String(valuePart.dropFirst().dropLast())
                    let items = inner
                        .split(separator: ",")
                        .map { unquote(String($0)) }
                        .filter { !$0.isEmpty }
                    result.lists[key] = items
                } else {
                    result.scalars[key] = unquote(valuePart)
                }
            } else if currentBlockKey != nil {
                if trimmed.hasPrefix("- ") {
                    currentBlockHasListItems = true
                    let afterDash = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                    if let colonIdx = afterDash.firstIndex(of: ":") {
                        if let existing = currentObject, !existing.isEmpty {
                            currentObjects.append(existing)
                        }
                        let subKey = String(afterDash[..<colonIdx]).trimmingCharacters(in: .whitespaces)
                        let subVal = unquote(String(afterDash[afterDash.index(after: colonIdx)...]))
                        currentObject = [subKey: subVal]
                    } else {
                        currentSimpleList.append(unquote(afterDash))
                    }
                } else if let colonIdx = trimmed.firstIndex(of: ":") {
                    let subKey = String(trimmed[..<colonIdx]).trimmingCharacters(in: .whitespaces)
                    let subVal = unquote(String(trimmed[trimmed.index(after: colonIdx)...]))
                    if currentObject == nil {
                        currentObject = [:]
                    }
                    currentObject?[subKey] = subVal
                }
            }
        }
        flushBlock()
        return result
    }

    public static func body(markdown: String) -> String {
        let normalized = markdown.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let closingIndex = lines.dropFirst().firstIndex(where: {
                  $0.trimmingCharacters(in: .whitespaces) == "---"
              }) else {
            return normalized
        }
        let bodyLines = lines.dropFirst(closingIndex + 1)
        return bodyLines.joined(separator: "\n").trimmingCharacters(in: .newlines)
    }

    private static func stripInlineComment(_ line: String) -> String {
        var inSingle = false
        var inDouble = false
        var prev: Character?
        for (idx, ch) in line.enumerated() {
            if ch == "'" && !inDouble {
                inSingle.toggle()
            } else if ch == "\"" && !inSingle && prev != "\\" {
                inDouble.toggle()
            } else if ch == "#" && !inSingle && !inDouble {
                if idx == 0 || prev == " " || prev == "\t" {
                    let endIdx = line.index(line.startIndex, offsetBy: idx)
                    return String(line[..<endIdx])
                }
            }
            prev = ch
        }
        return line
    }

    private static func unquote(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if (trimmed.hasPrefix("\"") && trimmed.hasSuffix("\"") && trimmed.count >= 2) ||
            (trimmed.hasPrefix("'") && trimmed.hasSuffix("'") && trimmed.count >= 2) {
            return String(trimmed.dropFirst().dropLast())
        }
        return trimmed
    }
}
