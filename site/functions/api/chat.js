// ChimpChamp's AI server (a Cloudflare Pages Function at /api/chat).
// It keeps the Google Gemini key secret: the app sends the chat here, this adds the key and asks Gemini.
// Set GEMINI_KEY in Cloudflare (Settings > Variables and Secrets). Optional: GEMINI_MODEL to use another model.

const MAX_BODY = 300000;   // characters; one chat turn with the day's data is far smaller

// GET /api/chat -> {ready:true} when the key is set, so the app knows to switch Chimp to live AI.
export async function onRequestGet({ env }) {
  return Response.json({ ready: !!env.GEMINI_KEY });
}

export async function onRequestPost({ request, env }) {
  if (!env.GEMINI_KEY) return Response.json({ error: 'AI is not set up yet' }, { status: 503 });
  const raw = await request.text();
  if (raw.length > MAX_BODY) return Response.json({ error: 'message too long' }, { status: 413 });
  let body;
  try { body = JSON.parse(raw); } catch { return Response.json({ error: 'bad request' }, { status: 400 }); }
  if (!Array.isArray(body.contents) || !body.contents.length) return Response.json({ error: 'bad request' }, { status: 400 });

  const model = env.GEMINI_MODEL || 'gemini-2.5-flash';
  const generationConfig = { maxOutputTokens: 700, temperature: 0.8 };
  if (model.startsWith('gemini-2.5-flash')) generationConfig.thinkingConfig = { thinkingBudget: 0 };   // quick replies, no long thinking
  const res = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'x-goog-api-key': env.GEMINI_KEY },
    body: JSON.stringify({ contents: body.contents, tools: body.tools, generationConfig }),
  });
  return new Response(await res.text(), { status: res.status, headers: { 'content-type': 'application/json' } });
}
