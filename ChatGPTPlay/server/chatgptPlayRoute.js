const UCI_MOVE_PATTERN = /^[a-h][1-8][a-h][1-8][qrbn]?$/;

function extractOutputText(response) {
  return (response.output || [])
    .flatMap((item) => item.content || [])
    .filter((item) => item.type === "output_text")
    .map((item) => item.text)
    .join("\n")
    .trim();
}

export function registerChatGPTPlayRoute(app) {
  app.post("/api/play", async (req, res) => {
    const { fen, moveHistory, legalMoves } = req.body ?? {};

    if (
      typeof fen !== "string" ||
      fen.length > 200 ||
      !Array.isArray(moveHistory) ||
      moveHistory.length > 500 ||
      !moveHistory.every((move) => typeof move === "string" && move.length <= 20) ||
      !Array.isArray(legalMoves) ||
      legalMoves.length === 0 ||
      legalMoves.length > 256 ||
      !legalMoves.every((move) => typeof move === "string" && UCI_MOVE_PATTERN.test(move))
    ) {
      return res.status(400).json({
        error: "Provide a valid FEN, move history, and legal UCI move list."
      });
    }

    if (!process.env.OPENAI_API_KEY) {
      return res.status(503).json({
        error: "OPENAI_API_KEY is not configured on the server."
      });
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
            "You are the move-playing opponent in ChessGPT.",
            "Choose exactly one move from the supplied legal UCI move list.",
            "Never invent a move and never return a move outside that list.",
            "Return only a JSON object with keys move and explanation.",
            "The move value must exactly match one supplied legal UCI move."
          ].join(" "),
          text: {
            format: {
              type: "json_schema",
              name: "chess_move",
              strict: true,
              schema: {
                type: "object",
                properties: {
                  move: { type: "string" },
                  explanation: { type: "string" }
                },
                required: ["move", "explanation"],
                additionalProperties: false
              }
            }
          },
          input: JSON.stringify({ fen, moveHistory, legalMoves })
        })
      });

      const data = await upstream.json();
      if (!upstream.ok) {
        return res.status(502).json({
          error: data?.error?.message || "The OpenAI request failed."
        });
      }

      const raw = extractOutputText(data);
      let choice;
      try {
        choice = JSON.parse(raw);
      } catch {
        return res.status(502).json({ error: "The AI returned an unreadable move response." });
      }

      if (
        !choice ||
        typeof choice.move !== "string" ||
        !legalMoves.includes(choice.move) ||
        typeof choice.explanation !== "string"
      ) {
        return res.status(502).json({
          error: "The AI did not return a move from the current legal-move list."
        });
      }

      return res.json({
        move: choice.move,
        explanation: choice.explanation.slice(0, 1200)
      });
    } catch {
      return res.status(502).json({ error: "Could not reach the OpenAI service." });
    }
  });
}
