% =====================================================================
% inventario.pl
% Tarea #2 - Inteligencia Artificial 1 - Seccion A
% Motor de inferencia en Prolog para el inventario de un aventurero RPG.
% =====================================================================

% ---------------------------------------------------------------------
% 1. HECHOS (base de conocimiento)
% ---------------------------------------------------------------------

% inventario_principal/1
% Lista de items principales del aventurero (>= 4 items).
% 'Pocion' aparece dos veces a proposito para probar sort/2 vs msort/2.
inventario_principal(['Espada', 'Escudo', 'Pocion', 'Pocion']).

% inventario_secundario/1
% Lista de items secundarios del aventurero, todos distintos (>= 3 items).
inventario_secundario(['Cuerda', 'Antorcha', 'Llave']).

% ---------------------------------------------------------------------
% 2. RECORRIDO RECURSIVO
% ---------------------------------------------------------------------

% mostrar_inventario/1
% Recorre e imprime en consola cada item del inventario.
%
% Caso base: la lista vacia [] marca el fin de la recursion, no hay
% mas items que imprimir, solo se notifica el termino del recorrido.
mostrar_inventario([]) :-
    writeln('--- Fin del inventario ---').

% Caso recursivo: se desestructura la lista en Cabeza [H] y Cola [T]
% mediante el operador [H|T]. Se imprime la Cabeza (item actual) y se
% vuelve a llamar al predicado con la Cola, reduciendo la lista en
% cada llamada hasta llegar al caso base.
mostrar_inventario([H|T]) :-
    format("Item: ~w~n", [H]),
    mostrar_inventario(T).

% ---------------------------------------------------------------------
% 3. REGLA PRINCIPAL DE PROCESAMIENTO
% ---------------------------------------------------------------------

% procesar_inventario/6
% Entrada:  ItemBuscado (atomo a buscar dentro del inventario general)
% Salida (por unificacion):
%   TotalItems          -> cantidad total de items del inventario general
%   InventarioInvertido -> inventario general en orden inverso
%   InventarioUnico     -> inventario ordenado y SIN duplicados
%   InventarioOrdenado  -> inventario ordenado CON duplicados
%   Encontrado          -> 'si' o 'no', segun si ItemBuscado existe
procesar_inventario(ItemBuscado, TotalItems, InventarioInvertido,
                     InventarioUnico, InventarioOrdenado, Encontrado) :-
    % Se obtienen los dos hechos base.
    inventario_principal(Principal),
    inventario_secundario(Secundario),

    % append/3: concatena Principal y Secundario en un solo inventario.
    append(Principal, Secundario, InventarioGeneral),

    % length/2: cuenta cuantos elementos tiene el inventario general.
    length(InventarioGeneral, TotalItems),

    % member/2: verifica si ItemBuscado pertenece al inventario general
    % y unifica Encontrado segun el resultado de la busqueda.
    (   member(ItemBuscado, InventarioGeneral)
    ->  Encontrado = 'si'
    ;   Encontrado = 'no'
    ),

    % reverse/2: invierte el orden del inventario general.
    reverse(InventarioGeneral, InventarioInvertido),

    % sort/2: ordena alfabeticamente y elimina duplicados.
    sort(InventarioGeneral, InventarioUnico),

    % msort/2: ordena alfabeticamente conservando los duplicados.
    msort(InventarioGeneral, InventarioOrdenado),

    % Ultima instruccion: se manda a llamar la regla recursiva para
    % imprimir en consola todos los items del inventario general.
    mostrar_inventario(InventarioGeneral).
