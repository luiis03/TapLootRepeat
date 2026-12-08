---
name: balance-check
description: "Revisa el equilibrio de Skörd: valores atípicos, progresiones rotas, estrategias degeneradas y desequilibrios de economía en fórmulas, CSV de balance e informes del simulador. Úsalo con 'revisa el balance', '/balance-check combate|economia|progresion|loot' o pasando la ruta de un CSV."
argument-hint: "[combate|economia|progresion|loot|ruta-a-csv]"
user-invocable: true
---

<!-- Adaptado de Claude-Code-Game-Studios (MIT, (c) 2026 Donchitos). Ver docs/THIRD_PARTY.md -->

# Revisión de equilibrio

## 0. Sin datos no hay veredicto
Antes de analizar, haz una lista de las entradas y marca cada una como `ENCONTRADO` o `AUSENTE`:
- `balance/*.csv` (valores)
- `docs/GDD.md` y `docs/design/*.md` (objetivos y rangos esperados)
- `balance/reports/*` (salidas del simulador)

Si falta lo necesario para una sección, esa sección es **`NO EVALUADO — SIN DATOS`**, indicando qué falta. Si falta todo, ese es el veredicto completo.

**Un veredicto "NO EVALUADO" es un resultado correcto.** Que no se encuentren problemas porque no había nada que revisar **no** verifica nada.

## 1. Dominio
Lee el dominio de `$ARGUMENTS`. Si no viene, pregunta al autor.
- **combate:** daño de toque frente a automático, combo, crítico, elementos, tiempo para matar por fase, furia de los jefes, defensa (¿hay estados inmortales?).
- **economia:** oro, Semillas, Ascuas y materiales; fuentes y sumideros, acumulación, bucles infinitos; coste de reforjar y ascender.
- **progresion:** curva de poder frente a vida de los enemigos por fase; muros; tiempo por Siega (la primera a los 20–30 min y después 1–3 h); zonas muertas y saltos bruscos.
- **loot:** tiempo esperado por rareza, suelo de los jefes, presión del inventario (~40 huecos) frente al ritmo de caída, objetos que nunca sirven.
- **ruta a un CSV:** léelo y deduce el dominio.

## 2. Lectura
Lee los CSV del dominio y la sección del GDD o del documento de diseño correspondiente. Busca los encabezados con Grep (`^#`) y lee solo esos rangos. Anota cada archivo leído.

## 3. Análisis
- **Compara cada valor con su objetivo** (rango del GDD o de `docs/design/`).
  - Si está fuera del rango, es un valor atípico.
  - Si no tiene objetivo declarado, va a "Valores a vigilar" como `sin rango declarado — no evaluado`.
- **Comprobaciones específicas de Skörd:**
  - Pulsar rinde ×3–5 más que el modo automático (también con el auto-toque de los anuncios activo).
  - El progreso sin conexión nunca supera al activo y respeta su tope.
  - Ninguna opción domina a todas las demás (escuela elemental, afijo, conjunto).
  - Ningún muro es infranqueable sin reiniciar, y ningún reinicio es inútil.
  - Los números enormes no rompen el formato (sufijos K/M/B/T/aa…) ni la precisión.
  - Las recompensas de anuncio son comodidad, no pay-to-win.

## 4. Informe
```
## Revisión de equilibrio: [sistema]

### Fuentes analizadas
- [archivos]

### Estado: [NO EVALUADO / SANO / DUDAS / PROBLEMAS CRÍTICOS]

### Valores atípicos
| Valor | Rango esperado | Actual | Problema |
|---|---|---|---|

### Estrategias degeneradas
- [descripción y por qué es un problema]

### Progresión
[tabla de la curva por fase o por Siega]

### Recomendaciones
| Prioridad | Problema | Arreglo propuesto | Impacto |
|---|---|---|---|

### Valores a vigilar
[valores sin rango o en el límite, con su ajuste sugerido]
```

El estado lo marca el peor hallazgo, en este orden:
1. **PROBLEMAS CRÍTICOS:** una opción domina a todas, la progresión se atasca o es imposible, o hay un bucle sin sumidero.
2. **DUDAS:** valores atípicos o curvas que se arreglan ajustando números.
3. **NO EVALUADO:** faltan datos u objetivos (indica cuáles).
4. **SANO:** todo se ha evaluado contra un objetivo y no hay hallazgos.

## 5. Después
Pregunta al autor:
- **[A]** Arreglar ahora el problema más prioritario. Se edita el CSV en `balance/`, nunca `data/*.json`, y después se regenera y se vuelve a revisar.
- **[B]** Guardar el informe en `balance/reports/balance-check-[sistema]-[AAAA-MM-DD].md`.
- **[C]** Parar aquí.

Si un arreglo cambia un valor que define el GDD, avisa de que hay que actualizar también `docs/GDD.md` en la misma PR.
