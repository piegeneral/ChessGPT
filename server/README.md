# ChessGPT API server

This Node.js service connects the ChessGPT iOS app to OpenAI. The OpenAI API key stays on the server; the iOS app stores only this service's HTTPS base URL.

## Local development

Requires Node.js 20 or newer.

```sh
cd server
npm install
cp .env.example .env
# Edit .env locally and set OPENAI_API_KEY.
npm start
```

The server listens on port 3000 by default.

## Deployment

Deploy the `server` directory as a Node.js service. Set these environment variables in the hosting provider's secret settings:

- `OPENAI_API_KEY`: private OpenAI project key.
- `OPENAI_MODEL`: optional model name; defaults to `gpt-4.1-mini`.
- `PORT`: normally supplied by the host.

Never put the key in GitHub, the iOS app, screenshots, or chat messages. The repository ignores `.env`.

## Endpoints

- `GET /health`: checks the server and authenticates the configured key with OpenAI's models-list endpoint. It does not generate a completion.
- `POST /api/play`: asks OpenAI for a move from the ChessKit legal-move list and validates the returned move.
- `POST /api/coach`: sends the current FEN, move history, and question to the AI coach.

After deployment, enter the service's HTTPS base URL in ChessGPT → Settings → ChatGPT API Connection and tap **Connect / Test API**. A successful test confirms that the backend can authenticate with OpenAI. Actual play and coaching requests use the configured model and may consume API usage.
