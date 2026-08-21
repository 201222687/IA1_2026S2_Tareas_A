# Tarea #2 — Inventario RPG con Prolog, Flask y JavaScript

Laboratorio de Inteligencia Artificial 1 — Sección A
Universidad de San Carlos de Guatemala, Facultad de Ingeniería

## 1. Descripción general

El sistema gestiona el inventario de un aventurero de un videojuego RPG en tres capas:

| Capa | Tecnología | Archivo |
|---|---|---|
| Motor de inferencia | SWI-Prolog | [`inventario.pl`](inventario.pl) |
| Backend / API REST | Python (Flask + PySwip) | [`backend/app.py`](backend/app.py) |
| Frontend | HTML + CSS + JavaScript | [`frontend/index.html`](frontend/index.html), [`frontend/app.js`](frontend/app.js) |

El usuario escribe un ítem en el formulario web → el frontend hace un `fetch` GET al backend → el backend inyecta ese ítem en una consulta Prolog vía PySwip → Prolog procesa el inventario general con `append/3`, `length/2`, `member/2`, `reverse/2`, `sort/2` y `msort/2`, e imprime el inventario recursivamente en su propia consola → el backend serializa las variables unificadas a JSON → el frontend las renderiza dinámicamente.

## 2. Motor de inferencia (`inventario.pl`)

### 2.1 Hechos

```prolog
inventario_principal(['Espada', 'Escudo', 'Pocion', 'Pocion']).
inventario_secundario(['Cuerda', 'Antorcha', 'Llave']).
```

- `inventario_principal/1`: 4 ítems, con `'Pocion'` duplicado a propósito (para evidenciar la diferencia entre `sort/2` y `msort/2`).
- `inventario_secundario/1`: 3 ítems, todos distintos.

### 2.2 Recorrido recursivo — `mostrar_inventario/1`

```prolog
mostrar_inventario([]) :-
    writeln('--- Fin del inventario ---').

mostrar_inventario([H|T]) :-
    format("Item: ~w~n", [H]),
    mostrar_inventario(T).
```

- **Caso base**: `mostrar_inventario([])` — al llegar a la lista vacía se detiene la recursión e imprime un mensaje de cierre.
- **Caso recursivo**: `mostrar_inventario([H|T])` — el operador `[H|T]` desestructura la lista en Cabeza (`H`, el ítem actual) y Cola (`T`, el resto). Se imprime `H` y se vuelve a llamar el predicado con `T`, reduciendo la lista en cada llamada hasta alcanzar `[]`. No hay riesgo de bucle infinito porque `T` siempre es más corta que la lista de entrada.

### 2.3 Regla principal — `procesar_inventario/6`

```prolog
procesar_inventario(ItemBuscado, TotalItems, InventarioInvertido,
                     InventarioUnico, InventarioOrdenado, Encontrado) :-
    inventario_principal(Principal),
    inventario_secundario(Secundario),
    append(Principal, Secundario, InventarioGeneral),
    length(InventarioGeneral, TotalItems),
    ( member(ItemBuscado, InventarioGeneral)
    -> Encontrado = 'si'
    ;  Encontrado = 'no'
    ),
    reverse(InventarioGeneral, InventarioInvertido),
    sort(InventarioGeneral, InventarioUnico),
    msort(InventarioGeneral, InventarioOrdenado),
    mostrar_inventario(InventarioGeneral).
```

Aridad 6 (1 entrada + 5 variables de salida unificadas). Métodos nativos usados, en orden:

| Método | Aridad | Uso en la regla |
|---|---|---|
| `append/3` | 3 | Concatena `inventario_principal` + `inventario_secundario` en `InventarioGeneral`. |
| `length/2` | 2 | Cuenta los elementos de `InventarioGeneral` → `TotalItems`. |
| `member/2` | 2 | Verifica si `ItemBuscado` pertenece a `InventarioGeneral` → unifica `Encontrado` (`si`/`no`). |
| `reverse/2` | 2 | Invierte el orden de `InventarioGeneral` → `InventarioInvertido`. |
| `sort/2` | 2 | Ordena y **elimina duplicados** → `InventarioUnico`. |
| `msort/2` | 2 | Ordena **conservando duplicados** → `InventarioOrdenado`. |

La última instrucción llama a `mostrar_inventario(InventarioGeneral)`, que imprime cada ítem recursivamente en la consola donde corre `swipl` (o, en este caso, en la consola del servidor Flask, ya que PySwip ejecuta la consulta dentro del proceso de Python).

El archivo compila sin `Syntax Error` y sin advertencias de *Singleton Variables* (verificado con `swipl -q -g "consult('inventario.pl')..."`).

## 3. Backend (`backend/app.py`)

- Framework: **Flask**. Integración con Prolog: **PySwip**.
- Al iniciar, se crea una única instancia `Prolog()` y se hace `prolog.consult(...)` del archivo `inventario.pl` una sola vez (no en cada petición).
- Endpoint: `GET /api/inventario?item=<ItemBuscado>`
  - Valida que `item` no esté vacío y que solo contenga letras/espacios (evita inyección de código Prolog en la consulta armada como texto).
  - Normaliza el texto con `.capitalize()` para que coincida con el formato de los átomos en los hechos (`Pocion`, `Espada`, …).
  - Construye la consulta `procesar_inventario('Item', TotalItems, InventarioInvertido, InventarioUnico, InventarioOrdenado, Encontrado)` y la ejecuta con `prolog.query(...)`.
  - Toma la primera solución (diccionario de variables unificadas) y arma la respuesta JSON.
- CORS: habilitado globalmente con `flask_cors.CORS(app)`, para que el frontend (servido desde otro origen/puerto) pueda consumir la API sin ser bloqueado por el navegador.

### Ejemplo de respuesta JSON

```json
{
  "itemBuscado": "Pocion",
  "encontrado": true,
  "totalItems": 7,
  "inventarioInvertido": ["Llave", "Antorcha", "Cuerda", "Pocion", "Pocion", "Escudo", "Espada"],
  "inventarioUnico": ["Antorcha", "Cuerda", "Escudo", "Espada", "Llave", "Pocion"],
  "inventarioOrdenado": ["Antorcha", "Cuerda", "Escudo", "Espada", "Llave", "Pocion", "Pocion"]
}
```

## 4. Frontend (`frontend/index.html`, `frontend/app.js`)

- Formulario simple con un `<input type="text">` y un botón "Buscar".
- `app.js` escucha el evento `submit` del formulario, evita el recargo de página con `preventDefault()`, y hace `fetch` de forma asíncrona (`async/await`) a `http://127.0.0.1:5000/api/inventario?item=...`.
- Si la respuesta es exitosa, `renderizarResultado()` construye HTML dinámicamente (template strings) y lo inyecta en `#resultado`: total de ítems, lista invertida, lista sin duplicados y lista con duplicados.
- Si el backend responde con error o la conexión falla (por ejemplo, backend caído o problema de CORS), se muestra el mensaje de error en pantalla en vez de romper la página.

## 5. Cómo ejecutar el proyecto

### 5.1 Requisitos

- [SWI-Prolog](https://www.swi-prolog.org/) instalado y accesible en el PATH (`swipl`).
- Python 3.10+ con las dependencias de `backend/requirements.txt`:

```bash
pip install -r backend/requirements.txt
```

### 5.2 Levantar el backend

```bash
cd backend
python app.py
```

El servidor queda escuchando en `http://127.0.0.1:5000`.

### 5.3 Servir el frontend

Cualquier servidor estático sirve (Live Server de VS Code, `python -m http.server`, etc.). Ejemplo:

```bash
cd frontend
python -m http.server 5500
```

Y abrir `http://127.0.0.1:5500/index.html` en el navegador.

### 5.4 Probar la API directamente (opcional)

```bash
curl "http://127.0.0.1:5000/api/inventario?item=Pocion"
```

## 6. Evidencia de ejecución

**Frontend — consulta exitosa de "Pocion":**

![Resultado en el frontend](capturas/image.png)

**Consola del backend — impresión recursiva de Prolog:**

```
Item: Espada
Item: Escudo
Item: Pocion
Item: Pocion
Item: Cuerda
Item: Antorcha
Item: Llave
--- Fin del inventario ---
127.0.0.1 - - [20/Aug/2026 21:31:52] "GET /api/inventario?item=Pocion HTTP/1.1" 200 -
```

![Log del backend](capturas/image-1.png)

## 7. Estructura del repositorio

```
Tarea2/
├── inventario.pl          # Motor de inferencia Prolog
├── backend/
│   ├── app.py              # API REST (Flask + PySwip)
│   └── requirements.txt
├── frontend/
│   ├── index.html
│   ├── app.js
│   └── style.css
├── capturas/                # Screenshots de evidencia funcional
└── README.md                 # Este documento
```
