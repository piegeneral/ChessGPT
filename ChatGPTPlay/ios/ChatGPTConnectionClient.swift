import Foundation

struct ChessGPTServerStatus: Decodable {
    let ok: Bool
    let service: String?
    let openAIConfigured: Bool
    let openAIReachable: Bool?
    let connectionError: String?
    let model: String?
}

struct ChatGPTConnectionClient {
    let baseURL: String

    func check() async throws -> ChessGPTServerStatus {
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let base = URL(string: trimmed),
              base.scheme?.lowercased() == "https",
              let url = URL(string: "/health", relativeTo: base) else {
            throw ChatGPTPlayError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ChatGPTPlayError.badResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ChatGPTPlayError.server("Connection test failed (HTTP " + String(http.statusCode) + ").")
        }
        do {
            return try JSONDecoder().decode(ChessGPTServerStatus.self, from: data)
        } catch {
            throw ChatGPTPlayError.server("The URL responded, but it is not a ChessGPT server with the expected health endpoint.")
        }
    }
}
