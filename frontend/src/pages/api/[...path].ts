import type { NextApiRequest, NextApiResponse } from "next";
import http from "http";
import https from "https";

export const config = {
  api: {
    bodyParser: false,
    externalResolver: true,
  },
};

function getBackendBaseUrl(): string {
  const configured =
    process.env.BACKEND_INTERNAL_URL ||
    process.env.NEXT_PUBLIC_API_URL ||
    "http://localhost:5000/api";

  return configured.endsWith("/") ? configured.slice(0, -1) : configured;
}

export default function handler(req: NextApiRequest, res: NextApiResponse) {
  const pathSegments = Array.isArray(req.query.path)
    ? req.query.path
    : req.query.path
    ? [req.query.path]
    : [];

  const targetBase = getBackendBaseUrl();
  const rawUrl = req.url || "";
  const queryIndex = rawUrl.indexOf("?");
  const queryString = queryIndex >= 0 ? rawUrl.slice(queryIndex) : "";
  const targetUrl = new URL(`${targetBase}/${pathSegments.join("/")}${queryString}`);

  const client = targetUrl.protocol === "https:" ? https : http;
  const headers: http.OutgoingHttpHeaders = { ...req.headers };
  delete headers.host;
  delete headers.connection;

  const proxyReq = client.request(
    targetUrl,
    {
      method: req.method,
      headers,
    },
    (proxyRes) => {
      res.writeHead(proxyRes.statusCode || 502, proxyRes.headers);
      proxyRes.pipe(res, { end: true });
    }
  );

  proxyReq.on("error", (err) => {
    console.error("Erro no proxy para o backend:", err.message);
    if (!res.headersSent) {
      res.status(502).json({
        message: "Não foi possível conectar ao servidor backend.",
      });
    } else {
      res.end();
    }
  });

  req.pipe(proxyReq, { end: true });
}
