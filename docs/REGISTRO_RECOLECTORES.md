# Registro gratuito de recolectores

## Flujo de trabajo

El administrador completa el formulario **Agregar recolector** en la aplicación con nombre, correo, ruta y una contraseña temporal. La aplicación valida los datos y muestra las credenciales, pero no guarda ni transmite la contraseña.

Luego el administrador realiza el alta desde Firebase Console:

1. Abra **Authentication** > **Users** > **Add user**.
2. Ingrese el correo y la contraseña temporal preparados en la aplicación.
3. Copie el UID que Firebase muestra al crear el usuario.
4. Abra **Firestore Database** > colección `users` y cree un documento cuyo ID sea exactamente ese UID.
5. Agregue los campos:

```text
displayName: "Nombre del recolector"
email: "correo@empresa.com"
role: "collector"
active: true
routeName: "Ruta norte"
```

El recolector puede iniciar sesión inmediatamente en la aplicación con el correo y la contraseña temporal. Si la olvida, puede usar **¿Olvidaste tu contraseña?** para recibir el correo oficial de restablecimiento.

## Seguridad

La contraseña se conserva cifrada únicamente en Firebase Authentication. Nunca debe guardarse en Firestore ni enviarse por mensajes públicos. Este flujo utiliza únicamente el plan gratuito de Firebase.
