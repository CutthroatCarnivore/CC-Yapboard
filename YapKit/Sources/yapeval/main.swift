// Measures word error rate of the app's own transcriber: yapeval <folder with *.wav + *.txt> <model>
import Foundation
import YapSpeech

func words(_ s: String) -> [String] {
    s.lowercased().replacingOccurrences(of: "mr. ", with: "mister ").replacingOccurrences(of: "mr ", with: "mister ").replacingOccurrences(of: "’", with: "'").split { !($0.isLetter || $0.isNumber || $0 == "'") }.map(String.init)
}
func distance(_ a: [String], _ b: [String]) -> Int {
    var row = Array(0...b.count)
    for i in 0..<a.count {
        var diagonal = row[0]; row[0] = i + 1
        for j in 0..<b.count {
            let cost = min(row[j + 1] + 1, row[j] + 1, diagonal + (a[i] == b[j] ? 0 : 1))
            diagonal = row[j + 1]; row[j + 1] = cost
        }
    }
    return row[b.count]
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let model: YapModel = CommandLine.arguments.count > 2 && CommandLine.arguments[2] == "quick" ? .quick : .accurate
let scribe = Scribe(base: FileManager.default.temporaryDirectory.appendingPathComponent("yapmodels"))
try await scribe.prepare(model)
let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).filter { $0.pathExtension == "wav" }.sorted { $0.path < $1.path }
var wrong = 0, total = 0, plain = 0
let start = Date()
for file in files {
    let truth = words(try String(contentsOf: file.deletingPathExtension().appendingPathExtension("txt"), encoding: .utf8))
    let result = try await scribe.transcribe(file)
    let miss = distance(truth, words(result.text))
    wrong += miss; total += truth.count
    if !result.text.contains(where: \.isUppercase) { plain += 1 }
    if miss > 1 { print("  want: \(truth.joined(separator: " "))") }
    print("\(miss)/\(truth.count) [\(result.language)] \(result.text)")
}
print(String(format: "RESULT %@ clips=%d words=%d wrong=%d WER=%.2f%% uncapitalized=%d seconds=%.0f", model.name, files.count, total, wrong, 100 * Double(wrong) / Double(max(total, 1)), plain, Date().timeIntervalSince(start)))

// Extra files after the model name are just transcribed and printed.
for path in CommandLine.arguments.dropFirst(3) {
    let result = try await scribe.transcribe(URL(fileURLWithPath: path))
    print("EXTRA \((path as NSString).lastPathComponent) [\(result.language)] <\(result.text)>")
}
