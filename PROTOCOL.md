# 📡 Protocolo Bluetooth - Monster Zone (MT2000)

Este documento detalla la ingeniería inversa del protocolo Bluetooth Low Energy (BLE) utilizado por las bocinas **Monster Zone** (Modelo MT2000). La comunicación se realiza a través de servicios GATT personalizados.

## 📋 Resumen de Servicios

La bocina expone varios servicios personalizados. En el código se hace referencia a ellos por su identificador corto (D0, D1, etc.).

| Servicio | Descripción | Funcionalidad Principal |
| :--- | :--- | :--- |
| **D0** | Sistema | Control de energía (Power/Standby), Modos (BT/AUX/FM), Sintonización FM. |
| **D1** | Volumen | Control de volumen (0-32). |
| **D2** | Ecualizador | Selección de presets de EQ. |
| **D3** | Luces (RGB) | Control de color, brillo y modos de iluminación LED. |
| **D5** | Reloj | Sincronización de hora y fecha. |
| **D6** | Alarmas | Configuración de alarmas duales. |

---

## 🛠 Detalle de Comandos

### 1. Servicio D0: Sistema y Control
**Propósito:** Control general del dispositivo y Radio FM.

#### 📤 Escritura (Comandos)
Formato general: `[Comando, Param1, Param2]` (3 bytes). La sintonía FM usa 4 bytes.

| Acción | Bytes (Hex) | Notas |
| :--- | :--- | :--- |
| **Power Toggle** | `80 FA EA` | Enciende o apaga el dispositivo. |
| **Standby** | `80 AE BF` | Pone el dispositivo en bajo consumo. |
| **Modo Bluetooth** | `81 FB BE` | Cambia la fuente a Bluetooth. |
| **Modo AUX** | `82 FC EC` | Cambia la fuente a Entrada Auxiliar. |
| **Modo Radio FM** | `84 03 6B` | Cambia la fuente a Radio FM (equivale a sintonizar 87.5 MHz). |
| **Sintonizar FM** | `84 [Rango] [Freq] 00` | `Rango`: `03` (87.5–102.3 MHz) o `04` (102.4–108.0 MHz). Ver cálculo abajo. |
| **Mostrar fuente** | `83 00 00` | Muestra la fuente actual en la pantalla de la bocina. No cambia nada ni notifica. |
| **Ir a Radio FM** | `85 00 00` | Cambia siempre a Radio FM (no recorre los modos) y pone el EQ en Flat. |

El MT2000 solo tiene tres fuentes: Bluetooth, AUX y Radio FM.

#### 📥 Notificaciones (Lectura)
El dispositivo notifica cambios de estado en este servicio.

*   **Standby:** `80 AE BF 0A` (Dispositivo entró en reposo).
*   **Power On:** `80 FA EA 0A` (Dispositivo encendido).
*   **Cambio FM:** `84 [Rango] [Freq] 0A` (Frecuencia cambiada manualmente).

**🧮 Cálculo de Frecuencia FM:**
El rango de 87.5–108.0 MHz (pasos de 0.1 MHz) no cabe en un solo byte, así que se divide en dos rangos:

| Rango | Frecuencias | Byte `Freq` | Valores |
| :--- | :--- | :--- | :--- |
| `03` (bajo) | 87.5 – 102.3 MHz | `(MHz − 87.5) / 0.1 + 0x6B` | `0x6B` – `0xFF` |
| `04` (alto) | 102.4 – 108.0 MHz | `(MHz − 102.4) / 0.1` | `0x00` – `0x38` |

*   Ejemplos: 87.5 → `84 03 6B 00`, 102.3 → `84 03 FF 00`, 102.4 → `84 04 00 00`, 108.0 → `84 04 38 00`.
*   Las notificaciones usan los mismos rangos con `0A` como último byte. Implementación: `BleUuids.createFmTuneCommand` / `parseFmNotification` (`lib/services/ble_uuids.dart`).

---

### 2. Servicio D1: Volumen
**Propósito:** Controlar el nivel de audio.

#### 📤 Escritura
Formato: `[Nivel, 0x00, Transición]` (3 bytes)

*   **Nivel:** `0x00` (0) a `0x20` (32).
*   **Tercer byte:** sin efecto audible. Con `14 00 FF` el volumen sube de golpe, igual que con `14 00 00`. La app lo envía en `00`.

#### 📥 Lectura y notificaciones (handle `0x002F`)
Formato: `[Nivel, 0x00, 0x00]`. La lectura al conectar devuelve el volumen real, y la bocina notifica cada cambio, también desde la perilla física.

---

### 3. Servicio D2: Ecualizador
**Propósito:** Seleccionar perfiles de audio predefinidos.

#### 📤 Escritura
Formato: `[Preset, 00, 00, 00, 00, 00, Tono]` (7 bytes)

> ⚠️ **Nunca enviar `Tono = 00`.** Hace que la bocina emita un pitido agudo muy fuerte. La app reenvía el último tono que informó la bocina, o `77` (neutro) si no tiene uno.

| Preset ID | Nombre |
| :--- | :--- |
| `00` | Flat |
| `01` | Jazz |
| `02` | Rock |
| `03` | Pop |
| `04` | Classic |
| `05` | Default |

#### 📥 Lectura y notificaciones (handle `0x0037`)
Formato: `[Preset, 00, 00, 00, 00, 00, Tono]`.

**Byte de Tono:** `(Treble + 7) << 4 | (Bass + 7)`. Cada ajuste va de −6 a +6, o sea cada nibble de `1` a `D`, con `7` = 0. Ejemplos verificados: `97` → pantalla "t 02", `79` → "b 02", `57` → "t- 02". `D7` sube los agudos.

*   **En la bocina:** pulsación larga del botón preset y luego la perilla. Cada pulsación larga alterna entre bass ("b") y treble ("t"), empezando por bass. El modo se cierra solo al dejar de girar.
*   La bocina avisa cada paso hecho con la perilla.
*   **Una escritura desde la app aplica el tono, pero no genera aviso ni cambia el valor que devuelve la lectura.** Al reconectar, la lectura puede devolver el último valor puesto con la perilla y no el que suena. La perilla sí parte del valor escrito por la app. La app guarda el último tono que escribió y lo que informaba la bocina en ese momento (`MonsterZoneController.resolveEqTone`).
*   Si una escritura cambia los dos ajustes a la vez, la pantalla muestra solo uno, sin un patrón claro ("t" o "b"). Los dos valores se aplican igual.

*   La lectura al conectar devuelve el preset real.
*   La bocina notifica cada cambio, también desde sus botones.
*   Al cambiar de fuente, la bocina vuelve a Flat y lo notifica (`00 …`).

---

### 4. Servicio D3: Luces RGB
**Propósito:** Controlar los LEDs frontales.

#### 📤 Escritura y 📥 notificaciones (escritura `0x003C`, lectura y avisos `0x003F`)
Formato (7 bytes, igual al escribir y al recibir avisos): `[W, R, G, B, 02, Preset, Brillo]`

*   **W, R, G, B:** color en escala `0-100` (no 0-255).
*   **Preset:** el número que la bocina muestra como "C-n". Según el manual: `01` Arcoíris (ciclo), `02` Rojo, `03` Azul, `04` Verde, `05` Morado, `06` Amarillo, `07` Turquesa, `08` Blanco (1–3 verificados por captura). Después de C-8 el botón LIGHT apaga las luces. `09` = color libre (el que usa la app para colores personalizados).
*   **La lectura (`0x003F`) usa el mismo formato**, pero, igual que el EQ, solo cambia con los botones de la bocina. Ejemplo: la app puso C-2 (rojo) y al reconectar la lectura seguía en C-3 (azul). La app guarda lo que escribió y lo que informaba la bocina (`resolveDeviceState`).
*   Colores que informa la bocina por preset: C-4 `00 00 64 00`, C-5 `00 64 00 64` (R+B), C-6 `00 64 64 00`, C-7 `00 00 64 64` (G+B), C-8 `64 64 64 64`.
*   **Brillo:** `0-100`. La app aplica el brillo de un color libre escalando R/G/B y deja este byte en `64`. Ejemplo: rojo al 49 % = `00 31 00 00 02 09 64`.
*   **Apagadas:** `00 00 00 00 00 00 00`.
*   La bocina avisa cada cambio hecho con sus botones, por ejemplo C-1 → C-2 → C-3: `00 64 00 00 02 01 64`, `00 64 00 00 02 02 64`, `00 00 00 64 02 03 64`. Las escrituras de la app no generan aviso.

---

### 5. Servicio D5: Reloj
**Propósito:** Sincronizar la hora del dispositivo.

#### 📤 Escritura
Formato: `[Año, Mes/DíaSem, Día, Hora, Minuto, Segundo]` (6 bytes)

1.  **Año:** `Año Actual - 2000` (Ej: 2026 -> `26` -> `0x1A`).
2.  **Mes/DíaSem:** `(DíaSemanaISO << 4) | Mes`.
    *   *Nota:* DíaSemanaISO: 1=Lunes ... 7=Domingo.
3.  **Día:** Día del mes (1-31).
4.  **Hora:** Formato 24 horas (`0-23`) en los bits 0-6. **Bit 7 = formato de la pantalla:** `1` = 24 h, `0` = 12 h. Ejemplo verificado: `14` → "8:45", `94` → "20:45".
    *   La bocina no informa el formato, así que cada escritura del reloj lo impone. La app lo guarda como ajuste ("24-hour display" en Alarms).
5.  **Minuto:** `0-59`.
6.  **Segundo:** `0-59`.

---

### 6. Servicio D6: Alarmas
**Propósito:** Configurar las dos alarmas disponibles.
**Nota:** Se deben enviar **ambas** alarmas en un solo comando de 6 bytes.

#### 📤 Escritura
Formato: `[Byte0, Hora2, Min2, Hora1, Min1, Byte5]`

*   **Byte 0 (Flags y Fuentes):**
    *   Bit 7: Alarma 1 Habilitada.
    *   Bits 6-4: Fuente Alarma 1 (FM, USB, etc.).
    *   Bit 3: Alarma 2 Habilitada.
    *   Bits 2-0: Fuente Alarma 2.

*   **Hora 1 / Hora 2:**
    *   Formato 24 horas (`0-23`), igual que el Reloj (D5). Sin bit de PM.
    *   *Nota:* con formato 12h + bit 7 como PM, la bocina acepta la escritura pero la alarma nunca suena.

**Ejemplo verificado en la bocina:** `80 16 1E 11 27 00` = Alarma 1 activa, fuente Sound1, 17:39, Once; Alarma 2 vacía (22:30, desactivada).

#### 📥 Lectura
La **lectura** de `0x004F` devuelve siempre `00 05 00 00 00 00`. En cambio, sus **avisos** sí traen las alarmas reales: la bocina los envía al configurar alarmas **con sus botones** (CLOCK + POWER), con el mismo formato de 6 bytes que la escritura y los dos slots. Ejemplo verificado: `19 15 25 15 22 30` = slot 1 21:34 Once FM desactivada (ya había sonado), slot 2 21:37 todos los días FM activa. No envía aviso cuando la app escribe ni cuando una alarma Once se desactiva sola al sonar. La app aplica estos avisos (`Alarm.fromBytes`). Lo mismo pasa con la de lectura del Reloj (`0x0047`), que devuelve `05 00 00 00 00 00`.

*   **Byte 5 (Repetición):**
    *   Bits 7-6: Repetición Alarma 1: `0` Once, `1` Lunes–Viernes, `2` Fin de semana (sáb–dom), `3` Todos los días.
    *   Bits 5-4: Repetición Alarma 2.
    *   Bits 3-0: Sleep Timer en otros modelos. El MT2000 no tiene sleep timer (confirmado en el manual); la app los envía en `0`.

**Fuentes de Audio (3 bits)**, verificadas en el MT2000:

| Valor | En otros modelos | En el MT2000 |
| :--- | :--- | :--- |
| `0` | Sound1 | Sound1 |
| `1` | FM | Radio FM |
| `2` | USB | Enciende sin sonido: no usar |
| `3` | SD | Cambia a AUX pero se queda anunciando el cambio, aunque llegue audio: no usar |
| `4` | AM | Enciende sin sonido: no usar |
| `5` | BT | Se activa pero no cambia de fuente ni suena: no usar |
| `6` | Sound2 | Sound2 |
| `7` | Calming | Enciende sin sonido: no usar |

---

## 📝 Notas de Implementación

*   **Escala de Color:** A diferencia del estándar RGB (0-255), este dispositivo utiliza una escala interna de **0-100** para los canales de color y brillo.
*   **Formato de Hora:** Tanto el Reloj (D5) como las Alarmas (D6) usan formato 24h. En el reloj, el bit 7 de la hora elige el formato de la pantalla.
*   **Handles GATT** (confirmados por captura HCI): Reloj escritura `0x0044`, lectura `0x0047`; Alarmas escritura `0x004C`, lectura `0x004F`.
*   **Persistencia:** La bocina no reporta la hora ni las alarmas (sus características de lectura dan valores fijos y no notifican), y no se pueden cambiar desde sus botones. La app es la única fuente de esos datos y los guarda localmente. Volumen, EQ y fuente sí se leen y notifican.

## 📘 Manual del fabricante (MNDECORA-HZL)

`notice-MONSTER-mndecora-hzl.pdf` confirma lo verificado por captura:
*   Sonidos de alarma: b-1 Sound 1, b-2 Sound 2, b-3 FM.
*   Repeticiones: R-1 una vez, R-2 entre semana, R-3 fin de semana, R-4 todos los días.
*   EQ Eq-1…Eq-6, **solo en Bluetooth/AUX-IN**; por eso vuelve a Flat al pasar a FM.
*   Los presets de luz C-1…C-8.
*   No hay sleep timer.

Funciones del manual que la app todavía no aprovecha:
*   Modo parpadeo de luces (mantener LIGHT pulsado).
*   Brillo de la pantalla en standby (LIGHT, 4 niveles).

## ✅ Verificado en la bocina (2026-11-10)

Con captura HCI de Bluetooth en un teléfono con root:

| Qué | Resultado |
| :--- | :--- |
| Alarma en PM (17:39) y en AM (06:53), horas en 24h | Sonaron |
| Alarma con fuente FM | Sonó en Radio FM |
| Repetición `1` (Lunes–Viernes) un martes | Sonó |
| Repetición `2` | La bocina la muestra como fin de semana |
| Repetición `3` | Suena todos los días |
| Alarma "Once" después de sonar | La bocina la desactiva sola, sin avisar. La app lo deduce (`Alarm.hasFired`) |
| Fuentes `0`, `1`, `6` (Sound1, FM, Sound2) | Funcionan |
| Fuentes `2`, `3`, `4`, `5`, `7` | No funcionan (sin sonido o sin cambiar de fuente) |
| Sleep timer | No existe en el MT2000 (manual) |
| Tercer byte del volumen (`FF`) | Sin efecto: el volumen cambia de golpe |
| Luces desde los botones (C-1, C-2, C-3, apagar) | Se avisan con el número de preset en el byte 5 |
| Formato 12/24 h de la pantalla | El bit 7 de la hora del reloj lo cambia (`94` → 24 h, `14` → 12 h). Un 7.º byte se acepta y se ignora. Cambiarlo con los botones no genera ningún aviso |
| Lectura/notificación de volumen y EQ | Reflejan el estado real |
| `83 00 00` / `85 00 00` | Mostrar fuente / ir a Radio FM |
| Byte de tono del EQ = `00` | Pitido agudo muy fuerte (la app enviaba esto en cada cambio de EQ; corregido) |
| Avisos de D6 (alarmas) | Solo al configurar alarmas con los botones; traen los dos slots |
| Avisos de D5 y D8 | Ninguno observado |

**Por determinar:** el servicio D8 (Pass-Through). Nunca envía avisos y **no se escribe a ciegas**, porque podría pasar datos a un chip interno con efectos difíciles de deshacer. **No escribir al servicio OTA `0xFEE8`.**
