"""Gunicorn production configuration reading Cloud Run's PORT environment variable."""

import os

port = os.environ.get("PORT", "8080")
bind = f"0.0.0.0:{port}"
workers = 1
threads = 4
timeout = 120
preload_app = True
