import Foundation

struct ChatGPTCoachRequest: Encodable {
    let fen: String
    let moveHistory: [String]
    let question: String
}

struct ChatGPTCoachResponse: Decodable {
    let answer: String
}

struct ChatGPTCoachClient {
    let baseURL: String

    func ask(fen: String, moveHistory: [String], question: String) async throws -> String {
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let base = URL(string: trimmed),
              base.scheme?.lowercased() == "https",
              let url = URL(string: "/api/coach", relativeTo: base) else {
            throw ChatGPTPlayError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            ChatGPTCoachRequest(fen: fen, moveHistory: moveHistory, question: question)
        )
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ChatGPTPlayError.badResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode([String: String].self, from: data)["error"])
                ?? ("Coach request failed (HTTP " + String(http.statusCode) + ").")
            throw ChatGPTPlayError.server(message)
        }
        return try JSONDecoder().decode(ChatGPTCoachResponse.self, from: data).answer
    }
}
