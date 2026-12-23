# ChessGPT

**An iPhone chess app concept combining a native SwiftUI chess-club interface with Stockfish-powered analysis and OpenAI coaching.**

ChessGPT is being built as an iOS app with a dark, Chess.com-inspired visual style. The intended architecture separates chess computation from natural-language coaching:

- **Stockfish** will provide legal chess analysis and engine evaluations.
- **OpenAI** will explain positions, plans, and candidate moves in natural language.
- **SwiftUI** provides the native iPhone interface.
- **A small server** keeps the OpenAI API key out of the iOS app.

## Current project status

This repository currently contains an early app scaffold and coaching API prototype. The board UI is a visual preview, **not yet a complete playable chess game**. Full legal move handling, check/checkmate, castling, en passant, promotion, clocks, Stockfish integration, and position synchronization are still pending.

The GitHub Actions workflow builds the iOS app for the iOS Simulator. This is a build check, not a signed, installable iPhone IPA. Installing on a physical iPhone requires a valid Apple signing identity and provisioning profile.

## Repository layout

- `ChessGPT/` — SwiftUI iOS app source
- `server/` — Express API that calls OpenAI from the server
- `.github/workflows/ios-build.yml` — automated simulator build
- `project.yml` — XcodeGen project definition

## Build the iOS app

The workflow runs automatically when changes are pushed to `main`. It uses macOS, Xcode, and XcodeGen to generate the Xcode project and compile the iOS Simulator target.

To build locally on a Mac:

1. Install Xcode and XcodeGen.
2. Run `xcodegen generate` in the repository root.
3. Open `ChessGPT.xcodeproj` in Xcode and build the `ChessGPT` scheme.

## Run the coaching server

Requirements: Node.js 20 or newer.

```bash
cd server
npm install
OPENAI_API_KEY=your_key_here npm start
```

Optional setting: `OPENAI_MODEL` (defaults to `gpt-4.1-mini`). The server listens on port 3000 by default and exposes:

- `GET /health`
- `POST /api/coach` with JSON body `{ "fen": "...", "question": "..." }`

**Keep `OPENAI_API_KEY` on the server. Never add it to the app, repository, or a committed configuration file.** For deployment, configure it as a secret in the hosting provider.

In the app's Settings screen, enter the HTTPS base URL of the deployed coaching server. The app will call `/api/coach`.

## Planned milestones

1. Add a real chess rules library and complete legal move handling.
2. Connect Stockfish for deterministic analysis and best-move suggestions.
3. Send the live board FEN and move history to the coaching API.
4. Add game review, difficulty settings, and persistent games.
5. Configure Apple signing for physical-device IPA builds.

## Repository description

An AI-powered iOS chess app combining Stockfish analysis with OpenAI coaching.
