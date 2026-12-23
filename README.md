# ChessGPT

**A native iPhone chess app that combines a real chess engine with an AI chess coach.**

ChessGPT is planned as a complete chess-playing and learning experience for iPhone. It brings together the accuracy of **Stockfish** for chess calculations and the conversational explanations of **OpenAI** so players can both play chess and understand the ideas behind their positions.

The app is being designed around a dark, modern chess-club interface inspired by familiar online chess apps. The long-term goal is not just to display a chessboard or recommend a move: ChessGPT should let someone play a complete game, review what happened, ask questions about any position, and steadily improve their understanding of chess.

> **Development status:** ChessGPT now includes an interactive SwiftUI chessboard powered by ChessboardKit and ChessKit, with legal-move validation and live FEN updates. The OpenAI backend includes a contextual ChatGPT Coach and a ChatGPT-powered Black opponent. The app sends the live FEN and move history; ChatGPT's move is checked against ChessKit's legal-move list before it is applied. Stockfish integration is still under development.

---

## What ChessGPT is intended to become

### 1. A complete chess game on iPhone

The central part of ChessGPT will be a fully interactive chessboard. Players will be able to select pieces, make moves, see the board update, and finish complete games.

The finished game system is intended to support the standard rules of chess, including:

- Legal movement for every piece.
- Turns and alternating sides.
- Check, checkmate, and stalemate detection.
- Castling on both sides when legal.
- En passant captures.
- Pawn promotion, including the choice of promoted piece.
- Draw conditions and game-ending results.
- Move history and notation.
- Position setup and restoration from a FEN position.
- Saving and reopening games.

The app should prevent illegal moves rather than simply allowing pieces to be dragged anywhere. Game state will be handled by a chess rules implementation, not by the language model.

### 2. Play against a chess engine

ChessGPT is intended to include Stockfish as its chess engine. Stockfish will be responsible for calculating moves and evaluating positions.

Planned engine features include:

- Playing against a computer opponent.
- Adjustable playing strength or difficulty.
- Best-move suggestions.
- Position evaluations.
- Candidate move comparisons.
- Analysis of mistakes and missed opportunities.
- Review of a completed game.

Stockfish and the chess rules layer will be the source of chess calculations. OpenAI will not be treated as a replacement for a legal move generator or a chess engine.

### 3. An AI coach that explains chess

The OpenAI-powered coach is intended to make chess analysis easier to understand. Instead of only showing a numerical evaluation or a suggested move, players will be able to ask questions in normal language.

Examples of questions a player could ask:

- "Why is this move better than the other one?"
- "What is my opponent threatening?"
- "How can I protect my king?"
- "Explain this position like I'm a beginner."
- "What should I focus on in this endgame?"
- "Where did I make my biggest mistake?"
- "Can you explain the tactical idea behind this combination?"

The coach should receive the current board position and relevant game context. When available, it can use Stockfish's evaluation and candidate lines as evidence for its explanation. This separation is important: Stockfish calculates chess variations, while the AI coach explains the supplied analysis in a readable way.

### 4. Learn and improve

ChessGPT is also intended to provide learning tools, not only a place to play games.

Potential learning features include:

- Beginner-friendly lessons on opening principles, tactics, strategy, and endgames.
- Explanations of forks, pins, skewers, discovered attacks, and other tactical patterns.
- Position-based questions and answers.
- Game reviews that identify important turning points.
- Explanations of why a move was inaccurate or strong.
- Training positions and practice challenges.
- Personalized explanations based on the player's questions and selected difficulty.

The learning experience should make engine analysis understandable instead of overwhelming a newer player with unexplained numbers and variations.

### 5. A polished native iOS experience

The app is being built with SwiftUI. The visual direction is a dark chess-club design with a clear board, readable move information, and simple navigation.

The planned app areas are:

- **Play:** the chessboard, player information, clocks, game controls, and move history.
- **Learn:** lessons, tactics, and guided explanations.
- **AI Coach:** a conversation interface for questions about a position or game.
- **Settings:** coaching-server configuration and app preferences.

The interface should work on iPhone first, with layouts that can also adapt to iPad where practical.

---

## How the AI architecture is intended to work

ChessGPT uses two different kinds of intelligence for different jobs.

| Component | Responsibility |
|---|---|
| Chess rules implementation | Legal moves, turns, board state, and game-ending rules |
| Stockfish | Position evaluation, best moves, and chess variations |
| OpenAI | Natural-language coaching and explanations |
| SwiftUI app | Board display, controls, navigation, and player experience |
| Coaching backend | Securely sends requests to the OpenAI API |

A typical coaching request is intended to work like this:

1. The player asks a question about the current game.
2. The app sends the current position, and eventually relevant move history and engine analysis, to the coaching backend.
3. The backend makes the OpenAI API request using a server-side API key.
4. The coach returns an explanation to the app.
5. The player sees the explanation alongside the chess experience.

This design keeps the chess engine responsible for chess calculations and uses the AI for explanations. It also keeps the OpenAI API key out of the iOS application.

---

## Technology

- **Swift and SwiftUI** — native iOS application and interface.
- **Stockfish** — planned chess engine for analysis and computer play.
- **OpenAI API** — conversational chess coaching.
- **Node.js and Express** — current coaching backend prototype.
- **GitHub Actions** — automated iOS Simulator build checks.
- **XcodeGen** — generates the Xcode project from project.yml.

---

## Current implementation

The repository currently includes:

- A SwiftUI app entry point and dark chess-club theme.
- An interactive chessboard supplied by ChessboardKit, using ChessKit for chess rules and position state.
- Legal move validation, piece interaction, and the package's promotion support.
- A square-constrained board layout designed to keep the board aligned between the player rows.
- Play, Learn, and Settings screens.
- A move list that records the moves made on the board.
- An AI Coach sheet that sends the live FEN, move history, and the player's question.
- A ChatGPT opponent that requests a move after each human move, validates it against ChessKit legal moves, and applies it to the board.
- An Express backend with health, coaching, and legal-move-constrained opponent endpoints.
- A Settings connection flow that tests the backend URL and checks whether the server-side OpenAI API key is configured.
- An XcodeGen project configuration and a GitHub Actions iOS Simulator build workflow.

The app is not yet a complete online or AI-opponent chess experience. ChatGPT does not yet choose and execute its own moves, Stockfish is not integrated, clocks and saved games are not implemented, and undo is not enabled. The current player-vs-player board is the foundation for those next steps.

---

## Development roadmap

The project will be developed in stages so that each major feature can be tested.

### Stage 1 — App foundation
- Maintain the native SwiftUI structure and dark interface.
- Keep the app building through GitHub Actions.
- Improve navigation, layout, and reusable UI components.

### Stage 2 — Real chess gameplay
- Integrate and validate ChessboardKit / ChessKit as the chess rules implementation.
- Complete end-to-end game-state handling and test check, checkmate, castling, en passant, promotion, and draw rules.
- Add move history and game-state persistence.
- Add clocks and game controls.

### Stage 3 — Stockfish integration
- Integrate Stockfish into the app architecture.
- Add computer-opponent play.
- Add position evaluation and best-move analysis.
- Make engine strength configurable.
- Test engine results against known positions.

### Stage 4 — Context-aware AI coach
- Add a ChatGPT opponent endpoint that chooses from legal moves and returns a validated move format.
- Send the actual current FEN and move history to the backend.
- Provide Stockfish analysis to the coach when available.
- Add position explanations, move comparisons, and game-review responses.
- Handle network errors and unavailable services clearly.

### Stage 5 — Learning and polish
- Add lessons, tactical exercises, and game review.
- Improve accessibility and iPhone/iPad layouts.
- Add preferences and saved games.
- Test complete games and edge cases.

### Stage 6 — Device distribution
- Set up an appropriate Apple signing and provisioning configuration.
- Build and validate a signed iOS app for physical devices.
- Produce an installable IPA when signing requirements are met.

---

## Build the iOS app

The GitHub Actions workflow is configured to run on pushes and pull requests targeting main, and can also be started manually from the Actions tab.

It uses a macOS runner, Xcode, and XcodeGen to generate the Xcode project and build the iOS Simulator target.

To build locally on a Mac:

1. Install Xcode and XcodeGen.
2. Clone this repository.
3. Run xcodegen generate in the repository root.
4. Open ChessGPT.xcodeproj in Xcode and build the ChessGPT scheme.

**A successful Simulator build is not the same as an installable iPhone IPA.** Physical-device installation requires appropriate Apple code signing and provisioning. The workflow currently builds for the Simulator and does not create a signed iPhone release.

---

## Run the coaching server

Requirements: Node.js 20 or newer.

    cd server
    npm install
    OPENAI_API_KEY=your_key_here npm start

Optional setting: OPENAI_MODEL (defaults to gpt-4.1-mini). The server listens on port 3000 by default and exposes:

- GET /health
- POST /api/coach with JSON body containing FEN, moveHistory, and question.
- POST /api/play with JSON body containing FEN, moveHistory, and ChessKit-generated legalMoves.

**Keep OPENAI_API_KEY on the server. Never put it in the iOS app, commit it to this repository, or share it publicly.** For deployment, configure it as a secret in the hosting provider.

In the app's Settings screen, enter the HTTPS base URL of the deployed coaching server and tap **Connect / Test API**. The app checks GET /health and verifies that the server reports OPENAI_API_KEY as configured before marking the connection ready. The app will then call /api/coach and /api/play.

---

## Project goals

ChessGPT aims to combine three things in one iPhone app:

1. **Play:** a real chess game with legal moves and a capable computer opponent.
2. **Understand:** accurate engine analysis explained in clear, conversational language.
3. **Improve:** lessons, tactics, and game reviews that help players learn from each position.

The goal is to make powerful chess analysis approachable without sacrificing the accuracy and rules of real chess.

## Repository description

An AI-powered iOS chess app combining Stockfish analysis with OpenAI coaching.
