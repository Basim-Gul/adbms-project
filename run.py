"""
Application entry point for OERPS (Flask / Waitress / Gunicorn).
Uses Waitress production WSGI server by default when run directly;
set FLASK_DEBUG=1 for local auto-reload development mode.
"""

import os
from app import create_app

app = create_app()

if __name__ == "__main__":
    host = os.getenv("HOST", "0.0.0.0")
    port = int(os.getenv("PORT", "5000"))
    debug = os.getenv("FLASK_DEBUG", "0") == "1"

    if debug:
        app.run(host=host, port=port, debug=True)
    else:
        from waitress import serve
        print(f"Serving OERPS in production WSGI mode on http://{host}:{port}")
        serve(app, host=host, port=port, threads=8)
