# ELDORIA: Decisiones pendientes y propuestas

| Tema | Estado | Propuesta actual | Notas |
|---|---|---|---|
| Tiempo de reaparición de hierbas silvestres | PENDIENTE | 60 segundos (`HERB_RESPAWN_SECONDS := 60.0` en `scripts/interaction_manager.gd`) | Aplicado en T2 (movido a `interaction_manager.gd` en T4) |
| Jefe de prueba del Bosque Susurrante | PROPUESTA | *Guardián de las Raíces* (`jefe_raiz`, Nv 6, 180 PV, 2 fases, aviso previo de golpe fuerte en arena `(1350, 640)`) | Definido en `scripts/enemies/monsters.json`; cifras provisionales |
| Fichas de monstruos, élite y tabla de botín | PROPUESTA | Nivel, ataque, defensa, debilidades, resistencias, estados y probabilidades provisionales en `scripts/enemies/monsters.json` | Incluye *Slime ancestral* (élite) |
| Elección de clase (NPC y permanencia) | CONFIRMADA | Se elige hablando con un NPC en la plaza (*Maestro de clases*, nombre, lugar y marcador provisionales) y es **permanente** | El nivel requerido (5), habilidades y armas iniciales siguen siendo provisionales |
| Misiones de prueba (etapa 5) | PROPUESTA | *La mascota de Lía* (Lía), *Hierbas para Elara* (Elara), *Gel para la fragua* (Borin), *Patrulla diaria* (Alden, diaria) y *El secreto del anciano* (Tomás, oculta) | Definidas en `scripts/data/quests.json`; cifras y recompensas provisionales |
| Profesiones: recetas, cifras y ubicaciones (etapa 6) | PROPUESTA | 6 profesiones en `scripts/data/professions.json`, estaciones en Villa Roble, vetas de mineral (`(150,440)`, `(360,620)`, `(1480,440)`), herramientas (`hoz`/`pico`), NPC *Instructor de oficios* `(640,295)` | EXP por nivel `nivel * 40`; reaparición 60 s |
| Especializaciones de profesiones | PENDIENTE | Nodos preparados en el árbol visual de cada profesión (`scripts/data/professions.json`) | Sin efecto mecánico aún |
| Mascotas: especies, cifras y obtención (etapa 7) | PROPUESTA | 6 especies en `scripts/data/pets.json`; captura en Slime (≤35% PV), misión (*La mascota de Lía* → Lobo), jefe (*Guardián de las Raíces* → Gólem 50%), huevo (`huevo_dragon` → Dragón pequeño) y eventos (`grant_from_event`) | Cifras y probabilidades provisionales |
| Invocaciones del Invocador | PROPUESTA | Conectar las invocaciones del Invocador con el sistema de mascotas (invocar espíritu temporal usando mascota activa o invocación dedicada) | Sin implementar aún |
| Evolución, alimentación y equipamiento de mascotas | PENDIENTE | No implementados en etapa 7 | Pendiente de definición |
| Habitaciones de la posada | PROPUESTA | El jugador usa la habitación 1 (`posada_habitacion`); las puertas 2 a 4 del pasillo muestran `"Habitación ocupada."` | Definido en `scripts/data/interiors.json` |
