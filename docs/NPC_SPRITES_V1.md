# NPC sprites de Villa Roble — v1

Este paquete separa los sprites de la lámina original de NPC de Villa Roble en seis atlas PNG RGBA y un recurso SpriteFrames para Godot 4.

## Personajes
- mira: Posadera
- alden: Alcalde
- borin: Herrero
- elara: Herbolaria
- tomas: Anciano
- lia: Habitante

Los roles e identificadores se conservan desde `main.gd`; el arte de la lámina se utiliza sin cambiar la lógica de los personajes.

## Contenido
- `assets/characters/npcs/npc_frames.tres`
- Seis atlas PNG: `mira.png`, `alden.png`, `borin.png`, `elara.png`, `tomas.png`, `lia.png`
- Cada atlas contiene 4 frames por dirección para idle y caminar, en cuatro direcciones.
- Frames de 32×48 píxeles con transparencia.

## Instalación
Extrae el ZIP `Eldoria_NPC_Sprites_v1.zip` en la raíz del proyecto, junto a `project.godot`, y combina la carpeta `assets`.

Actualiza también `scripts/npc.gd` y `scenes/NPC.tscn` desde el repositorio para usar el nodo AnimatedSprite2D y el recurso compartido.

## Nota de extracción
La lámina original es una hoja de referencia rasterizada, no un archivo fuente de sprites. Los recortes se han separado de sus paneles y convertido a PNG transparente de 32×48. Las poses de la lámina se repiten en idle y caminar, ya que no existe una secuencia de movimiento claramente distinta para cada acción en la referencia. Esta primera integración debe revisarse visualmente en Godot 4.8 antes de considerarse definitiva.
