import Foundation

struct ChatGPTPlayRequest: Encodable {
    let fen: String
    let moveHistory: [String]
    let legalMoves: [String]
}

struct ChatGPTPlayResponse: Decodable {
    /// UCI notation, for example "e7e5" or "e7e8q".
    let move: String
    let explanation: String
}

enum ChatGPTPlayError: LocalizedError {
    case invalidURL
    case invalidLegalMoves
    case badResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Enter a valid HTTPS ChessGPT server URL in Settings."
        case .invalidLegalMoves:
            return "No legal moves were supplied for the current position."
        case .badResponse:
            return "The play server returned an unexpected response."
        case .server(let message):
            return message
        }
    }
}

/// Network layer for requesting ChatGPT's next move.
/// The caller must generate legalMoves with ChessKit and apply the returned UCI
/// move through the chess rules model; never move a piece directly from AI text.
struct ChatGPTPlayClient {
    let baseURL: String

    func chooseMove(
        fen: String,
        moveHistory: [String],
        legalMoves: [String]
    ) async throws -> ChatGPTPlayResponse {
        guard !legalMoves.isEmpty else {
            throw ChatGPTPlayError.invalidLegalMoves
        }

        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            let base = URL(string: trimmed),
            base.scheme?.lowercased() == "https",
            let url = URL(string: "/api/play", relativeTo: base)
        else {
            throw ChatGPTPlayError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            ChatGPTPlayRequest(
                fen: fen,
                moveHistory: moveHistory,
                legalMoves: legalMoves
            )
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ChatGPTPlayError.badResponse
        }

        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(
                [String: String].self,
                from: data
            )["error"]) ?? "Request failed (HTTP \(http.statusCode))."
            throw ChatGPTPlayError.server(message)
        }

        let result = try JSONDecoder().decode(ChatGPTPlayResponse.self, from: data)
        guard legalMoves.contains(result.move) else {
            throw ChatGPTPlayError.server(
                "The server returned a move that is not legal in this position."
            )
        }
        return result
    }
}
