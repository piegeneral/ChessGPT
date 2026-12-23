const extractOutputText = (response) =>
  (response.output || [])
    .flatMap((item) => item.content || [])
    .filter((item) => item.type === "output_text")
    .map((item) => item.text)
    .join("\n")
    .trim();

export function registerChatGPTCoachRoute(app) {
  app.post("/api/coach", async (req, res) => {
    const { fen, moveHistory, question } = req.body ?? {};
    if (
      typeof fen !== "string" || fen.length > 200 ||
      !Array.isArray(moveHistory) || moveHistory.length > 500 ||
      !moveHistory.every((move) => typeof move === "string" && move.length <= 12) ||
      typeof question !== "string" || !question.trim() || question.length > 2000
    ) {
      return res.status(400).json({ error: "Provide a valid FEN, move history, and coaching question." });
    }
    if (!process.env.OPENAI_API_KEY) {
      return res.status(503).json({ error: "OPENAI_API_KEY is not configured on the server." });
    }
    try {
      const upstream = await fetch("https://api.openai.com/v1/responses", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${process.env.OPENAI_API_KEY}`,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          model: process.env.OPENAI_MODEL || "gpt-4.1-mini",
          instructions: [
            "You are the chess coach inside ChessGPT.",
            "Analyze the supplied FEN as the current position and the supplied UCI move list in chronological order.",
            "Answer the player's question directly. When reviewing moves, identify what was good, what could be improved, and explain the chess idea in beginner-friendly language.",
            "Do not invent moves or claim to have run Stockfish or another chess engine. Without engine evaluations, describe tactical conclusions carefully and distinguish certainty from possibilities.",
            "If the game is too short to judge a pattern, say so and focus on the available moves."
          ].join(" "),
          input: JSON.stringify({ fen, moveHistory, question })
        })
      });
      const data = await upstream.json();
      if (!upstream.ok) {
        return res.status(502).json({ error: data?.error?.message || "The OpenAI coaching request failed." });
      }
      const answer = extractOutputText(data);
      if (!answer) return res.status(502).json({ error: "The AI coach returned an empty response." });
      return res.json({ answer });
    } catch {
      return res.status(502).json({ error: "Could not reach the OpenAI service." });
    }
  });
}
