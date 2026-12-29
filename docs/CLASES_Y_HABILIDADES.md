# Etapa 4: clases y habilidades

Estado: implementado en código, **sin probar en Godot**.

## Confirmado (tu documento de diseño)
- Se comienza como Aprendiz; seis clases.
- Atributos STR, AGI, VIT, INT, DEX, LUK con puntos manuales.
- Habilidades por nivel y por árbol.

## Provisional / propuesta (falta tu aprobación)
- Clase en nivel 5; 3 puntos de atributo por nivel; 1 punto de árbol por nivel desde el 5.
- Experiencia total para el nivel L: 10 × L × (L − 1).
- Árbol de 2 nodos por clase (una habilidad y una pasiva).
- Nombres y números de habilidades, pasivas y bonos (ver `scripts/data/classes.gd`).
- Efecto de cada atributo (ver `scripts/progression/progression.gd`).

## Pendiente
- ¿Se puede cambiar de clase o reiniciar puntos?
- Equipamiento restringido por clase (aún no hay objetos propios de clase).
- Proyectiles y efectos visuales: el daño a distancia es instantáneo.
- Invocaciones del Invocador (depende de mascotas).
- Evoluciones de clase.
