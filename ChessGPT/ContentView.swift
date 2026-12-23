import SwiftUI
import ChessboardKit
import ChessKit

struct ContentView: View {
    @AppStorage("coachServerURL") private var coachServerURL = ""
    @State private var tab = 0
    @State private var showingCoach = false
    @State private var question = "Review my game so far. Tell me what I did well and what I should improve, especially my last move."
    @State private var answer = ""
    @State private var loading = false
    @State private var error: String?
    @State private var moveHistory: [String] = []
    @State private var aiThinking = false
    @State private var aiExplanation = ""
    @State private var aiError: String?
    @State private var connectionTesting = false
    @State private var connectionMessage: String?
    @State private var connectionIsReady = false
    @State private var chessboardModel = ChessboardModel(
        fen: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
        perspective: .white,
        colorScheme: ChessGPTBoardColorScheme(),
        allowOpponentMove: false
    )

    private let startingFEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

    var body: some View {
        ZStack {
            ChessTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                Group {
                    if tab == 0 { playView }
                    else if tab == 1 { learnView }
                    else { settingsView }
                }
                bottomBar
            }
        }
        .sheet(isPresented: $showingCoach) { coachSheet }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "crown.fill")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(ChessTheme.green, in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 1) {
                Text("ChessGPT").font(.system(size: 19, weight: .heavy, design: .rounded))
                Text("PLAY • LEARN • IMPROVE")
                    .font(.system(size: 8, weight: .bold)).tracking(1.2)
                    .foregroundStyle(ChessTheme.muted)
            }
            Spacer()
            Button { showingCoach = true } label: {
                Image(systemName: "sparkles")
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(ChessTheme.raised, in: RoundedRectangle(cornerRadius: 11))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
    }

    private var playView: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    Text("Play").font(.system(size: 22, weight: .bold))
                    Spacer()
                    Text("LOCAL GAME")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(ChessTheme.muted)
                        .padding(9).background(ChessTheme.panel, in: Capsule())
                }

                playerRow("Black", detail: aiThinking ? "ChatGPT is thinking…" : "ChatGPT", icon: "cpu")

                // A square, width-constrained board prevents independent row sizing
                // from stretching the grid or shifting one side vertically.
                Chessboard(chessboardModel: chessboardModel)
                    .onMove { move, isLegal, _, _, lan, _ in
                        guard isLegal, !aiThinking else { return }
                        chessboardModel.game.make(move: move)
                        withAnimation(.easeInOut(duration: 0.18)) {
                            chessboardModel.setFen(
                                FenSerialization.default.serialize(position: chessboardModel.game.position),
                                lan: lan
                            )
                        }
                        moveHistory.append(move.description)
                        aiError = nil
                        aiExplanation = ""
                        if chessboardModel.game.position.state.turn == .black &&
                            !chessboardModel.game.isMate &&
                            !chessboardModel.game.legalMoves.isEmpty {
                            aiThinking = true
                            chessboardModel.beginWaiting()
                            Task { await requestChatGPTMove() }
                        }
                    }
                    .frame(maxWidth: 520)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .clipShape(Rectangle())

                playerRow("White", detail: "You", icon: "person.fill")

                HStack(spacing: 8) {
                    controlButton("New game", icon: "plus", primary: true) {
                        chessboardModel.setFen(startingFEN)
                        moveHistory.removeAll()
                        aiThinking = false
                        aiExplanation = ""
                        aiError = nil
                        chessboardModel.endWaiting()
                    }
                    controlButton("Undo", icon: "arrow.uturn.backward") {
                        // Undo is intentionally disabled until the game model's
                        // history API is wired, rather than pretending to undo.
                    }
                    .disabled(true)
                    controlButton("Coach", icon: "sparkles") { showingCoach = true }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("MOVE HISTORY")
                        .font(.system(size: 10, weight: .heavy)).tracking(1)
                        .foregroundStyle(ChessTheme.muted)
                    if moveHistory.isEmpty {
                        Text("Make a move to begin.")
                            .font(.system(size: 13)).foregroundStyle(ChessTheme.muted)
                    } else {
                        Text(moveHistory.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "   "))
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.white)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14).background(ChessTheme.panel, in: RoundedRectangle(cornerRadius: 12))
                if !aiExplanation.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("CHATGPT'S LAST MOVE").font(.system(size: 10, weight: .heavy)).tracking(1).foregroundStyle(ChessTheme.muted)
                        Text(aiExplanation).font(.system(size: 12)).foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12).background(ChessTheme.panel, in: RoundedRectangle(cornerRadius: 10))
                }
                if let aiError {
                    Text(aiError).font(.system(size: 12)).foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text("ChatGPT plays Black using the current FEN and ChessKit's legal moves. ChessKit remains responsible for move validation and game rules.")
                    .font(.system(size: 11)).foregroundStyle(ChessTheme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .font(.system(size: 11)).foregroundStyle(ChessTheme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
        }
    }

    private func playerRow(_ name: String, detail: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .frame(width: 36, height: 36)
                .background(ChessTheme.raised, in: RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.system(size: 13, weight: .bold))
                Text(detail).font(.system(size: 10)).foregroundStyle(ChessTheme.muted)
            }
            Spacer()
            Text("—")
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .padding(8).background(ChessTheme.panel, in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private func controlButton(_ title: String, icon: String, primary: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 11, weight: .bold))
                .frame(maxWidth: .infinity).padding(.vertical, 12)
                .foregroundStyle(.white)
                .background(primary ? ChessTheme.green : ChessTheme.raised, in: RoundedRectangle(cornerRadius: 9))
        }
    }

    private var learnView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Learn chess").font(.system(size: 25, weight: .heavy))
                Text("Build your game with lessons and position explanations.")
                    .foregroundStyle(ChessTheme.muted)
                lesson("Opening principles", "Control the center and develop your pieces.", "book.closed.fill")
                lesson("Tactics", "Explore forks, pins, skewers, and discovered attacks.", "target")
                lesson("Game review", "Ask the AI coach to explain a position.", "sparkles")
                controlButton("Ask the AI coach", icon: "sparkles", primary: true) { showingCoach = true }
            }.padding(16)
        }
    }

    private func lesson(_ title: String, _ detail: String, _ icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(ChessTheme.green)
                .frame(width: 42, height: 42).background(ChessTheme.raised, in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).fontWeight(.bold)
                Text(detail).font(.system(size: 12)).foregroundStyle(ChessTheme.muted)
            }
            Spacer()
        }.padding(12).background(ChessTheme.panel, in: RoundedRectangle(cornerRadius: 11))
    }

    private var settingsView: some View {
        Form {
            Section("CHATGPT API CONNECTION") {
                TextField("https://your-server.example", text: $coachServerURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .accessibilityLabel("ChessGPT server URL")

                Button {
                    Task { await testConnection() }
                } label: {
                    HStack {
                        if connectionTesting { ProgressView().tint(.white) }
                        Label(connectionTesting ? "Testing connection…" : "Connect / Test API", systemImage: "network")
                    }
                    .frame(maxWidth: .infinity)
                }
                .disabled(connectionTesting || coachServerURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let connectionMessage {
                    Label(connectionMessage, systemImage: connectionIsReady ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(connectionIsReady ? ChessTheme.green : .orange)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Enter the HTTPS URL of your deployed ChessGPT backend, then tap Connect / Test API.")
                        .font(.footnote).foregroundStyle(ChessTheme.muted)
                }

                Text("Your OpenAI API key is stored as a secret on the backend. Do not paste it into this app or commit it to GitHub.")
                    .font(.footnote).foregroundStyle(ChessTheme.muted)
            }
            Section("ABOUT") {
                LabeledContent("App", value: "ChessGPT")
                LabeledContent("Chess rules", value: "ChessKit")
                LabeledContent("AI", value: connectionIsReady ? "Connected" : "Not connected")
            }
        }
        .scrollContentBackground(.hidden)
        .background(ChessTheme.background)
    }

    private var bottomBar: some View {
        HStack {
            tabButton("Play", icon: "gamecontroller.fill", index: 0)
            tabButton("Learn", icon: "graduationcap.fill", index: 1)
            tabButton("Settings", icon: "gearshape.fill", index: 2)
        }
        .padding(.top, 9).padding(.bottom, 5)
        .background(ChessTheme.panel)
    }

    private func tabButton(_ title: String, icon: String, index: Int) -> some View {
        Button { tab = index } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold))
                Text(title).font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(tab == index ? ChessTheme.green : ChessTheme.muted)
            .frame(maxWidth: .infinity)
        }
    }

    private var coachSheet: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text("Ask ChessGPT about the live board position.")
                    .foregroundStyle(ChessTheme.muted).frame(maxWidth: .infinity, alignment: .leading)
                TextField("Your chess question", text: $question, axis: .vertical)
                    .padding(12).background(ChessTheme.panel, in: RoundedRectangle(cornerRadius: 10))
                Button {
                    Task { await askCoach() }
                } label: {
                    HStack {
                        if loading { ProgressView().tint(.white) }
                        Text(loading ? "Thinking…" : "Ask coach")
                    }
                    .fontWeight(.bold).frame(maxWidth: .infinity).padding(13)
                    .background(ChessTheme.green, in: RoundedRectangle(cornerRadius: 10))
                    .foregroundStyle(.white)
                }
                .disabled(loading)
                if let error { Text(error).foregroundStyle(.red).font(.footnote) }
                if !answer.isEmpty {
                    ScrollView {
                        Text(answer).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(12).background(ChessTheme.panel, in: RoundedRectangle(cornerRadius: 10))
                }
                Spacer()
            }
            .padding(16)
            .background(ChessTheme.background)
            .navigationTitle("AI Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { showingCoach = false } } }
        }
        .presentationDetents([.medium, .large])
    }

    @MainActor
    private func testConnection() async {
        connectionTesting = true
        connectionMessage = nil
        connectionIsReady = false
        defer { connectionTesting = false }

        do {
            let status = try await ChatGPTConnectionClient(baseURL: coachServerURL).check()
            if let connectionError = status.connectionError {
                connectionMessage = connectionError
                return
            }
            guard status.ok else {
                connectionMessage = "The server responded, but it did not report a healthy status."
                return
            }
            guard status.openAIConfigured else {
                connectionMessage = "Server reached, but OPENAI_API_KEY is missing on the server. Add it in your hosting provider's environment secrets."
                return
            }
            guard status.openAIReachable == true else {
                connectionMessage = "The server has a key configured, but the OpenAI model test did not succeed. Check the server key, model access, and API project limits."
                return
            }
            connectionIsReady = true
            connectionMessage = "Connected to OpenAI. The server authenticated successfully using " + (status.model ?? "the configured model") + "."
        } catch {
            connectionMessage = error.localizedDescription
        }
    }

    @MainActor
    private func requestChatGPTMove() async {
        defer {
            aiThinking = false
            chessboardModel.endWaiting()
        }
        guard !coachServerURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            aiError = "Add your HTTPS ChessGPT server URL in Settings to enable ChatGPT Play."
            return
        }
        do {
            let legalMoves = chessboardModel.game.legalMoves.map { $0.description }
            guard !legalMoves.isEmpty else { return }
            let response = try await ChatGPTPlayClient(baseURL: coachServerURL).chooseMove(
                fen: chessboardModel.fen,
                moveHistory: moveHistory,
                legalMoves: legalMoves
            )
            let move = Move(string: response.move)
            guard chessboardModel.game.legalMoves.contains(move) else {
                throw ChatGPTPlayError.server("ChatGPT returned a move that is no longer legal.")
            }
            chessboardModel.game.make(move: move)
            withAnimation(.easeInOut(duration: 0.18)) {
                chessboardModel.setFen(
                    FenSerialization.default.serialize(position: chessboardModel.game.position),
                    lan: response.move
                )
            }
            moveHistory.append(move.description)
            aiExplanation = response.explanation
            aiError = nil
        } catch {
            aiError = error.localizedDescription
        }
    }

    @MainActor
    private func askCoach() async {
        loading = true
        error = nil
        defer { loading = false }
        guard !coachServerURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            error = "Add your HTTPS ChessGPT server URL in Settings first."
            return
        }
        do {
            answer = try await ChatGPTCoachClient(baseURL: coachServerURL).ask(
                fen: chessboardModel.fen,
                moveHistory: moveHistory,
                question: question
            )
        } catch {
            self.error = error.localizedDescription
        }
    }
}


/// Exact green-and-ivory palette from the requested ChessGPT board reference.
private struct ChessGPTBoardColorScheme: ChessboardColorScheme {
    let light = Color(red: 238.0 / 255.0, green: 238.0 / 255.0, blue: 210.0 / 255.0)
    let dark = Color(red: 118.0 / 255.0, green: 150.0 / 255.0, blue: 86.0 / 255.0)
    let label = Color(red: 118.0 / 255.0, green: 150.0 / 255.0, blue: 86.0 / 255.0)
    let selected = Color(red: 0.96, green: 0.91, blue: 0.28)
    let hinted = Color(red: 0.90, green: 0.62, blue: 0.20)
    let legalMove = Color(red: 0.10, green: 0.20, blue: 0.10, opacity: 0.42)
}
