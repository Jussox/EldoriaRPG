# ELDORIA: Decisiones pendientes y propuestas

| Tema | Estado | Propuesta actual | Notas |
|---|---|---|---|
| Tiempo de reaparición de hierbas silvestres | PENDIENTE | 60 segundos (`HERB_RESPAWN_SECONDS := 60.0` en `scripts/interaction_manager.gd`) | Aplicado en T2 (movido a `interaction_manager.gd` en T4) |
| Jefe de prueba del Bosque Susurrante | PROPUESTA | *Guardián de las Raíces* (`jefe_raiz`, Nv 6, 180 PV, 2 fases, aviso previo de golpe fuerte en arena `(1350, 640)`) | Definido en `scripts/enemies/monsters.json`; cifras provisionales |
| Fichas de monstruos, élite y tabla de botín | PROPUESTA | Nivel, ataque, defensa, debilidades, resistencias, estados y probabilidades provisionales en `scripts/enemies/monsters.json` | Incluye *Slime ancestral* (élite) |
| Elección de clase (NPC y permanencia) | CONFIRMADA | Se elige hablando con un NPC en la plaza (*Maestro de clases*, nombre, lugar y marcador provisionales) y es **permanente** | El nivel requerido (5), habilidades y armas iniciales siguen siendo provisionales |
| Misiones de prueba (etapa 5) | PROPUESTA | *La mascota de Lía* (Lía), *Hierbas para Elara* (Elara), *Gel para la fragua* (Borin), *Patrulla diaria* (Alden, diaria) y *El secreto del anciano* (Tomás, oculta) | Definidas en `scripts/data/quests.json`; cifras y recompensas provisionales |
