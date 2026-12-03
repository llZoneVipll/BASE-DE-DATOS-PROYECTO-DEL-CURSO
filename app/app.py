from pathlib import Path

from dotenv import load_dotenv
from flask import Flask, redirect, url_for

from db import close_connection
from campo import bp_campo
from trazabilidad import bp_trazabilidad
from acopio import bp_acopio


def create_app():
    load_dotenv(Path(__file__).with_name(".env"))
    app = Flask(__name__)
    app.teardown_appcontext(close_connection)
    app.register_blueprint(bp_trazabilidad)
    app.register_blueprint(bp_campo)
    app.register_blueprint(bp_acopio)

    @app.get("/")
    def inicio():
        return redirect(url_for("trazabilidad.buscar"))

    return app
