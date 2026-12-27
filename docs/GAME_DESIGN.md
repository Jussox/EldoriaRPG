# Eldoria — Visión y diseño del juego

> Documento vivo. Los nombres, cifras y sistemas marcados como provisionales pueden cambiar durante el diseño.

## 1. Concepto

Eldoria es un RPG 2D de fantasía con cámara top-down, pixel art, combate en tiempo real, exploración, misiones, clases, profesiones, mascotas y progresión del personaje. Toma inspiración general de MMORPG clásicos, pero tendrá mundo, personajes, historia y contenido originales.

## 2. Alcance inicial

- Plataforma objetivo: Android.
- Orientación: horizontal.
- Motor: Godot 4.
- Lenguaje: GDScript.
- Primera versión: un jugador, completamente offline.
- Guardado: local.
- Diseño técnico: modular y preparado para una posible expansión multijugador futura; no habrá servidores ni juego online en la primera versión.

## 3. Mundo

El mundo contempla siete reinos provisionales:

1. Eldoria — praderas y bosques.
2. Drakmor — montañas y volcanes.
3. Aetheris — ciudades y torres mágicas.
4. Nymara — costas e islas.
5. Valthera — tierras heladas.
6. Zareth — desiertos y ruinas.
7. Nocthar — territorios oscuros y magia prohibida.

La aventura comienza en **Villa Roble**, una pequeña aldea del reino de Eldoria. Sus lugares iniciales propuestos son la posada, tienda general, herrería, tablero de misiones y casa del alcalde.

Las zonas se conectarán mediante caminos y accesos desbloqueables. Algunas serán mapas amplios; otras, ciudades, cuevas, mazmorras o áreas secretas. El minimapa permanecerá visible y el mapa general se abrirá desde el menú. La niebla de guerra descubrirá el terreno al explorarlo.

## 4. Personaje y clases

El jugador crea y personaliza su personaje al inicio y comienza como **Aprendiz**. Más adelante podrá elegir entre seis clases iniciales:

- Guerrero
- Mago
- Arquero
- Asesino
- Sacerdote
- Invocador

La progresión contempla evoluciones de clase, atributos distribuidos manualmente (STR, AGI, VIT, INT, DEX y LUK) y un sistema mixto de habilidades: algunas se obtienen al subir de nivel y otras mediante árboles de habilidades.

La apariencia física inicial será permanente. La ropa, armadura, armas y accesorios podrán cambiar y reflejarse visualmente en el personaje.

## 5. Combate y criaturas

El combate será en tiempo real. El jugador podrá seleccionar objetivos, usar ataques básicos y habilidades manualmente, moverse para interrumpir acciones y activar ataque automático contra el objetivo seleccionado.

Los monstruos tendrán comportamientos diferenciados. Los jefes podrán tener fases y ataques especiales. La primera implementación debe ser sencilla y ampliarse después de validar el combate básico.

## 6. Progresión y actividades

Sistemas previstos para etapas posteriores:

- Misiones principales, secundarias, diarias, semanales y ocultas.
- Amistad individual con NPC y reputación por reino.
- Logros y títulos equipables.
- Profesiones: herrero, alquimista, cocinero, minero, recolector y sastre.
- Mascotas de combate con estadísticas y progresión.
- Viviendas comprables y decorables.
- Banco compartido entre ciudades y almacenamiento propio por vivienda.
- Tiendas especializadas y economía basada principalmente en oro.

## 7. Inventario y equipo

El inventario combinará casillas y pestañas por categoría. Tendrá capacidad limitada ampliable, acumulación de objetos y acciones para inspeccionar, comparar, equipar, desequipar y vender.

El equipo dependerá de la clase y modificará estadísticas. Las rarezas previstas son común, poco común, raro, épico, legendario y mítico. El botín se agregará directamente al inventario; no se convertirá automáticamente en materiales.

## 8. Tiempo y descanso

Se contempla un ciclo de día y noche y rutinas para los NPC. La propuesta inicial es que un día del juego dure 36 minutos reales. Dormir en posadas o puntos de descanso permitirá recuperar HP/MP, adelantar la hora y guardar la partida.

## 9. Reglas de diseño

- No perder EXP, inventario ni equipo al morir.
- Los eventos del mundo estarán vinculados a misiones o consecuencias del mundo, no aparecerán arbitrariamente.
- El jugador podrá desarrollar varias profesiones sin perder el progreso al cambiar de actividad.
- Las decisiones importantes de historia podrán afectar caminos, recompensas o acontecimientos.
- Los sistemas avanzados se implementarán solo después de tener una base jugable estable.
