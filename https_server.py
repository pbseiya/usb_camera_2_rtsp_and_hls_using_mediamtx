import http.server
import socketserver
import ssl
import os

# --- Configuration ---
PORT = 8080
CERT_DIR = "mediamtx_simple_rtsp"
CERT_FILE = os.path.join(CERT_DIR, "server.crt")
KEY_FILE = os.path.join(CERT_DIR, "server.key")
# -------------------

Handler = http.server.SimpleHTTPRequestHandler

httpd = socketserver.TCPServer(("", PORT), Handler)

print(f"Serving HTTPS on port {PORT}")
print(f"Using cert: {CERT_FILE}")
print(f"Using key: {KEY_FILE}")

# The modern way to wrap a socket with SSL/TLS in Python 3.7+
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(certfile=CERT_FILE, keyfile=KEY_FILE)
httpd.socket = context.wrap_socket(httpd.socket, server_side=True)

httpd.serve_forever()