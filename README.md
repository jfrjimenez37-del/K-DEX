# KÓDEX — Prototipo de combate (v0.4)

Una sola pelea para probar una sola cosa: **si pelear es divertido**.
Voltrion (tu Kódex) contra Pantorma (Kódex rival). Sin historia, menús, progresión ni tienda.

![Pelea](docs/capturas/01_pelea.png)

- **APK para instalar:** [`apk/kodex-prototipo.apk`](apk/kodex-prototipo.apk)
- **Motor:** Godot 4.7 (el mismo de Orbit Pop), GDScript, pantalla vertical.

## Cómo se juega

- Los Kódex pelean **solos y en tiempo real**: se acercan, golpean, esquivan y sueltan su ataque Especial cuando se llena su barra.
- Tú eres el Cruzante. Tu guantelete tiene una barra de **energía** (0 a 10) que se recarga sola.
- Tienes **3 Glifos en la mano**, de un mazo de 8. Tocas uno, gasta energía y entra el siguiente del mazo.
- El Cruzante rival también lanza Glifos. Antes de cada uno sale un **aviso rojo** para que reacciones.
- Desde el segundo 85 hay **Furia**: todos los golpes duelen más, para que la pelea termine antes de 2 minutos.

| Glifo | Costo | Efecto |
|---|---|---|
| Rayo (×2) | 3 | Daño directo |
| Escudo | 2 | Bloquea todo el daño y los aturdimientos durante 4 s |
| Curar | 3 | Recupera 15% de la vida |
| Acelerar | 2 | Voltrion ataca y se mueve más rápido durante 6 s |
| Aturdir | 4 | Paraliza a Pantorma 3 s y le corta el Especial |
| Contraataque | 3 | Devuelve el próximo golpe o Glifo enemigo |
| Remate | 7 | Daño enorme; doble si el rival está aturdido o con menos de 30% de vida |

## Cambiar el balance

**Todos los números están en un solo archivo: [`balance.gd`](balance.gd).**
Vida, daño, costo y fuerza de cada Glifo, recarga de energía, cada cuánto ataca el rival, la Furia… Cada línea tiene un comentario en español que dice qué hace.

Después de cambiar números hay que volver a generar el APK (ver abajo).

## Poner las imágenes del anime

Voltrion y Pantorma usan los dibujos reales. Los Glifos, el anillo de la arena y la barra de energía siguen el estilo del anime (referencias en `docs/referencias/`). **Los sonidos, la música y el icono son provisionales.**

Colores del anime: los Glifos normales brillan en cian/turquesa; el dorado queda para Voltrion y su vínculo con el Cruzante (por eso el Remate es el único Glifo dorado); la energía es azul como el guantelete de Kai.

| Qué | Estado | Dónde va el definitivo |
|---|---|---|
| Voltrion | **Arte real** (original en `docs/arte_original/`) | `assets/kodex/voltrion.png` |
| Pantorma | **Arte real** (original en `docs/arte_original/`) | `assets/kodex/pantorma.png` |
| Fondo de la arena | Anillo de runas con el estilo del anime; ruinas provisionales | se dibuja en `scripts/main.gd` (`_draw_bg`) |
| Símbolos de los 7 Glifos | Runas con el estilo del anime (diseño propio de cada símbolo) | se dibujan en `scripts/glyph_art.gd` |
| Barra de energía | Con la forma del guantelete de Kai | se dibuja en `scripts/main.gd` (`_draw_hud`) |
| Sonidos y música | Provisionales | `assets/sfx/*.wav` |
| Icono de la app | Provisional | `assets/icon/` |

Para poner un Kódex basta un dibujo con **fondo blanco liso**, de **cuerpo entero** y **mirando a la derecha**. Esta herramienta le quita el fondo, lo recorta y lo deja listo; el juego lo usa solo, sin tocar código:

```
python3 tools/prep_kodex.py docs/arte_original/voltrion.webp voltrion
python3 tools/prep_kodex.py docs/arte_original/pantorma.png pantorma --espejo --blanco 250
```

- `--espejo`: si el dibujo mira a la izquierda.
- `--blanco 250`: si el personaje tiene partes casi blancas (placas, cuernos) que no deben borrarse.

## Qué hay en cada archivo

| Archivo | Para qué sirve |
|---|---|
| `balance.gd` | Todos los números del juego |
| `scripts/combat.gd` | Las reglas de la pelea (sin dibujar nada) |
| `scripts/main.gd` | La pantalla: arena, barras, cartas y efectos |
| `scripts/kodex_view.gd` | Cómo se dibuja cada Kódex |
| `scripts/glyph_art.gd` | Cómo se dibuja cada Glifo |
| `scripts/sfx.gd` | Sonidos |
| `tests/sim.gd` | Simula cientos de peleas para medir el balance |
| `tests/shots.gd` | Juega una pelea sola y guarda capturas |
| `tools/` | Preparar imágenes de Kódex, generar sonidos e icono, y la llave de firma de prueba |

## Balance medido (300 peleas simuladas por estilo de juego)

| Cómo juegas | Ganas | Duración media |
|---|---|---|
| Sin lanzar ningún Glifo | 0% | 47 s |
| Lanzando Glifos al azar | 46% | 83 s |
| Reaccionando a los avisos y guardando el Remate | 99% | 76 s |

Es decir: tus decisiones deciden la pelea. Para repetir la medición:

```
godot --headless --path . --script tests/sim.gd -- 300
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
