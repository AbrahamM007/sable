import Foundation

final class KORAVault: Sendable {
    static let shared = KORAVault()

    let rootURL: URL
    let imagesURL: URL
    let videosURL: URL

    private init() {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        self.rootURL = appSupport.appendingPathComponent("KORA", isDirectory: true)
        self.imagesURL = rootURL.appendingPathComponent("images", isDirectory: true)
        self.videosURL = rootURL.appendingPathComponent("videos", isDirectory: true)
        try? fm.createDirectory(at: rootURL, withIntermediateDirectories: true)
        try? fm.createDirectory(at: imagesURL, withIntermediateDirectories: true)
        try? fm.createDirectory(at: videosURL, withIntermediateDirectories: true)
    }

    private func fileURL(_ name: String) -> URL {
        rootURL.appendingPathComponent(name)
    }

    func save<T: Encodable>(_ value: T, to filename: String) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(value) {
            try? data.write(to: fileURL(filename), options: .atomic)
        }
    }

    func load<T: Decodable>(_ type: T.Type, from filename: String) -> T? {
        guard let data = try? Data(contentsOf: fileURL(filename)) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(type, from: data)
    }
}
