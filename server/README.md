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

The server listens on port 3000 by default. The iOS app requires HTTPS, so use a trusted HTTPS tunnel or deployed service when testing from the app.

## Deploy on Render

The repository includes a root-level `render.yaml` Blueprint.

1. In Render, create a new Blueprint and select this GitHub repository.
2. Render will read `render.yaml` and create the ChessGPT web service.
3. Open the service's **Environment** settings and add `OPENAI_API_KEY` as a secret value. Do not put the key in GitHub or in this file.
4. Wait for the service to deploy, then copy its HTTPS `onrender.com` URL.
5. In ChessGPT → Settings → ChatGPT API Connection, enter that URL and tap **Connect / Test API**.

The Render service cannot use OpenAI until you add the secret yourself. The key is not required in the IPA.

## Environment variables

- `OPENAI_API_KEY`: private OpenAI project key; required.
- `OPENAI_MODEL`: optional model name; defaults to `gpt-4.1-mini`.
- `PORT`: normally supplied by the host.
- `CORS_ORIGINS`: optional comma-separated browser origins. Native iOS requests do not normally send an Origin header.

## Security notes

- The API key is read only from the server environment and is never returned to the client.
- JSON request bodies are limited to 32 KB.
- AI endpoints are limited to 12 requests per IP per minute; health checks are limited to 30 per IP per minute.
- CORS is restricted to explicitly configured browser origins; native iOS requests without an Origin header are allowed.
- Responses are not cached, and server error responses avoid returning upstream response bodies or secrets.
- The included rate limiter is in-memory and per server instance. It is a basic abuse-control layer, not user authentication. For a public multi-instance service, add a shared rate-limit store and authenticated user sessions/API gateway before broad release. A token embedded in the IPA is not a secure substitute because it can be extracted.
- Keep API spending limits and usage alerts configured in the OpenAI project.

## Endpoints

- `GET /health`: lightweight hosting-provider liveness check; it does not call OpenAI or consume model usage.
- `GET /api/test`: verifies the configured key by making a tiny real Responses API generation request. This consumes a small amount of API usage each time the user taps **Connect / Test API**.
- `POST /api/play`: asks OpenAI for a move from the ChessKit legal-move list and validates the returned move.
- `POST /api/coach`: sends the current FEN, move history, and question to the AI coach.

The API is billed separately from a ChatGPT subscription.
