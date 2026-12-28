# Eldoria — Hoja de ruta

La hoja de ruta es orientativa. Cada etapa debe terminar con una versión ejecutable y probada antes de avanzar.

## Etapa 0 — Preparación
- [x] Crear repositorio independiente.
- [x] Documentar visión inicial y hoja de ruta.
- [ ] Incorporar el proyecto Godot 4 al repositorio.
- [ ] Confirmar versión de Godot y configuración de exportación Android.
- [ ] Definir convenciones de nombres y estructura de carpetas.

## Etapa 1 — Prototipo jugable
- [x] Escena principal y mapa de prueba.
- [x] Personaje provisional y movimiento.
- [x] Cámara y límites del escenario.
- [x] Controles táctiles para Android.
- [x] Colisiones e interacción básica.
- [ ] Prueba en dispositivo o emulador Android.

**Pendiente de validación:** ejecutar el proyecto en Godot y comprobar movimiento, colisiones, cámara y controles táctiles en pantalla real.

## Etapa 2 — Villa Roble
- [x] Construir el primer mapa de aldea provisional.
- [x] Añadir seis NPC provisionales con nombre, oficio y diálogo.
- [x] Diálogos e interacciones básicas por proximidad.
- [ ] Entradas a edificios y transiciones entre zonas.
- [ ] Minimapa dinámico y mapa general.

**Pendiente de validación:** probar las posiciones, el alcance de interacción y la visualización de los NPC en Godot. La misión de Alden también requiere prueba de principio a fin.

## Etapa 3 — Personaje e interfaz
- [ ] Datos del personaje y estadísticas.
- [ ] Inventario.
- [ ] Equipo y apariencia visual.
- [ ] Menús adaptados a pantalla táctil.
- [ ] Guardado y carga local.

## Etapa 4 — Combate
- [x] Implementación inicial de selección del enemigo cercano y ataque básico.
- [x] Vida, daño, derrota y recompensas básicas de enemigos.
- [x] IA inicial de monstruos: detección, persecución y ataque por proximidad.
- [ ] Ataque automático opcional.
- [ ] Primeras habilidades y pociones.
- [ ] Sistema de muerte, reaparición y recuperación.

**Pendiente de validación:** el código de combate se incorporó al repositorio, pero aún debe ejecutarse en Godot 4 y probarse en teclado y pantalla táctil. Los gráficos de jugador y enemigos siguen siendo provisionales.

## Etapa 5 — Progresión
- [ ] Experiencia y niveles.
- [ ] Atributos.
- [ ] Clases y requisitos de desbloqueo.
- [ ] Árboles de habilidades.
- [ ] Botín y rarezas.

## Etapa 6 — Misiones y mundo vivo
- [x] Primera misión principal prototipo: «Ecos en el Bosque» (encargo de Alden, tres pistas y recompensa provisional).
- [ ] NPC con rutinas.
- [ ] Ciclo día/noche.
- [ ] Reputación y amistad.
- [ ] Logros y títulos.

## Etapa 7 — Sistemas adicionales
- [ ] Profesiones y fabricación.
- [ ] Mascotas de combate.
- [ ] Tiendas, banco y economía.
- [ ] Viviendas y decoración.

## Etapa 8 — Expansión del mundo
- [ ] Praderas de Lúmina.
- [ ] Bosque Susurrante.
- [ ] Lago Cristalino.
- [ ] Cueva de las Raíces.
- [ ] Bosque Corrompido.
- [ ] Nuevos reinos, mazmorras y jefes.

## Etapa 9 — Pulido y publicación de prueba
- [ ] Optimización Android.
- [ ] Pruebas de rendimiento y usabilidad.
- [ ] Corrección de errores.
- [ ] Exportación e instalación de APK de prueba.

## Criterio para avanzar

No se marca una etapa como terminada solo porque el código exista: debe ejecutarse, probarse y funcionar de forma consistente. Las ideas aún no implementadas permanecen documentadas como propuestas.
