# Registro de Leche

Primera etapa visual de la aplicación Flutter: pantalla de carga e inicio de sesión.

## Estado actual

- Interfaz adaptativa de carga y acceso basada en el diseño de referencia.
- Validación visual local; la autenticación Firebase aún no está conectada.
- El botón de acceso muestra un mensaje temporal y la recuperación de contraseña explica el flujo previsto.

## Ejecutar cuando Flutter esté instalado

1. Instalar Flutter SDK y agregar `flutter/bin` a la variable `PATH`.
2. Desde esta carpeta ejecutar `flutter create .` para generar la plataforma Android estándar sin sobrescribir `lib/main.dart`.
3. Ejecutar `flutter pub get`.
4. Abrir la carpeta en Android Studio, elegir un emulador o teléfono y ejecutar la aplicación.

## Próxima etapa

Conectar Firebase Authentication, revisar el perfil y rol (`admin`, `collector`, etc.) en Firestore y dirigir al módulo correspondiente.
