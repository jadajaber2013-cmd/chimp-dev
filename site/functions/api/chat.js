// ChimpChamp's AI server (a Cloudflare Pages Function at /api/chat), using Cloudflare's built-in Workers AI.
// No API key: add a Workers AI binding named AI to the Pages project (Settings > Bindings > Add > Workers AI).
// Optional: set AI_MODEL to use another Workers AI model.
//
// The app talks in Gemini's chat format ({contents, tools} in, {candidates} out). This file translates
// that to Workers AI messages and back, so the app works the same with either service.

const MODEL = '@cf/meta/llama-3.3-70b-instruct-fp8-fast';
const MAX_BODY = 300000;   // characters; one chat turn with the day's data is far smaller

// GET /api/chat -> {ready:true} once the AI binding is added, so the app switches Chimp to live AI.
export async function onRequestGet({ env }) {
  return Response.json({ ready: !!env.AI });
}

export async function onRequestPost({ request, env }) {
  if (!env.AI) return Response.json({ error: 'AI is not set up yet' }, { status: 503 });
  const raw = await request.text();
  if (raw.length > MAX_BODY) return Response.json({ error: 'message too long' }, { status: 413 });
  let body;
  try { body = JSON.parse(raw); } catch { return Response.json({ error: 'bad request' }, { status: 400 }); }
  if (!Array.isArray(body.contents) || !body.contents.length) return Response.json({ error: 'bad request' }, { status: 400 });

  const tools = (body.tools || []).flatMap(t => t.functionDeclarations || [])
    .map(d => ({ name: d.name, description: d.description, parameters: d.parameters }));
  let out;
  try {
    out = await env.AI.run(env.AI_MODEL || MODEL, { messages: toMessages(body.contents, body.systemInstruction), ...(tools.length ? { tools } : {}), max_tokens: 700, temperature: 0.8 });
  } catch (e) {
    const busy = /limit|capacity|429|neurons/i.test(String(e && e.message));
    return Response.json({ error: busy ? 'daily AI limit reached' : 'AI error' }, { status: busy ? 429 : 502 });
  }
  return Response.json({ candidates: [{ content: { role: 'model', parts: toParts(out) }, finishReason: 'STOP' }] });
}

// Gemini contents -> Workers AI messages
function toMessages(contents, system) {
  const sys = system && Array.isArray(system.parts) ? system.parts.map(p => p.text || '').join('\n').trim() : '';
  const messages = sys ? [{ role: 'system', content: sys }] : [];
  for (const c of contents) {
    for (const p of c.parts || []) {
      if (p.text) messages.push({ role: c.role === 'model' ? 'assistant' : 'user', content: p.text });
      else if (p.functionCall) messages.push({ role: 'assistant', content: JSON.stringify({ name: p.functionCall.name, arguments: p.functionCall.args || {} }) });
      else if (p.functionResponse) messages.push({ role: 'tool', name: p.functionResponse.name, content: JSON.stringify(p.functionResponse.response) });
    }
  }
  return messages;
}

// Workers AI result -> Gemini parts (tool calls first, otherwise the text reply)
function toParts(out) {
  const calls = (out && out.tool_calls) || [];
  if (calls.length) return calls.map(c => ({ functionCall: { name: c.name, args: typeof c.arguments === 'string' ? safeJson(c.arguments) : (c.arguments || {}) } }));
  const text = typeof (out && out.response) === 'string' ? out.response : JSON.stringify((out && out.response) || '');
  return [{ text: text.trim() }];
}
function safeJson(s) { try { return JSON.parse(s); } catch { return {}; } }
