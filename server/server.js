import express from "express";
import cors from "cors";
import { registerChatGPTPlayRoute } from "../ChatGPTPlay/server/chatgptPlayRoute.js";
import { registerChatGPTCoachRoute } from "../ChatGPTPlay/server/chatgptCoachRoute.js";

const app = express();
app.disable("x-powered-by");
// Render and similar hosts terminate TLS in front of the Node process.
app.set("trust proxy", 1);

const PORT = Number(process.env.PORT || 3000);
const MODEL = process.env.OPENAI_MODEL || "gpt-4.1-mini";
const allowedOrigins = (process.env.CORS_ORIGINS || "")
  .split(",")
  .map((value) => value.trim())
  .filter(Boolean);

app.use(cors({
  origin(origin, callback) {
    // Native iOS requests normally have no Origin header.
    if (!origin || allowedOrigins.includes(origin)) return callback(null, true);
    return callback(new Error("Origin is not allowed by ChessGPT."));
  },
  methods: ["GET", "POST", "OPTIONS"],
  allowedHeaders: ["Content-Type"],
  maxAge: 600
}));

app.use((req, res, next) => {
  res.setHeader("X-Content-Type-Options", "nosniff");
  res.setHeader("Referrer-Policy", "no-referrer");
  res.setHeader("Cache-Control", "no-store");
  next();
});

app.use(express.json({ limit: "32kb", strict: true }));

// Lightweight per-instance throttling. This limits casual abuse; for a public
// multi-instance deployment, use a shared rate-limit store or authenticated gateway.
const requestBuckets = new Map();
function rateLimit({ windowMs, max, message }) {
  return (req, res, next) => {
    const now = Date.now();
    const key = req.ip || req.socket.remoteAddress || "unknown";
    let bucket = requestBuckets.get(key);
    if (!bucket || now - bucket.startedAt >= windowMs) {
      bucket = { startedAt: now, count: 0 };
      requestBuckets.set(key, bucket);
    }
    bucket.count += 1;
    res.setHeader("RateLimit-Limit", String(max));
    res.setHeader("RateLimit-Remaining", String(Math.max(0, max - bucket.count)));
    if (bucket.count > max) {
      const retryAfter = Math.max(1, Math.ceil((windowMs - (now - bucket.startedAt)) / 1000));
      res.setHeader("Retry-After", String(retryAfter));
      return res.status(429).json({ error: message });
    }
    // Opportunistic cleanup keeps the map bounded during normal operation.
    if (requestBuckets.size > 5000) {
      for (const [ip, value] of requestBuckets) {
        if (now - value.startedAt >= windowMs) requestBuckets.delete(ip);
      }
    }
    next();
  };
}

app.use("/api", rateLimit({
  windowMs: 60_000,
  max: 12,
  message: "Too many AI requests. Please wait a minute and try again."
}));
app.use("/health", rateLimit({
  windowMs: 60_000,
  max: 30,
  message: "Too many connection checks. Please wait and try again."
}));

app.get("/health", async (_req, res) => {
  const apiKey = process.env.OPENAI_API_KEY;
  if (!apiKey) {
    return res.status(503).json({
      ok: false,
      service: "ChessGPT coach and play server",
      openAIConfigured: false,
      openAIReachable: false,
      model: MODEL,
      connectionError: "The server owner has not configured OPENAI_API_KEY."
    });
  }

  // A tiny Responses API call verifies authentication and actual model generation.
  // This runs only when the user taps Connect / Test API.
  try {
    const upstream = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        model: MODEL,
        input: "Reply with the single word OK.",
        max_output_tokens: 16
      }),
      signal: AbortSignal.timeout(20_000)
    });

    if (!upstream.ok) {
      const safeMessage = upstream.status === 401
        ? "OpenAI rejected the server API key."
        : upstream.status === 403
          ? "The API key does not have permission to use this model or endpoint."
          : upstream.status === 429
            ? "OpenAI rate limit or quota reached. Check the API project limits and billing."
            : `OpenAI model test failed (HTTP ${upstream.status}).`;
      return res.status(502).json({
        ok: false,
        service: "ChessGPT coach and play server",
        openAIConfigured: true,
        openAIReachable: false,
        model: MODEL,
        connectionError: safeMessage
      });
    }

    const result = await upstream.json();
    const generatedText = Array.isArray(result.output)
      ? result.output.some((item) =>
          item.type === "message" &&
          Array.isArray(item.content) &&
          item.content.some((part) => part.type === "output_text" && typeof part.text === "string")
        )
      : false;

    if (!generatedText) {
      return res.status(502).json({
        ok: false,
        service: "ChessGPT coach and play server",
        openAIConfigured: true,
        openAIReachable: false,
        model: MODEL,
        connectionError: "OpenAI responded, but the model test did not return text."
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
    return res.status(502).json({
      ok: false,
      service: "ChessGPT coach and play server",
      openAIConfigured: true,
      openAIReachable: false,
      model: MODEL,
      connectionError: "The server could not complete a test request to OpenAI."
    });
  }
});

registerChatGPTPlayRoute(app);
registerChatGPTCoachRoute(app);

app.use((error, _req, res, _next) => {
  if (error?.type === "entity.too.large") {
    return res.status(413).json({ error: "Request body is too large." });
  }
  if (error instanceof SyntaxError && "body" in error) {
    return res.status(400).json({ error: "Request body must be valid JSON." });
  }
  if (error?.message === "Origin is not allowed by ChessGPT.") {
    return res.status(403).json({ error: "This origin is not allowed." });
  }
  console.error("ChessGPT server error:", error?.message || "Unknown error");
  return res.status(500).json({ error: "The ChessGPT server encountered an error." });
});

app.listen(PORT, () => {
  console.log(`ChessGPT server listening on port ${PORT}`);
});
