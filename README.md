# KÓDEX — Prototipo de combate (v0.5)

La v0.4 probó que **una pelea es divertida**. Esta versión prueba otra cosa: **si sigue siendo divertido en la pelea número diez.** Para eso ahora armas tu mazo, eliges entre dos rivales y eliges la dificultad. Sigue sin haber historia, progresión ni tienda.

| Preparar pelea | Tu mazo | Pelea |
|---|---|---|
| ![Preparar](docs/capturas/05_preparar.png) | ![Mazo](docs/capturas/06_mazo.png) | ![Pelea](docs/capturas/01_pelea.png) |

- **APK para instalar:** [`apk/kodex-prototipo.apk`](apk/kodex-prototipo.apk)
- **Motor:** Godot 4.7 (el mismo de Orbit Pop), GDScript, pantalla vertical.

## Cómo se juega

- Los Kódex pelean **solos y en tiempo real**: se acercan, golpean, esquivan y sueltan su ataque Especial cuando se llena su barra.
- Tú eres el Cruzante. Tu guantelete tiene una barra de **energía** (0 a 10) que se recarga sola.
- Tienes **3 Glifos en la mano**, de un mazo de 8. Tocas uno, gasta energía y entra el siguiente del mazo.
- El Cruzante rival también lanza Glifos. Antes de cada uno sale un **aviso rojo** para que reacciones.
- Desde el segundo 85 hay **Furia**: todos los golpes duelen más, para que la pelea termine antes de 2 minutos.

### Antes de pelear

En **Preparar pelea** eliges rival, dificultad y mazo. Lo que elijas se guarda en el celular.

**Tu mazo:** 8 cartas elegidas entre 12 Glifos. Puedes repetir un Glifo hasta 2 veces. El Remate, el Escudo y el Contraataque, solo una.

| Glifo | Costo | Efecto |
|---|---|---|
| Rayo | 3 | 45 de daño directo |
| Escudo | 2 | Bloquea todo el daño y los aturdimientos durante 4 s |
| Curar | 3 | Recupera 15 % de la vida |
| Acelerar | 2 | Voltrion ataca y se mueve más rápido durante 6 s |
| Aturdir | 4 | Paraliza al rival 3 s y le corta el Especial |
| Contraataque | 3 | Devuelve más fuerte el próximo golpe o Glifo enemigo |
| **Drenar** (nuevo) | 3 | 30 de daño y Voltrion se cura lo mismo |
| **Sobrecarga** (nuevo) | 3 | Llena la barra de Especial de Voltrion |
| **Debilitar** (nuevo) | 3 | Durante 6 s el rival hace la mitad de daño |
| **Quebrar** (nuevo) | 2 | Quita al rival su Escudo y su Acelerar; durante 6 s no puede curarse ni protegerse |
| **Canalizar** (nuevo) | 1 | Durante 6 s tu energía se recarga x1,75 |
| Remate | 7 | 120 de daño; doble si el rival está aturdido o con menos de 30 % de vida |

**Rivales:**

| | Pantorma | Rival 2 (nombre y dibujo provisionales) |
|---|---|---|
| Estilo | Rápida y esquiva, pega seguido | Resistente, pega poco pero fuerte |
| Vida | 1000 | 1400 |
| Su Cruzante | Ataca: Rayo, Aturdir, Remate | Lo protege con Escudo y Curar, y **te quiebra**: unos segundos sin poder usar Escudo, Curar ni Contraataque |

**Dificultad:** Fácil es la pelea de la v0.4, sin cambios. En Normal y Difícil el rival pega más, su Cruzante lanza Glifos más seguido y el aviso rojo dura menos.

## Cambiar el balance

**Todos los números están en un solo archivo: [`balance.gd`](balance.gd).**
Vida, daño, costo y fuerza de cada Glifo, reglas del mazo, los dos rivales, los tres niveles de dificultad, la Furia… Cada línea tiene un comentario en español que dice qué hace.

Después de cambiar números hay que volver a generar el APK (ver abajo).

## Estado del arte

Voltrion y Pantorma usan los dibujos reales. Los Glifos, el anillo de la arena y la barra de energía siguen el estilo del anime (referencias en `docs/referencias/`). **El Rival 2, los sonidos, la música y el icono son provisionales.**

Colores del anime: los Glifos normales brillan en cian/turquesa; el dorado queda para Voltrion y su vínculo con el Cruzante (por eso el Remate es el único Glifo dorado); la energía es azul como el guantelete de Kai.

| Qué | Estado | Dónde va el definitivo |
|---|---|---|
| Voltrion | **Arte real** (original en `docs/arte_original/`) | `assets/kodex/voltrion.png` |
| Pantorma | **Arte real** (original en `docs/arte_original/`) | `assets/kodex/pantorma.png` |
| Rival 2 | **Provisional**: figura hecha por código, nombre "Rival 2" | `assets/kodex/rival2.png` y su nombre en `balance.gd` |
| Símbolos de los 12 Glifos | Runas con el estilo del anime (diseño propio de cada símbolo) | se dibujan en `scripts/glyph_art.gd` |
| Fondo de la arena | Anillo de runas con el estilo del anime; ruinas provisionales | se dibuja en `scripts/main.gd` (`_draw_bg`) |
| Barra de energía | Con la forma del guantelete de Kai | se dibuja en `scripts/main.gd` (`_draw_hud`) |
| Sonidos y música | Provisionales | `assets/sfx/*.wav` |
| Icono de la app | Provisional | `assets/icon/` |

Para poner un Kódex basta un dibujo con **fondo blanco liso**, de **cuerpo entero** y **mirando a la derecha**. Esta herramienta le quita el fondo, lo recorta y lo deja listo; el juego lo usa solo, sin tocar código:

```
python3 tools/prep_kodex.py docs/arte_original/voltrion.webp voltrion
python3 tools/prep_kodex.py docs/arte_original/pantorma.png pantorma --espejo --blanco 250
python3 tools/prep_kodex.py <dibujo del rival 2> rival2
```

- `--espejo`: si el dibujo mira a la izquierda.
- `--blanco 250`: si el personaje tiene partes casi blancas (placas, cuernos) que no deben borrarse.

## Qué hay en cada archivo

| Archivo | Para qué sirve |
|---|---|
| `balance.gd` | Todos los números del juego |
| `scripts/combat.gd` | Las reglas de la pelea (sin dibujar nada) |
| `scripts/main.gd` | La pantalla de la pelea: arena, barras, cartas y efectos |
| `scripts/prep_screen.gd` | Las pantallas "Preparar pelea" y "Tu mazo" |
| `scripts/ajustes.gd` | Reglas del mazo y guardado de lo que eliges |
| `scripts/kodex_view.gd` | Cómo se dibuja cada Kódex |
| `scripts/glyph_art.gd` | Cómo se dibuja cada Glifo |
| `scripts/sfx.gd` | Sonidos |
| `tests/reglas.gd` | Comprueba las reglas (Glifos, mazo, guardado, dificultad) |
| `tests/sim.gd` | Simula cientos de peleas para medir el balance |
| `tests/shots.gd` | Recorre el juego entero con toques reales y guarda capturas |
| `tools/` | Preparar imágenes de Kódex, generar sonidos e icono, y la llave de firma de prueba |
| `docs/superpowers/` | El diseño de esta versión y el plan con el que se construyó |

## Balance medido (200 peleas simuladas por casilla)

Porcentaje de victorias de un bot que **juega bien** (reacciona a los avisos en 0,3–0,7 s, como una persona, y guarda el Remate).

Con el mazo inicial:

| Rival | Fácil | Normal | Difícil |
|---|---|---|---|
| Pantorma | 99 % | 80 % | 36 % |
| Rival 2 | 98 % | 64 % | 40 % |

Sin lanzar ningún Glifo se pierde siempre, en todos los niveles. Lanzándolos al azar se gana 42 % contra Pantorma en Fácil y casi nunca de Normal en adelante.

Con otros mazos (jugando bien):

| Mazo | Pantorma F / N / D | Rival 2 F / N / D |
|---|---|---|
| Inicial | 100 / 80 / 36 | 98 / 64 / 40 |
| Muralla (Escudo, Contraataque, Curar ×2, Debilitar ×2, Drenar, Remate) | 100 / 96 / 73 | 100 / 88 / 67 |
| Mixto (Rayo, Drenar, Sobrecarga, Canalizar, Escudo, Contraataque, Aturdir, Remate) | 100 / 86 / 67 | 98 / 75 / 44 |
| Rompedor (Quebrar ×2, Aturdir, Debilitar, Drenar, Escudo, Contraataque, Remate) | 98 / 72 / 42 | 96 / 58 / 32 |
| Asalto (sin Contraataque) | 76 / 4 / 0 | 54 / 6 / 0 |
| Sin Escudo ni Contraataque | 72 / 0 / 0 | 72 / 1 / 0 |

Qué dicen estos números:

- El mazo cambia el resultado: en Difícil, un buen mazo gana el doble que el inicial.
- Ningún mazo gana siempre en Difícil.
- **Punto flojo:** de Normal en adelante casi no se puede ganar sin Escudo y Contraataque. Son las dos cartas más fuertes y en la práctica van en todos los mazos.
- Las peleas en Difícil que se pierden duran menos de un minuto.

El bot no es una persona: sirve para comparar, no para saber si es divertido. Para repetir la medición:

```
godot --headless --path . --script tests/sim.gd -- 200
godot --headless --path . --script tests/reglas.gd
```

## Volver a generar el APK

Hace falta Godot 4.7 con sus plantillas de exportación, Java 17 o más nuevo y las herramientas de Android (`apksigner`).

```
godot --headless --path . --import
godot --headless --path . --export-debug "Android APK (prueba)" build/kodex-prototipo.apk
```

El APK va firmado con una llave **solo de pruebas** (`tools/debug.keystore`, contraseña `android`). Sirve para instalarlo en tu celular; no sirve para publicar en Google Play.

## Créditos de terceros

Fuentes con licencia abierta OFL: Bangers y Rajdhani (licencias en `assets/fonts/`).
