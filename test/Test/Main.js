import http from "node:http";

// A server for the test, on a port the system chooses. Its routes answer
// as fixed text, so the test holds the client and not the server.
//   GET  /health         200 "ok"
//   GET  /note/<id>      200 {"id":"<id>","text":"..."}; 404 {"error":...} for "missing"
//   POST /note           200 the body as sent
//   GET  /odd            418 "teapot"
//   GET  /slow           answers after two seconds
export const serveImpl = (onListening) => () => {
  const server = http.createServer((request, response) => {
    let sent = "";
    request.on("data", (chunk) => { sent += chunk; });
    request.on("end", () => {
      const url = new URL(request.url, "http://localhost");
      const answer = (status, body) => {
        response.writeHead(status, { "Content-Type": "text/plain" });
        response.end(body);
      };
      const segments = url.pathname.split("/").filter((s) => s !== "");
      if (request.method === "GET" && url.pathname === "/health") answer(200, "ok");
      else if (request.method === "GET" && segments[0] === "note" && segments.length === 2) {
        const id = decodeURIComponent(segments[1]);
        if (id === "missing") answer(404, JSON.stringify({ error: "no note has that id" }));
        else answer(200, JSON.stringify({ id, text: "kept" }));
      }
      else if (request.method === "POST" && url.pathname === "/note") answer(200, sent);
      else if (url.pathname === "/odd") answer(418, "teapot");
      else if (url.pathname === "/slow") setTimeout(() => answer(200, "ok"), 2000);
      else answer(404, "nowhere");
    });
  });
  server.listen(0, "127.0.0.1", () => {
    const close = () => { server.closeAllConnections?.(); server.close(); };
    onListening({ base: "http://127.0.0.1:" + server.address().port, close })();
  });
};
