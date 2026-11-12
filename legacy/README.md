# legacy/

Pantallas antiguas que la app ya no abre. No se compilan (fuera de `lib/`) y están excluidas de `flutter analyze` en `analysis_options.yaml`; sus imports relativos ya no resuelven.

Se conservan como referencia: `screens/control_screen.dart` contiene las herramientas de depuración para enviar comandos BLE crudos (`_DebugButton`, `_sendRawCommand`).
