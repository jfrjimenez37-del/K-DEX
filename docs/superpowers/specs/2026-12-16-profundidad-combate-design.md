# KÓDEX v0.5 — Más profundidad en el combate

Estado: **aprobado por Javier el 16-12-2026 y construido.** Al final hay una sección con lo que cambió al medir el balance.

## Para qué

El prototipo v0.4 ya probó que una pelea es divertida y que jugar con estrategia permite remontar. Javier lo probó en su celular y dijo dos cosas: funciona bien y **es fácil**.

La pregunta de esta versión es otra: **¿sigue siendo divertido en la pelea número diez?** Hoy todas las peleas son iguales: mismo rival, mismo mazo, misma dificultad.

## Metas

1. Que la estrategia empiece antes de la pelea: el jugador arma su mazo.
2. Que el mazo que sirve contra un rival no sirva igual contra el otro.
3. Que haya un nivel que le cueste a quien ya juega bien.

## Lo que NO entra

- Progresión, desbloqueos, premios, torneo, tienda, historia.
- Otro Kódex para el jugador: sigue siendo solo Voltrion.
- Pulido de arte y sonido (animaciones, música real, fondo, icono).

## Lo que sería un fracaso aunque funcione

- Que la dificultad alta solo suba números hasta que ya no se pueda remontar. Remontar jugando bien es lo que a Javier le gustó.
- Que haya un mazo que gane siempre, sin importar el rival.
- Que algún número quede fuera de `balance.gd`.

## Qué cambia

### 1. Armar el mazo

- Hay 12 Glifos. El jugador elige **8 cartas**.
- Puede repetir un Glifo **hasta 2 veces**. El Remate solo 1.
- El mazo se guarda en el celular y se recuerda la próxima vez.
- El mazo inicial es el de v0.4 (Rayo ×2, Escudo, Curar, Acelerar, Aturdir, Contraataque, Remate).
- En la pelea todo sigue igual: 3 en la mano, la usada va al fondo del mazo, el Remate nunca sale en la primera mano.

### 2. Cinco Glifos nuevos (propuesta de Claude; nombres y efectos a confirmar)

| Glifo | Costo | Efecto | Para qué sirve |
|---|---|---|---|
| Drenar | 4 | 30 de daño y Voltrion se cura lo mismo | Aguantar sin dejar de pegar |
| Sobrecarga | 3 | Llena la barra de Especial de Voltrion | Mazos de ataque |
| Debilitar | 3 | Durante 6 s el rival hace la mitad de daño (golpes y Glifos) | Defensa larga, distinta al Escudo |
| Quebrar | 2 | Le quita al rival su Escudo y su Acelerar, y durante 6 s no puede curarse ni protegerse | Contra rivales que se curan |
| Canalizar | 1 | Durante 6 s la energía se recarga al doble | Mazos de Glifos caros |

Los siete Glifos de v0.4 no cambian. Los costos y fuerzas de los nuevos son un punto de partida: se ajustan con la simulación.

Arte: cada Glifo nuevo lleva su runa con el mismo estilo del anillo del anime y brilla en cian/turquesa. El dorado sigue reservado para el Remate.

### 3. Segundo rival

Un Kódex que pelea al revés que Pantorma:

| | Pantorma (ya existe) | Rival nuevo |
|---|---|---|
| Estilo | Rápida, esquiva, pega seguido | Lento, resistente, pega poco pero fuerte |
| Vida | 1000 | 1500 |
| Golpe | 21–29 cada 0.9–1.3 s | 45–60 cada 1.8–2.4 s |
| Esquiva | 20 % | 0 % |
| Especial | 125, carga 0.9 s | 180, carga 1.4 s (más fácil de cortar con Aturdir) |
| Su Cruzante | Rayo, Aturdir, Remate | Escudo y Curar seguido |

Contra Pantorma sirven Escudo y Contraataque. Contra el nuevo hacen falta Quebrar, Aturdir y daño sostenido.

**Pendiente de Javier:** qué Kódex del anime es (nombre, nombre de su Especial) y su dibujo de cuerpo entero con fondo blanco. Mientras llega, se usa una silueta provisional y el nombre "Rival 2".

### 4. Tres dificultades

Se elige antes de cada pelea. Cambia tres cosas del rival: cuánto daño hace, cada cuánto lanza Glifos su Cruzante y cuánto dura el aviso rojo.

| Nivel | Cómo es | Meta medida (bot que juega bien, mazo inicial) |
|---|---|---|
| Fácil | La pelea de v0.4, sin cambios | gana ~95 % |
| Normal | Rival algo más fuerte, avisos algo más cortos | gana ~70 % |
| Difícil | Rival fuerte, Cruzante rápido, avisos cortos | gana ~40 % |

La Furia y el tope de 2 minutos no cambian.

### 5. Pantallas

Portada → **Preparar pelea** → Pelea → Resultado.

```
┌──────────────────────────────┐
│       PREPARAR PELEA         │
│                              │
│  RIVAL                       │
│  ┌──────────┐ ┌──────────┐   │
│  │ PANTORMA │ │ RIVAL 2  │   │
│  │  rápida  │ │resistente│   │
│  └──────────┘ └──────────┘   │
│                              │
│  DIFICULTAD                  │
│  [ FÁCIL ][ NORMAL ][DIFÍCIL]│
│                              │
│  TU MAZO (8)                 │
│  ◯ ◯ ◯ ◯ ◯ ◯ ◯ ◯             │
│        [ CAMBIAR MAZO ]      │
│                              │
│        [  ¡PELEAR!  ]        │
└──────────────────────────────┘
```

```
┌──────────────────────────────┐
│  TU MAZO  8/8   costo medio 3│
│  ◯ ◯ ◯ ◯ ◯ ◯ ◯ ◯  (toca para │
│                     quitar)  │
│  GLIFOS (toca para añadir)   │
│  ┌──────┐ ┌──────┐ ┌──────┐  │
│  │ RAYO │ │ESCUDO│ │CURAR │  │
│  │ 3  x2│ │ 2  x1│ │ 3  x1│  │
│  └──────┘ └──────┘ └──────┘  │
│   ... 12 Glifos en 4 filas   │
│                              │
│  Efecto del Glifo tocado     │
│          [  LISTO  ]         │
└──────────────────────────────┘
```

En el resultado hay dos botones: **OTRA VEZ** (mismo rival, nivel y mazo) y **CAMBIAR** (vuelve a Preparar pelea).

## Cómo se construye

Se consideraron tres formas:

1. **Ampliar lo que hay (elegida).** `balance.gd` gana los Glifos nuevos, una lista de rivales y la tabla de dificultad. El motor de la pelea recibe rival, nivel y mazo al empezar. Las pantallas nuevas van en un archivo aparte, dibujadas igual que el resto. Es lo más corto y mantiene el mismo estilo visual.
2. Rehacer los menús con los controles de interfaz de Godot. Más estándar, pero se verían distintos al resto y es más trabajo para el mismo resultado.
3. Meter todo en `main.gd`. Ya tiene más de mil líneas; quedaría difícil de mantener.

Detalles a cargo de quien construye:

- `balance.gd`: `GLIFOS` con 12 entradas, `MAZO_INICIAL`, `MAZO_REGLAS` (tamaño, copias máximas), `RIVALES` (cada uno con sus números de Kódex y de Cruzante) y `DIFICULTAD` (multiplicadores por nivel).
- `scripts/combat.gd`: recibe `{rival, dificultad, mazo}`; efectos nuevos (debilitado, quebrado, canalizar, drenar, sobrecarga).
- Pantallas nuevas en un archivo propio; `main.gd` solo cambia de fase.
- `scripts/glyph_art.gd`: cinco runas nuevas.
- `scripts/kodex_view.gd`: silueta provisional para el rival nuevo.
- Guardado del mazo, rival y nivel elegidos en `user://`.
- `tests/sim.gd`: mide cada rival en cada nivel; el bot aprende a usar los Glifos nuevos.

## Cómo se comprueba

- Simulación: cada rival × cada nivel cerca de las metas de la tabla.
- Ningún mazo razonable gana más de ~90 % en Difícil contra los dos rivales.
- Sin lanzar Glifos se sigue perdiendo siempre.
- Capturas de las pantallas nuevas y de una pelea contra el rival nuevo.
- APK firmado, versión 0.5.0.

## Lo que cambió al construirlo y medir el balance

La propuesta de arriba es la que se aprobó. Al simular peleas hubo que cambiar cuatro cosas; todas son números o reglas de `balance.gd` y se pueden deshacer ahí.

1. **Escudo y Contraataque también son de una sola copia**, como el Remate. Con 2 Escudos y 2 Contraataques un mismo mazo ganaba el 100 % de las peleas en Difícil contra los dos rivales.
2. **El Cruzante del rival 2 usa Quebrar contra ti**, además de Escudo y Curar. Mientras dura (4,5 s) no puedes lanzar Escudo, Curar ni Contraataque; las cartas se apagan y dicen "ESTÁS QUEBRADO". Sin esto, el mismo mazo defensivo servía igual contra los dos rivales, que era justo lo que esta versión quería evitar.
3. **Números del rival 2:** vida 1400 (no 1500), golpe 30–41 (no 45–60), Especial 150 (no 180), Curar 10 %. Con los números propuestos hacía más daño por segundo que Pantorma y el mazo inicial perdía la mitad de las peleas en Fácil.
4. **Glifos nuevos:** Drenar cuesta 3 (no 4) y Canalizar recarga x1,75 (no x2).

También cambió la herramienta de medir: el bot que "juega bien" ahora tarda entre 0,3 y 0,7 s en reaccionar a un aviso, como una persona. Antes reaccionaba al instante y los avisos más cortos no le afectaban.

Queda pendiente: casi todos los mazos que funcionan en Normal y Difícil llevan Escudo y Contraataque. Son las dos cartas más fuertes del juego y eso reduce las decisiones reales del mazo a las otras cinco cartas.
