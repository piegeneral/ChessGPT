import express from "express";
import cors from "cors";
import { registerChatGPTPlayRoute } from "../ChatGPTPlay/server/chatgptPlayRoute.js";
import { registerChatGPTCoachRoute } from "../ChatGPTPlay/server/chatgptCoachRoute.js";

const app = express();
app.use(cors());
app.use(express.json({ limit: "32kb" }));

const PORT = Number(process.env.PORT || 3000);

app.get("/health", (_req, res) => {
  res.json({
    ok: true,
    service: "ChessGPT coach and play server",
    openAIConfigured: Boolean(process.env.OPENAI_API_KEY),
    model: process.env.OPENAI_MODEL || "gpt-4.1-mini"
  });
});

registerChatGPTPlayRoute(app);
registerChatGPTCoachRoute(app);

app.listen(PORT, () => {
  console.log(`ChessGPT server listening on port ${PORT}`);
});
