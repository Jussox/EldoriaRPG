# Eldoria — Estructura técnica

## Principios

- Separación por responsabilidad.
- Escenas reutilizables y scripts pequeños.
- Datos del juego separados de la lógica de presentación.
- Sistemas desacoplados mediante señales y servicios cuando corresponda.
- Persistencia local encapsulada para facilitar pruebas y una futura migración.
- No introducir complejidad de multijugador en la primera versión.

## Estructura objetivo

```text
EldoriaRPG/
├── project.godot
├── README.md
├── .gitignore
├── docs/
│   ├── GAME_DESIGN.md
│   ├── ROADMAP.md
│   └── TECHNICAL_STRUCTURE.md
├── assets/
│   ├── characters/
│   ├── environments/
│   ├── enemies/
│   ├── ui/
│   ├── audio/
│   └── fonts/
├── scenes/
│   ├── main/
│   ├── world/
│   ├── characters/
│   ├── enemies/
│   ├── npcs/
│   └── ui/
├── scripts/
│   ├── core/
│   ├── player/
│   ├── combat/
│   ├── inventory/
│   ├── quests/
│   ├── progression/
│   └── save/
└── data/
    ├── classes/
    ├── items/
    ├── enemies/
    ├── skills/
    └── quests/
```

Esta estructura es una guía inicial, no una obligación de crear todas las carpetas desde el primer día. Se añadirán cuando cada sistema entre en desarrollo.

## Convenciones

- Nombres de archivos y carpetas en minúsculas, con snake_case.
- Nombres de clases y nodos con PascalCase cuando corresponda.
- Una responsabilidad principal por script.
- Evitar concentrar sistemas en una única escena o script.
- Mantener datos configurables fuera de la lógica cuando sea práctico.
- Cada cambio debe poder probarse y describirse en un commit.

## Git

- Rama principal: `main`.
- Para cambios grandes, usar ramas de trabajo y fusionarlas cuando estén probadas.
- Commits pequeños con mensajes descriptivos.
- No subir contraseñas, tokens, claves, archivos temporales ni datos privados.
- No versionar cachés ni archivos generados por Godot.
