# La Novena Campana

Terror móvil en primera persona. Godot 4.5.1, renderer Mobile, offline, ES/EN.

## Abrir y ejecutar
1. Abre `project.godot` con Godot 4.5.1 y pulsa F5.
2. En PC: WASD, Mayús correr, C agacharse, F linterna, E interactuar (y soltar la campana al afinar, desde la noche 4), arrastrar con el ratón a la derecha para mirar, Esc pausa. Al afinar: W y S.
3. Android: Proyecto > Exportar > Android. `tools/firma/pruebas.keystore` (alias `pruebas`, clave `vesperia`) es SOLO para pruebas. Para Google Play crea tu propia clave, no la subas al repo y exporta en AAB.

## Dónde está cada cosa
| Archivo | Qué controla |
|---|---|
| `scripts/g.gd` | Las 9 noches (campanas, regla, niebla), ajustes y guardado |
| `scripts/widow.gd` | La Viuda: estados, tramos por campanada, reglas de justicia |
| `scripts/widow_body.gd` | Su cuerpo: malla, telas, gestos y mirada (sin reglas) |
| `scripts/director.gd` | Tensión y las seis familias de sustos |
| `scripts/world.gd`, `kit.gd` | La ciudad, construida por código |
| `scripts/hud.gd` | Controles táctiles, afinación, menús |
| `scripts/main.gd` | Flujo de la noche, campanadas, muerte y finales |
| `scripts/tx.gd` | Todos los textos en español e inglés |
| `tools/synth.py` | Regenera todos los sonidos |
| `tools/bake_widow.gd` | Extrae esqueleto y animaciones del paquete original a `assets/anim` |
| `tools/noise.py` | Genera `assets/img/noise.png`, el ruido que leen todos los shaders |
| `shaders/` | Tinta, contorno, cielo, mar de nubes, sal y postproceso |

## Pruebas automáticas
    godot --headless --fixed-fps 30 -- --bot --policy=smart --diff=1 --end=tune   # juega las 9 noches
    godot --headless --fixed-fps 30 -- --bot --hunt                              # huida en cada zona
    godot --headless --fixed-fps 30 -- --bot --drop                              # soltar una campana a medias
Políticas: `smart`, `run`, `naive`. Dificultad: 0 a 2. Finales: `tune`, `break`, `rev`.

## Pendiente respecto al plano
- Probar con 10 personas y en un Android de gama media: fps, batería, temperatura y mezcla en altavoz.
- Compra única tras la noche 3 y anuncios recompensados. Ahora las 9 noches están abiertas.
- Analítica: `G.stats` guarda contadores locales, no se envían.
- La luz de luna se calcula en el shader con dos tonos, sin LightmapGI ni sombra de linterna.
- Voces sintetizadas con espeak-ng: sustituibles una a una en `assets/sfx`.

Fuentes tipográficas: Pirata One y Alegreya Sans (licencias en `assets/font`).
