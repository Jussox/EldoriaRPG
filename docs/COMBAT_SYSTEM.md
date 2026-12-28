# Sistema inicial de combate de Eldoria

## Implementado en esta etapa
- Enemigos con vida, detección, persecución y ataque por proximidad.
- Selección del enemigo cercano y ataque básico del jugador.
- Daño al jugador, derrota del enemigo y recompensas de EXP/oro.
- Controles de teclado y botón táctil de ataque.

## Archivos
- `scripts/enemy.gd`: IA y estado de un enemigo.
- `scenes/Enemy.tscn`: escena reutilizable de enemigo.
- `scripts/combat_manager.gd`: selección de objetivo, ataque y recompensas.
- `scripts/player.gd`: vida, dirección y ataque del jugador.
- `scripts/main.gd`: aparición de enemigos de prueba y conexión de combate.

## Estado visual
Los enemigos y el jugador usan dibujos provisionales mientras los PNG de referencia no estén recortados, limpiados y verificados. No se presenta esta etapa como arte final.

## Validación pendiente
Abrir el proyecto con Godot 4.3, ejecutar Villa Roble, comprobar colisiones, perseguir/atacar, derrotar enemigos, recibir daño y validar el botón táctil en Android. El código se ha integrado en el repositorio, pero no se ha ejecutado en el editor en este entorno.
