# RotVag

Plataforma web para apoyar la operación de **Rotundos Vagabundos**. Reúne información del negocio, canales de contacto y herramientas para la gestión de servicios y cobros.

## Funcionalidades

- Sitio institucional con información, contacto y documentos legales.
- Gestión de solicitudes, tickets y órdenes de servicio.
- Registro de cobros y generación de documentos PDF de apoyo.
- Elaboración de actas de intervención técnica en PDF.
- Página de oportunidades laborales con acceso al formulario de postulación.
- Perfiles de usuario y autenticación.

## Plataforma

- Aplicación web desarrollada con Flutter.
- Publicación web mediante GitHub Pages y GitHub Actions.
- Servicios de autenticación y almacenamiento de datos proporcionados por Firebase.
- Recepción de hojas de vida mediante Google Forms; los archivos se guardan en el Drive asociado al formulario.

## Publicación

La publicación se realiza desde el flujo automatizado de GitHub Actions al actualizar la rama principal del repositorio. GitHub Pages debe estar habilitado con **GitHub Actions** como fuente de publicación.

El flujo publica también `404.html` como respaldo de navegación para que las rutas internas de Flutter abran correctamente al recargar o al entrar desde un enlace directo. La compilación web no instala un service worker, así el navegador solicita los archivos actualizados después de cada publicación.

La compilación se configura para la ruta del repositorio en GitHub Pages. Si el sitio se publica bajo un dominio personalizado en la raíz, debe ajustarse la ruta base de Flutter en el flujo de publicación.

Los servicios externos asociados al sitio deben tener configurado el dominio público de la página. No se incluyen credenciales privadas en el repositorio.

## Facturación

La aplicación permite preparar información comercial y generar documentos PDF de apoyo. Estos documentos no constituyen una factura electrónica validada por la DIAN. La emisión oficial se realiza por separado en la plataforma de facturación de la DIAN; la aplicación no transmite facturas automáticamente.

## Privacidad y datos

El tratamiento de los datos enviados mediante los formularios se rige por la información y autorizaciones presentadas en cada canal. Las hojas de vida se reciben mediante Google Forms y se almacenan en el Drive de la cuenta propietaria del formulario.

No publiques credenciales, claves privadas ni datos personales en este repositorio. La configuración pública necesaria para ejecutar una aplicación web no sustituye los controles de acceso de los servicios conectados.

## Tecnologías

- Flutter y Dart
- Firebase Authentication
- Cloud Firestore
- GitHub Pages y GitHub Actions
- Google Forms y Google Drive para postulaciones
