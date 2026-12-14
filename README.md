# RotVag

Aplicación web construida con Flutter para gestionar solicitudes de contacto, usuarios, tickets, órdenes de servicio y cobros. Usa Firebase Authentication para iniciar sesión y Cloud Firestore para almacenar la información.

## Funcionalidades

- Sitio público con información comercial, formulario de contacto y documentos legales.
- Acceso con roles de administrador, técnico y tendero.
- Administración de usuarios, solicitudes, tickets, órdenes y cobros.
- Perfil personal editable para los roles administrador, técnico y tendero.
- Registro de cobros por ventas y servicios, con descarga de comprobantes PDF.
- Acta técnica en PDF con aceptación y firma del propietario.
- Configuración del responsable de cobro en Firestore, accesible desde **Datos del emisor** para administradores.

## Plataforma de producción

- **Frontend:** Flutter Web publicado en GitHub Pages.
- **Autenticación y datos:** Firebase Authentication y Cloud Firestore.
- **Proyecto Firebase:** `rotvag-b9ac1`.
- **Región, dominios y proveedores de inicio de sesión:** se administran en Firebase Console.

## Configuración de Firebase

El proyecto utiliza Firebase `rotvag-b9ac1`. La configuración cliente está en `lib/firebase_options.dart`; es configuración pública de la aplicación y no reemplaza los controles de acceso.

El entorno de producción debe tener habilitados **Firebase Authentication** con proveedor Email/Password y **Cloud Firestore**. Los dominios de publicación deben estar autorizados en Firebase Authentication.

Las reglas y los índices de Firestore están versionados en `firestore.rules` y `firestore.indexes.json`. Deben publicarse mediante el proceso autorizado de administración de Firebase antes de liberar cambios que dependan de ellos. El despliegue de GitHub Pages no publica ni modifica esos recursos.

La provisión inicial de usuarios y roles se realiza en Firebase. Los roles reconocidos por la aplicación son `admin`, `tecnico` y `tendero`. Después de habilitar el perfil administrador, este puede gestionar los usuarios desde el panel.

El administrador configura la información fiscal del responsable desde **Datos del emisor**; la aplicación la almacena en `config/issuer`.

## Despliegue de producción

El workflow [`.github/workflows/flutter-pages.yml`](.github/workflows/flutter-pages.yml) compila la aplicación y ejecuta el análisis estático en cada pull request. Al integrar cambios en `main`, publica `build/web` en GitHub Pages. También se puede iniciar manualmente desde **Actions → Build and deploy to GitHub Pages → Run workflow**.

Configuración inicial del repositorio:

1. En GitHub, abre **Settings → Pages** y selecciona **GitHub Actions** como fuente de publicación.
2. Asegúrate de que el workflow tenga permiso para publicar en Pages. El archivo declara `pages: write` y `id-token: write` en el trabajo de despliegue.
3. En Firebase Console, agrega el dominio de Pages (`<usuario>.github.io`) a **Authentication → Settings → Authorized domains**.
4. Integra la versión aprobada en `main` y consulta el resultado del despliegue en la pestaña **Actions**.

El workflow configura `--base-href` usando el nombre del repositorio para que Flutter funcione bajo la ruta de Pages. Si se usa un dominio personalizado en la raíz, ajusta el `base-href` del workflow a `/`.

## Datos y seguridad

- `firestore.rules` limita las operaciones según el usuario autenticado y su rol. Publica las reglas cada vez que cambien.
- `firestore.indexes.json` contiene el índice compuesto usado por las consultas de cobros.
- No guardes contraseñas, claves de cuentas de servicio ni archivos `.env` en el repositorio. Configura credenciales privadas como secretos de GitHub cuando un workflow las necesite.
- `lib/firebase_options.dart`, `.firebaserc`, `firebase.json`, `pubspec.lock`, las reglas y los índices deben versionarse para compilar y desplegar el proyecto de forma reproducible.
- Restringe las claves de API web en Google Cloud a los dominios y servicios usados por la aplicación. No uses credenciales administrativas de Firebase en el cliente Flutter.

El workflow actual publica en GitHub Pages. Aunque `firebase.json` conserva configuración para Firebase Hosting, esa configuración no se utiliza durante el despliegue de Pages.

## Estado de facturación electrónica

El módulo registra cobros y genera **borradores PDF**. Actualmente no transmite facturas a la DIAN ni a un proveedor tecnológico; por eso no genera numeración autorizada, validación DIAN ni CUFE. El PDF muestra el CUFE como pendiente hasta que exista una integración que reciba y almacene el valor validado.

Antes de usar el módulo como sistema de expedición de factura electrónica, completa la integración con la DIAN o un proveedor tecnológico y configura la numeración autorizada y los datos fiscales requeridos.

## Documentos legales

Los documentos de privacidad, términos, contrato y consentimiento están en `assets/legal/`. Revisa y completa su contenido antes de publicar el sitio: algunos archivos aún se identifican como borradores o contienen datos pendientes.
# rotvag
# rotvag
# rotvag
