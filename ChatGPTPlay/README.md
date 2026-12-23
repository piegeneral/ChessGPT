# ChatGPTPlay

The complete ChatGPT integration for ChessGPT: opponent play, conversational coaching, and backend connection testing.

- `ios/ChatGPTPlayClient.swift`: sends current FEN, chronological UCI move history, and ChessKit-generated legal moves to `POST /api/play`.
- `ios/ChatGPTCoachClient.swift`: sends current FEN, move history, and the player's question to `POST /api/coach`.
- `ios/ChatGPTConnectionClient.swift`: tests the configured HTTPS backend and verifies that the OpenAI API key is configured server-side.
- `server/chatgptPlayRoute.js`: asks OpenAI to choose a move from the legal UCI list and validates the response against that list.
- `server/chatgptCoachRoute.js`: reviews the player's moves and answers position-specific questions.

The root `server/server.js` mounts both routes and exposes `GET /health` with the server health, selected model, and a boolean indicating whether `OPENAI_API_KEY` is configured. The app Settings screen has a Connect / Test API button and reports whether the backend and its OpenAI configuration are ready.

Configure `OPENAI_API_KEY` as a server environment secret; never put it in the iOS app or commit it. Optionally set `OPENAI_MODEL`; default: `gpt-4.1-mini`.

The app plays White and ChatGPT automatically plays Black after each legal human move. ChessKit generates legal moves and validates the AI move again before it is applied. The AI's explanation appears below the move history.

The Coach sends the live FEN, all recorded moves, and the user's question. Its default prompt asks what the player did well and what to improve. It is instructed not to claim Stockfish analysis unless engine output is supplied.

To use live AI, deploy the Node.js 20+ server, configure the API key as a hosting-provider secret, and enter the server's HTTPS base URL in the app Settings. Tap Connect / Test API to verify the connection.
