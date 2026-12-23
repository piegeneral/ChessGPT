import express from "express";
import cors from "cors";
import { registerChatGPTPlayRoute } from "../ChatGPTPlay/server/chatgptPlayRoute.js";

const app = express();
app.use(cors());
app.use(express.json({ limit: "32kb" }));

const PORT = Number(process.env.PORT || 3000);
const MODEL = process.env.OPENAI_MODEL || "gpt-4.1-mini";

app.get("/health", (_req, res) => {
  res.json({ ok: true, service: "ChessGPT coach and play server" });
});

app.post("/api/coach", async (req, res) => {
  const { fen, question } = req.body ?? {};
  if (typeof fen !== "string" || typeof question !== "string" || !question.trim()) {
    return res.status(400).json({ error: "Provide a FEN position and a question." });
  }
  if (!process.env.OPENAI_API_KEY) {
    return res.status(503).json({ error: "OPENAI_API_KEY is not configured on the server." });
  }

  try {
    const response = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${process.env.OPENAI_API_KEY}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        model: MODEL,
        instructions: "You are ChessGPT, a helpful chess coach. Explain plans and ideas clearly. Do not claim to have engine analysis unless it is provided.",
        input: `Position (FEN): ${fen}\nQuestion: ${question}`
      })
    });

    const data = await response.json();
    if (!response.ok) {
      return res.status(response.status).json({ error: data?.error?.message || "OpenAI request failed." });
    }

    const answer = (data.output || [])
      .flatMap(item => item.content || [])
      .filter(item => item.type === "output_text")
      .map(item => item.text)
      .join("\n");

    return res.json({ answer: answer || "No text response was returned." });
  } catch {
    return res.status(502).json({ error: "Could not reach the OpenAI service." });
  }
});

registerChatGPTPlayRoute(app);

app.listen(PORT, () => {
  console.log(`ChessGPT server listening on port ${PORT}`);
});
