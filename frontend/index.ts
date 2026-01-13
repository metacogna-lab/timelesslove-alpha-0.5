import index from "./index.html";

const port = process.env.PORT || 3000;
const backendUrl = process.env.BACKEND_URL || "http://localhost:8000";

Bun.serve({
  port,
  routes: {
    "/": index,
    "/api/*": async (req) => {
      // Proxy API requests to backend
      const url = new URL(req.url);
      const backendPath = url.pathname.replace(/^\/api/, '');
      const backendUrlFull = `${backendUrl}${backendPath}${url.search}`;

      try {
        const response = await fetch(backendUrlFull, {
          method: req.method,
          headers: req.headers,
          body: req.method !== 'GET' && req.method !== 'HEAD' ? req.body : undefined,
        });

        return new Response(response.body, {
          status: response.status,
          statusText: response.statusText,
          headers: response.headers,
        });
      } catch (error) {
        console.error('Backend proxy error:', error);
        return new Response('Backend unavailable', { status: 502 });
      }
    },
  },
  development: {
    hmr: true,
  },
});

console.log(`Frontend server running on http://localhost:${port}`);