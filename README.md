# UNO en Flutter

## Ejecutar
    flutter create --platforms=android,ios .
    rm -rf test
    flutter pub get
    dart run flutter_launcher_icons   # genera el icono
    flutter run            # o: flutter build apk --release

## APK sin instalar Flutter
Suba el proyecto (incluida la carpeta .github) a un repositorio de GitHub.
En la pestaña Actions, descargue el artefacto "uno-apk".

## Alcance
- Multijugador local, turnándose en un mismo teléfono (no es en línea).
- Cuentas y monedas se guardan solo en el dispositivo.
- No incluye el canto de "¡UNO!" ni la restricción oficial del +4.
