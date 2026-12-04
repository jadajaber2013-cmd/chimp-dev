// ChimpChamp on Cloudflare Workers: serves the website from public/ and runs Chimp's AI at /api/chat.
// Settings are in wrangler.jsonc (the AI binding is declared there, so no dashboard setup is needed).
import { onRequestGet, onRequestPost } from './functions/api/chat.js';

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === '/api/chat') {
      if (request.method === 'GET') return onRequestGet({ env });
      if (request.method === 'POST') return onRequestPost({ request, env });
      return new Response(null, { status: 405 });
    }
    return env.ASSETS.fetch(request);
  },
};
