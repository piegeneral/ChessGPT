import Foundation

struct ChatGPTPlayRequest: Encodable {
    let fen: String
    let moveHistory: [String]
    let legalMoves: [String]
}

struct ChatGPTPlayResponse: Decodable {
    let move: String
    let explanation: String
}

enum ChatGPTPlayError: LocalizedError {
    case invalidURL
    case badResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Enter a valid HTTPS ChessGPT server URL in Settings."
        case .badResponse: return "The ChessGPT server returned an unexpected response."
        case .server(let message): return message
        }
    }
}

struct ChatGPTPlayClient {
    let baseURL: String

    func chooseMove(fen: String, moveHistory: [String], legalMoves: [String]) async throws -> ChatGPTPlayResponse {
        guard !legalMoves.isEmpty else {
            throw ChatGPTPlayError.server("There are no legal moves in this position.")
        }
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let base = URL(string: trimmed),
              base.scheme?.lowercased() == "https",
              let url = URL(string: "/api/play", relativeTo: base) else {
            throw ChatGPTPlayError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            ChatGPTPlayRequest(fen: fen, moveHistory: moveHistory, legalMoves: legalMoves)
        )
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ChatGPTPlayError.badResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode([String: String].self, from: data)["error"])
                ?? ("Play request failed (HTTP " + String(http.statusCode) + ").")
            throw ChatGPTPlayError.server(message)
        }
        let result = try JSONDecoder().decode(ChatGPTPlayResponse.self, from: data)
        guard legalMoves.contains(result.move) else {
            throw ChatGPTPlayError.server("ChatGPT selected a move outside the legal-move list.")
        }
        return result
    }
}
