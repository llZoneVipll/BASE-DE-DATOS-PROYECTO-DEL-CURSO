from pathlib import Path

from dotenv import load_dotenv
from flask import Flask, redirect, url_for

from db import close_connection
from trazabilidad import bp_trazabilidad


def create_app():
    load_dotenv(Path(__file__).with_name(".env"))
    app = Flask(__name__)
    app.teardown_appcontext(close_connection)
    app.register_blueprint(bp_trazabilidad)

    @app.get("/")
    def inicio():
        return redirect(url_for("trazabilidad.buscar"))

    return app
