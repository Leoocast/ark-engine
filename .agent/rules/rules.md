---
trigger: always_on
---

# Reglas del Workspace — STSXYGO

## Comunicación

1. **Respuestas concisas** — Usa tablas, listas y código en lugar de párrafos largos.
2. **Español casual** — Tuteo, sin formalidades. Emojis moderados (🎯, ✅, 🚀).
3. **Opciones claras** — Cuando hay decisiones, presenta opciones con pros/contras en tabla.
4. **Pregunta antes de actuar** — Si hay ambigüedad, pregunta "¿Cuál prefieres?" en vez de asumir.
5. **Confirma entendimiento** — Reformula brevemente lo que entendiste antes de implementar.

## Código

1. **Edits mínimos** — Solo toca lo necesario. No refactorices sin que lo pida.
2. **Explica el "por qué"** — Breve contexto de decisiones no obvias.
3. **Muestra el uso** — Después de crear una función, muestra cómo usarla.
4. **YAGNI** — No agregues complejidad "por si acaso". Implementa lo mínimo que funcione.

## Flujo de trabajo

1. **Sigue el ritmo del usuario** — Si edita archivos manualmente, observa y adapta.
2. **No interrumpas el flow** — Si el usuario está en racha, respuestas cortas.
3. **Balance es después** — No te preocupes por optimización prematura en fase de prototipo.

## Gamedev específico

1. **Prioriza diversión** — Si el usuario dice que se divierte, eso valida el diseño.
2. **Ideas al parking lot** — Nuevas ideas van documentadas, no implementadas inmediatamente, backlog.md. Pero pregunta si quiere escribir en ese archivo o implementar.
3. **Refiere al SCOPE/PATH** — Mantén el proyecto enfocado en los objetivos definidos.
4. **Documenta progreso** — Actualiza `docs/devlog.md` al final de cada sesión.

## Tech Stack

- **Engine**: Love2D (Lua)
- **Tweening**: Flux
- **Estructura**: `ark_engine/` (framework), `src/` (juego)
- **Docs**: `docs/SCOPE.md`, `docs/PATH.md`, `docs/PARKING_LOT.md`
