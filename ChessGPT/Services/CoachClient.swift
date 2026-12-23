import Foundation

struct CoachRequest: Encodable {
    let fen: String
    let question: String
}

struct CoachResponse: Decodable {
    let answer: String
}

enum CoachClientError: LocalizedError {
    case invalidURL
    case badResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Enter a valid coaching server URL in Settings."
        case .badResponse: return "The coaching server returned an unexpected response."
        case .server(let message): return message
        }
    }
}

struct CoachClient {
    let baseURL: String

    func ask(fen: String, question: String) async throws -> String {
        guard let base = URL(string: baseURL.trimmingCharacters(in: .whitespacesAndNewlines)),
              let url = URL(string: "/api/coach", relativeTo: base) else {
            throw CoachClientError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(CoachRequest(fen: fen, question: question))
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw CoachClientError.badResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode([String: String].self, from: data)["error"])
                ?? "Request failed (HTTP \(http.statusCode))."
            throw CoachClientError.server(message)
        }
        return try JSONDecoder().decode(CoachResponse.self, from: data).answer
    }
}
