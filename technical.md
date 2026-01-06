# Informe Técnico: Monster Zone Port

## 📱 Resumen General
*   **Proyecto:** Monster Zone Port (Controlador BLE)
*   **Framework:** Flutter (Dart)
*   **Arquitectura:** MVVM (Model-View-ViewModel) utilizando el patrón `Provider`.
*   **Objetivo:** Control remoto total vía Bluetooth Low Energy (BLE) para bocinas Monster Zone (Modelo MT2000).

## 🛠 Stack Tecnológico
*   **Comunicación BLE:** `flutter_blue_plus` (Gestión central de escaneo, conexión y servicios GATT).
*   **Gestión de Estado:** `provider` (`BluetoothProvider` actúa como ViewModel orquestando la lógica).
*   **Permisos:** `permission_handler` (Gestión de permisos runtime para Android 12+ y Location).
*   **Persistencia:** `shared_preferences` (Almacenamiento local de última conexión, presets FM y alarmas).
*   **UI/UX:** Uso intensivo de `CustomPainter` para componentes visuales (ruedas de color, diales).

## 🏗 Estructura del Código
*   **`/models`**: Modelado de datos (`Alarm`, `MonsterDevice`) y lógica de serialización a bytes (Protocolo).
*   **`/services`**:
    *   `MonsterZoneController`: Núcleo de la comunicación. Encapsula la ingeniería inversa del protocolo hexadecimal.
    *   `BleUuids`: Diccionario de constantes UUID.
*   **`/providers`**: Lógica de negocio que sincroniza el estado del hardware con la UI.

## 📡 Protocolo BLE Implementado
La app gestiona los siguientes servicios GATT propietarios:
*   **D0 (Sistema):** Control de energía (Standby/On), cambio de modos (BT/AUX/FM).
*   **D1 (Volumen):** Control de nivel 0-32.
*   **D2 (EQ):** Selección de presets de ecualización.
*   **D3 (Luces):** Control RGBW y Brillo (Escala 0-100).
*   **D5 (Reloj):** Sincronización de hora y fecha.
*   **D6 (Alarmas):** Configuración de alarmas duales.

## 📱 Compatibilidad
*   **Android:** Compatible con Android 12+ (permisos `BLUETOOTH_SCAN/CONNECT`) y versiones anteriores (requiere `LOCATION`).
*   **iOS:** Compatible (requiere `NSBluetoothAlwaysUsageDescription` en Info.plist).
