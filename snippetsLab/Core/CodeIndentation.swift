import Foundation

nonisolated enum CodeIndentation {
  static func prefix(in text: NSString, at offset: Int) -> String {
    guard (0...text.length).contains(offset) else { return "" }
    let start = text.lineRange(for: NSRange(location: offset, length: 0)).location
    var end = start
    while end < text.length {
      let unit = text.character(at: end)
      guard unit == 0x20 || unit == 0x09 else { break }
      end += 1
    }
    return text.substring(with: NSRange(location: start, length: end - start))
  }
}
