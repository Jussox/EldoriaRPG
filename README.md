# Eldoria RPG

RPG 2D de fantasía original, con cámara top-down y estética pixel art, desarrollado en **Godot 4**.

## Estado del proyecto

Prototipo inicial en desarrollo. El objetivo de plataforma es **Android**, en orientación horizontal y completamente **offline**, con guardado local. El proyecto se puede abrir y continuar desde un PC con Godot 4.3 o superior. La arquitectura se diseñará para permitir una posible expansión multijugador futura, sin implementar servidores ni funciones online en esta etapa.

## Abrir el proyecto

1. Descarga o clona este repositorio en tu computador.
2. Instala Godot 4.3 o superior.
3. Abre Godot y selecciona **Importar**.
4. Selecciona el archivo `project.godot` de esta carpeta.
5. Ejecuta el proyecto con F6/F5 desde el editor.

## Controles del prototipo

- PC: WASD o flechas para moverse; E interactuar; ESPACIO atacar; 1, 2, 3 habilidades. F9 suma 100 EXP (solo en depuración).
- Pantalla táctil: joystick, botones de ataque, E, auto y habilidades.

## Exportación Android

El proyecto está configurado con renderizador Compatibility, resolución base horizontal 960×540 y orientación horizontal. Para generar un APK/AAB desde Godot será necesario instalar y configurar las plantillas de exportación Android y el SDK/JDK compatibles. Los archivos de firma y configuración local de exportación no deben subirse al repositorio.

## Documentación

- [Visión y diseño del juego](docs/GAME_DESIGN.md)
- [Hoja de ruta de desarrollo](docs/ROADMAP.md)
- [Estructura técnica](docs/TECHNICAL_STRUCTURE.md)

Este es un prototipo de base: los gráficos son provisionales y los sistemas grandes se incorporarán y probarán por etapas.
