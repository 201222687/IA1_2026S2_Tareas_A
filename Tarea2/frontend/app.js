// app.js
// Tarea #2 - IA1. Consume la API REST del backend (Flask + PySwip)
// y renderiza dinamicamente el resultado en el DOM.

// URL base del backend. Debe coincidir con host/puerto de app.py.
const API_URL = "http://127.0.0.1:5000/api/inventario";

const form = document.getElementById("form-busqueda");
const divResultado = document.getElementById("resultado");

// Se escucha el evento "submit" del formulario en lugar del click del
// boton, para que tambien funcione al presionar Enter en el input.
form.addEventListener("submit", async (evento) => {
    evento.preventDefault(); // evita el recargo de pagina por defecto

    const item = document.getElementById("item").value.trim();
    if (!item) return;

    divResultado.innerHTML = "<p>Consultando...</p>";

    try {
        // fetch asincrono con el item como query string, ej:
        // http://127.0.0.1:5000/api/inventario?item=Pocion
        const url = `${API_URL}?item=${encodeURIComponent(item)}`;
        const respuesta = await fetch(url);
        const datos = await respuesta.json();

        if (!respuesta.ok) {
            mostrarError(datos.error || "Error desconocido en el backend.");
            return;
        }

        renderizarResultado(datos);
    } catch (error) {
        // Se captura aqui un fallo de red (backend caido, CORS, etc.)
        mostrarError(`No se pudo conectar con el backend: ${error.message}`);
    }
});

function mostrarError(mensaje) {
    divResultado.innerHTML = `<p class="error">${mensaje}</p>`;
}

// Convierte un arreglo JS en una lista <ul><li> para el DOM.
function listaHTML(arreglo) {
    return `<ul>${arreglo.map((i) => `<li>${i}</li>`).join("")}</ul>`;
}

// Toma el JSON devuelto por Flask y lo plasma dinamicamente en pantalla.
function renderizarResultado(datos) {
    const badgeClase = datos.encontrado ? "si" : "no";
    const badgeTexto = datos.encontrado ? "Encontrado" : "No encontrado";

    divResultado.innerHTML = `
        <h2>Resultado para "${datos.itemBuscado}"
            <span class="badge ${badgeClase}">${badgeTexto}</span>
        </h2>
        <p><strong>Total de items:</strong> ${datos.totalItems}</p>

        <h3>Inventario invertido (reverse/2)</h3>
        ${listaHTML(datos.inventarioInvertido)}

        <h3>Inventario ordenado sin duplicados (sort/2)</h3>
        ${listaHTML(datos.inventarioUnico)}

        <h3>Inventario ordenado con duplicados (msort/2)</h3>
        ${listaHTML(datos.inventarioOrdenado)}
    `;
}
