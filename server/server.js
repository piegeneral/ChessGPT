import express from "express";
import cors from "cors";
import { registerChatGPTPlayRoute } from "../ChatGPTPlay/server/chatgptPlayRoute.js";
import { registerChatGPTCoachRoute } from "../ChatGPTPlay/server/chatgptCoachRoute.js";

const app = express();
app.use(cors());
app.use(express.json({ limit: "32kb" }));

const PORT = Number(process.env.PORT || 3000);
const MODEL = process.env.OPENAI_MODEL || "gpt-4.1-mini";

app.get("/health", async (_req, res) => {
  const apiKey = process.env.OPENAI_API_KEY;
  if (!apiKey) {
    return res.json({
      ok: true,
      service: "ChessGPT coach and play server",
      openAIConfigured: false,
      openAIReachable: false,
      model: MODEL
    });
  }

  // Authenticate without generating a completion or consuming model tokens.
  try {
    const upstream = await fetch("https://api.openai.com/v1/models", {
      headers: { Authorization: `Bearer ${apiKey}` },
      signal: AbortSignal.timeout(10000)
    });
    if (!upstream.ok) {
      return res.json({
        ok: true,
        service: "ChessGPT coach and play server",
        openAIConfigured: true,
        openAIReachable: false,
        model: MODEL,
        connectionError: upstream.status === 401
          ? "OpenAI rejected the server API key."
          : `OpenAI authentication check failed (HTTP ${upstream.status}).`
      });
    }
    return res.json({
      ok: true,
      service: "ChessGPT coach and play server",
      openAIConfigured: true,
      openAIReachable: true,
      model: MODEL
    });
  } catch {
    return res.json({
      ok: true,
      service: "ChessGPT coach and play server",
      openAIConfigured: true,
      openAIReachable: false,
      model: MODEL,
      connectionError: "The server could not reach the OpenAI API."
    });
  }
});

registerChatGPTPlayRoute(app);
registerChatGPTCoachRoute(app);

app.listen(PORT, () => {
  console.log(`ChessGPT server listening on port ${PORT}`);
});
