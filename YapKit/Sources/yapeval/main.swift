// Measures word error rate of the app's own transcriber: yapeval <folder with *.wav + *.txt> <model>
import Foundation
import YapSpeech

func words(_ s: String) -> [String] {
    s.lowercased().replacingOccurrences(of: "’", with: "'").split { !($0.isLetter || $0.isNumber || $0 == "'") }.map(String.init)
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
var wrong = 0, total = 0
let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).filter { $0.pathExtension == "wav" }.sorted { $0.path < $1.path }
for file in files {
    let truth = words(try String(contentsOf: file.deletingPathExtension().appendingPathExtension("txt"), encoding: .utf8))
    let result = try await scribe.transcribe(file)
    let miss = distance(truth, words(result.text))
    wrong += miss; total += truth.count
    print("\(miss)/\(truth.count) [\(result.language)] \(result.text)")
}
print(String(format: "RESULT %@ clips=%d words=%d wrong=%d WER=%.2f%%", model.name, files.count, total, wrong, 100 * Double(wrong) / Double(max(total, 1))))
