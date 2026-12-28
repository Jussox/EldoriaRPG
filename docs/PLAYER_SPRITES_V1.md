# Protagonista — sprites v1

Se incorporó el soporte de animación del protagonista con `AnimatedSprite2D`.

## Recurso gráfico

El paquete binario `Eldoria_Player_Sprites_v1.zip` acompaña este cambio. Extrae su contenido en la raíz del proyecto Godot y combina la carpeta `assets/` con la del proyecto.

Rutas requeridas:
- `assets/characters/player/player_frames.tres`
- `assets/characters/player/frames/idle_{down,left,right,up}_{0..3}.png`
- `assets/characters/player/frames/walk_{down,left,right,up}_{0..3}.png`

Cada frame es PNG RGBA de 32×48 px. Se incluyen 4 frames para idle y 4 para caminar en cada dirección.

## Integración

- `scenes/Player.tscn` usa un nodo `AnimatedSprite2D`.
- `scripts/player.gd` selecciona la animación según el movimiento y la dirección.
- Los controles, colisiones, cámara, vida e invulnerabilidad se conservan.

## Importante

La integración requiere copiar primero la carpeta `assets/` del ZIP a la raíz del proyecto. Después, en Godot, usa **Project → Reload Current Project** o cierra y vuelve a abrir el proyecto para que importe los PNG. Esta versión aún debe probarse en el editor de Godot 4.8.
