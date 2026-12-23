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
              let url = URL(string: "/api/test", relativeTo: base) else {
            throw ChatGPTPlayError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 30
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ChatGPTPlayError.badResponse
        }
        do {
            let status = try JSONDecoder().decode(ChessGPTServerStatus.self, from: data)
            if !(200..<300).contains(http.statusCode), status.connectionError == nil {
                throw ChatGPTPlayError.server("Connection test failed (HTTP " + String(http.statusCode) + ").")
            }
            return status
        } catch let error as ChatGPTPlayError {
            throw error
        } catch {
            throw ChatGPTPlayError.server("The URL responded, but it is not a ChessGPT server with the expected health endpoint.")
        }
    }
}
