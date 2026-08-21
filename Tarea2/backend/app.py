# =====================================================================
# app.py
# Tarea #2 - Inteligencia Artificial 1 - Seccion A
# Backend (Flask + PySwip) que expone el motor de inferencia de
# inventario.pl como un endpoint REST consumido por el frontend.
# =====================================================================

import os
import re

from flask import Flask, jsonify, request
from flask_cors import CORS
from pyswip import Prolog

# Ruta absoluta del archivo .pl, para que PySwip lo encuentre sin
# importar desde donde se ejecute "python app.py".
RUTA_PROLOG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "inventario.pl")

app = Flask(__name__)

# CORS: habilita que el navegador (origen distinto, ej. file:// o
# http://127.0.0.1:5500) pueda hacer peticiones a esta API sin ser
# bloqueado por la politica de mismo origen.
CORS(app)

# Instancia unica de Prolog para todo el proceso; se carga (consult)
# el archivo .pl una sola vez al iniciar el servidor.
prolog = Prolog()
prolog.consult(RUTA_PROLOG)

# Solo se permiten letras (con o sin acentos) y espacios en el item
# buscado, para evitar inyectar codigo Prolog arbitrario en la consulta.
ITEM_VALIDO = re.compile(r"^[A-Za-zÀ-ÿ ]{1,40}$")


@app.route("/api/inventario", methods=["GET"])
def consultar_inventario():
    """
    GET /api/inventario?item=<ItemBuscado>

    Ejecuta la consulta principal de Prolog (procesar_inventario/6)
    inyectando el parametro "item" recibido por query string y
    devuelve las variables unificadas como JSON.
    """
    item_buscado = request.args.get("item", "").strip()

    if not item_buscado:
        return jsonify({"error": "Debe enviar el parametro 'item'."}), 400

    if not ITEM_VALIDO.match(item_buscado):
        return jsonify({"error": "Item invalido. Solo se permiten letras y espacios."}), 400

    # Se capitaliza para que coincida con el formato de los hechos
    # ('Pocion', 'Espada', etc.) sin importar como lo escriba el usuario.
    item_normalizado = item_buscado.capitalize()

    # Se arma la consulta Prolog como texto. El item va entre comillas
    # simples para que Prolog lo interprete como atomo (no variable).
    consulta = (
        f"procesar_inventario('{item_normalizado}', TotalItems, "
        f"InventarioInvertido, InventarioUnico, InventarioOrdenado, Encontrado)"
    )

    resultados = list(prolog.query(consulta))

    if not resultados:
        return jsonify({"error": "No se pudo resolver la consulta en Prolog."}), 500

    # prolog.query devuelve una lista de diccionarios; con esta regla
    # solo existe una solucion (no hay backtracking sobre hechos multiples).
    solucion = resultados[0]

    respuesta = {
        "itemBuscado": item_normalizado,
        "encontrado": solucion["Encontrado"] == "si",
        "totalItems": solucion["TotalItems"],
        "inventarioInvertido": [str(x) for x in solucion["InventarioInvertido"]],
        "inventarioUnico": [str(x) for x in solucion["InventarioUnico"]],
        "inventarioOrdenado": [str(x) for x in solucion["InventarioOrdenado"]],
    }

    return jsonify(respuesta), 200


if __name__ == "__main__":
    # debug=True solo para desarrollo local; host 0.0.0.0 no es
    # necesario aqui porque el frontend corre en la misma maquina.
    app.run(host="127.0.0.1", port=5000, debug=True)
