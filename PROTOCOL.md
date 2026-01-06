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
Formato general: `[Comando, Param1, Param2]` (3 bytes)

| Acción | Bytes (Hex) | Notas |
| :--- | :--- | :--- |
| **Power Toggle** | `80 FA EA` | Enciende o apaga el dispositivo. |
| **Standby** | `80 AE BF` | Pone el dispositivo en bajo consumo. |
| **Modo Bluetooth** | `81 FB BE` | Cambia la fuente a Bluetooth. |
| **Modo AUX** | `82 FC EC` | Cambia la fuente a Entrada Auxiliar. |
| **Modo Radio FM** | `84 03 6B` | Cambia la fuente a Radio FM. |
| **Sintonizar FM** | `84 [Rango] [Freq]` | `Rango`: `03` (<108MHz) o `04` (>=108MHz). Ver cálculo abajo. |

#### 📥 Notificaciones (Lectura)
El dispositivo notifica cambios de estado en este servicio.

*   **Standby:** `80 AE BF 0A` (Dispositivo entró en reposo).
*   **Power On:** `80 FA EA 0A` (Dispositivo encendido).
*   **Cambio FM:** `84 [Rango] [Freq] 0A` (Frecuencia cambiada manualmente).

**🧮 Cálculo de Frecuencia FM:**
La frecuencia se codifica en un byte (`Freq`) relativo a una base.
*   **Rango Bajo (`03`):** `Frecuencia (MHz) = 87.5 + (ByteFreq / 10)`
*   **Rango Alto (`04`):** Para frecuencias superiores que desbordan el byte anterior (lógica manejada por el controlador).

---

### 2. Servicio D1: Volumen
**Propósito:** Controlar el nivel de audio.

#### 📤 Escritura
Formato: `[Nivel, 0x00, Transición]` (3 bytes)

*   **Nivel:** `0x00` (0) a `0x20` (32).
*   **Transición:** `0x00` - `0xFF` (Velocidad de desvanecimiento, opcional).

#### 📥 Notificaciones
*   **Cambio de Volumen:** `[Nivel]` (1 byte).

---

### 3. Servicio D2: Ecualizador
**Propósito:** Seleccionar perfiles de audio predefinidos.

#### 📤 Escritura
Formato: `[Preset, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]` (7 bytes)

| Preset ID | Nombre |
| :--- | :--- |
| `00` | Flat |
| `01` | Jazz |
| `02` | Rock |
| `03` | Pop |
| `04` | Classic |
| `05` | Default |

---

### 4. Servicio D3: Luces RGB
**Propósito:** Controlar los LEDs frontales.

#### 📤 Escritura
Existen dos formatos principales identificados.

**A. Formato de Modo/Efecto:**
`[Modo, R, G, B, Brillo, 0x00]`
*   **Modo:** `0x00` (Off), `0x01` (Cycle), etc.

**B. Formato Color Personalizado (Monster):**
`[W, R, G, B, 0x02, 0x09, Brillo]`
*   **W, R, G, B:** Valores de color en escala `0-100` (No 0-255).
*   **Brillo:** Intensidad global `0-100`.

**Comandos Especiales:**
*   **Apagar Luces:** `00 00 00 00 00 00 00` (7 bytes en cero).
*   **Preset Cycle:** `00 64 00 00 02 01 64`

#### 📥 Notificaciones
*   **Estado RGB:** `[W, R, G, B, ?, Modo, Brillo]`

---

### 5. Servicio D5: Reloj
**Propósito:** Sincronizar la hora del dispositivo.

#### 📤 Escritura
Formato: `[Año, Mes/DíaSem, Día, Hora, Minuto, Segundo]` (6 bytes)

1.  **Año:** `Año Actual - 2000` (Ej: 2026 -> `26` -> `0x1A`).
2.  **Mes/DíaSem:** `(DíaSemanaISO << 4) | Mes`.
    *   *Nota:* DíaSemanaISO: 1=Lunes ... 7=Domingo.
3.  **Día:** Día del mes (1-31).
4.  **Hora:** Formato 24 horas (`0-23`).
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
    *   Formato 12 horas (1-12).
    *   Bit 7: Indicador PM (1=PM, 0=AM).

*   **Byte 5 (Repetición y Sleep):**
    *   Bits 7-6: Repetición Alarma 1 (Once, Mon-Fri, etc.).
    *   Bits 5-4: Repetición Alarma 2.
    *   Bits 3-0: Sleep Timer (15, 30, 45... min).

**Fuentes de Audio (Enum):**
`0`: Sound1, `1`: FM, `2`: USB, `3`: SD, `4`: AM, `5`: BT, `6`: Sound2, `7`: Calming.

---

## 📝 Notas de Implementación

*   **Escala de Color:** A diferencia del estándar RGB (0-255), este dispositivo utiliza una escala interna de **0-100** para los canales de color y brillo.
*   **Formato de Hora:** El servicio de Reloj (D5) usa formato 24h, pero el servicio de Alarmas (D6) usa formato 12h con flag de PM.
*   **Persistencia:** La aplicación debe mantener el estado localmente ya que el dispositivo no siempre reporta su configuración completa al conectarse.
