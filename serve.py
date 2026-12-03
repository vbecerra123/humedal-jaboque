"""Servidor local para la build WebGL de Unity (archivos .unityweb comprimidos con Brotli).

Uso:  python serve.py [carpeta] [puerto]
Luego abrir http://localhost:8000 (usar "localhost": Brotli solo funciona en HTTPS o localhost).
"""
import http.server
import os
import sys


class UnityHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        if self.path.split("?")[0].endswith(".unityweb"):
            self.send_header("Content-Encoding", "br")
        super().end_headers()

    def guess_type(self, path):
        if path.endswith(".wasm.unityweb"):
            return "application/wasm"
        if path.endswith(".js.unityweb"):
            return "application/javascript"
        if path.endswith(".unityweb"):
            return "application/octet-stream"
        return super().guess_type(path)


if __name__ == "__main__":
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__))
    port = int(sys.argv[2]) if len(sys.argv) > 2 else 8000
    os.chdir(root)
    print(f"Sirviendo {root} en http://localhost:{port}  (Ctrl+C para detener)")
    http.server.ThreadingHTTPServer(("127.0.0.1", port), UnityHandler).serve_forever()
