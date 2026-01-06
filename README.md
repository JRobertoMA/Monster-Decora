# 🎵 Monster Zone Controller (Unofficial Port)

Una aplicación Flutter de código abierto para controlar las bocinas **Monster Zone (Modelo MT2000)** mediante Bluetooth Low Energy (BLE).

Este proyecto es el resultado de un esfuerzo de **ingeniería inversa** para entender y replicar el protocolo de comunicación de la bocina, permitiendo controlarla desde dispositivos modernos sin depender de la aplicación oficial abandonada o incompatible.

## ⚠️ Descargo de Responsabilidad (Disclaimer)

> **LEER ANTES DE USAR:**
>
> Este software es un proyecto **NO OFICIAL** y desarrollado con fines educativos y de investigación.
> *   No está afiliado, respaldado ni asociado de ninguna manera con Monster Inc. o sus subsidiarias.
> *   El uso de este software es bajo tu propio riesgo. Los desarrolladores no se hacen responsables de posibles daños al hardware, pérdida de garantía o mal funcionamiento del dispositivo.
> *   "Monster" y "Monster Zone" son marcas registradas de sus respectivos propietarios.

## ✨ Características

*   📱 **Control Remoto:** Encendido/Standby, Volumen y Cambio de Modos.
*   📻 **Radio FM:** Sintonizador completo con guardado de presets.
*   🎨 **Luces RGB:** Control de color, brillo y efectos LED.
*   🎚️ **Ecualizador:** Selección de perfiles de audio (Rock, Pop, Jazz, etc.).
*   ⏰ **Alarmas:** Configuración y sincronización de alarmas duales.
*   🛠️ **Ingeniería Inversa:** Documentación completa del protocolo BLE.

## 📚 Documentación Técnica

Si te interesa cómo funciona el protocolo de comunicación o quieres contribuir, revisa la documentación detallada:

*   [📄 Protocolo BLE (Comandos y UUIDs)](PROTOCOL.md)
*   [📄 Informe Técnico de la App](technical.md)

## 🚀 Instalación

Descarga la última versión (APK) desde la sección de [Releases](https://github.com/yuutomugetsu/monster-zone-controller/releases).

### Requisitos
*   Android 8.0 o superior.
*   Dispositivo con soporte Bluetooth LE.
*   Permisos de Ubicación (para escaneo BLE en Android <12) y Bluetooth.

## 🛠️ Compilación

```bash
flutter pub get
flutter run
```

## 📄 Licencia

Este proyecto está bajo la Licencia MIT - ver el archivo [LICENSE](LICENSE) para más detalles.