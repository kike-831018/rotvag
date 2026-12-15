# Arquitectura Firebase y fases de facturación

## Propósito

Documentar el backend existente de Firebase y separar lo que puede hacer Firestore/Storage directamente de las operaciones tributarias y de correo que requieren un servicio confiable.

Firestore y Storage se consumen directamente desde Flutter y se protegen con reglas versionadas en este repositorio. No se implementan endpoints DIAN ni se guardan secretos en el cliente.

**Decisión de infraestructura del propietario:** la aplicación usa Firebase/Cloud Firestore directamente desde Flutter; Firestore es el backend de datos del proyecto. Las reglas Firebase del mismo repositorio son la capa de autorización. No se propone una API separada ni Firebase Functions para las operaciones de datos.

## Diagnóstico de partida

- La app usa Flutter 3.50.0 / Dart 3.14.0, Riverpod, GoRouter, Firebase Authentication y Cloud Firestore.
- La organización existente es por funcionalidades, con capas `data` y `presentation`. La implementación conservará esta organización, sin crear capas de dominio duplicadas donde no hagan falta.
- Flutter escribe actualmente directamente en Firestore. Las facturas son borradores `electronic: false`; el módulo calcula sus valores en el cliente y genera un PDF de borrador que no es el documento tributario validado por DIAN.
- El backend de datos es Firebase/Cloud Firestore y sus reglas están en este repositorio. No hay integración directa desde RotVag para transmitir facturas; la emisión seleccionada se hace en el portal gratuito DIAN.
- Las órdenes técnicas guardan datos de contacto, dispositivo, serial, checklist, notas y repuestos como texto. No almacenan conceptos de cobro estructurados, mano de obra ni precios.
- Los archivos legales aún contienen borradores. La política de tratamiento debe estar completa antes de recibir hojas de vida reales.

## Arquitectura propuesta

```mermaid
flowchart LR
  U[Flutter Web en GitHub Pages] <-->|Firebase SDK + reglas| DB[(Cloud Firestore)]
  P[Persona postulante] -->|Formulario publicado| FORM[Google Forms]
  FORM -->|respuesta y archivo| DRIVE[Drive del propietario]
  DB --> AUTH[Firebase Authentication / roles]
  U -->|emisión manual| DIAN[Facturación Gratuita DIAN]
  DIAN -->|Factura validada y correo al adquirente| B[Comprador]
```

La app ya consulta y escribe Firestore con Firebase SDK. Firestore Security Rules validan rol y forma de los documentos. La opción elegida es usar la plataforma gratuita de la DIAN manualmente: las facturas preparadas en RotVag no se transmiten ni reciben CUFE. La guía oficial indica que el software DIAN valida la factura y la envía al correo del comprador al emitirla.

Las reglas consultan el rol en `users/{uid}` y aplican permisos a las escrituras directas. RotVag no almacena certificados o credenciales DIAN.

Firestore es la base operacional para los módulos de la app. Las nuevas hojas de vida y las respuestas del formulario quedan en Google Drive/Forms.

## Modalidad tributaria elegida

La empresa usará **Facturación Gratuita DIAN**, sin proveedor tecnológico. El flujo operativo queda así:

1. RotVag guarda un borrador para consulta y preparación de datos.
2. El usuario ingresa los datos y conceptos en el software gratuito de DIAN.
3. DIAN valida y expide el documento; desde esa plataforma se descargan el XML y la representación gráfica y se envía la factura al correo del comprador.

Esto no es una integración automática de RotVag con DIAN: el usuario debe registrar los datos en el portal gratuito. Para habilitar este servicio se requieren registro, pruebas, certificado gratuito DIAN, rangos autorizados y asociación de prefijos conforme a la guía oficial. Si en el futuro se desea emitir directamente desde RotVag, eso sería otra modalidad —software propio integrado directamente con DIAN—, no el uso del portal gratuito. No se desarrollará esa integración en este alcance.

Referencias: [Facturación Gratuita DIAN](https://micrositios.dian.gov.co/sistema-de-facturacion-electronica/facturacion-gratuita-dian/), [guía oficial y envío al correo](https://micrositios.dian.gov.co/sistema-de-facturacion-electronica/guia-de-facturacion-gratuita-dian/), [documentación técnica](https://micrositios.dian.gov.co/sistema-de-facturacion-electronica/documentacion-tecnica/) y [normatividad](https://micrositios.dian.gov.co/sistema-de-facturacion-electronica/normatividad/).

## Rutas de datos en Firebase

| Recurso | Acceso actual |
|---|---|
| `invoices/{id}` | Lectura admin o creador; el cliente solo puede crear borradores `electronic: false`; eliminación de borrador y liberación de orden en una operación atómica. |
| `serviceOrders/{id}` | Admin o técnico propietario; una factura de servicio se vincula mediante `invoiceId` y `isInvoiced` en la misma transacción. |
| Google Forms / Drive | El formulario recibe los datos y el PDF; Google almacena respuestas y archivos en el Drive del propietario. El postulante inicia sesión con Google para subir un archivo. |
| `careersVacancies/{id}` | Lectura pública solo de vacantes activas; administración CRUD solo para el rol admin. |
| `careersApplications/{id}` / Cloud Storage | Colecciones/ruta conservadas solo para datos o archivos antiguos; no se usan para nuevas postulaciones desde Flutter. |
| `config/issuer` | Lectura de roles operativos y escritura admin. |

Las reglas de Firestore/Storage son autorización y validación estructural. No ejecutan código, cálculos fiscales confiables, llamadas HTTP ni envío de correo.

## Estados e idempotencia

La factura y el correo tienen estados separados. Emisión: `draft` → `pending` → `processing` → `validated` o `rejected`; fallos técnicos recuperables quedan en `retry_pending`. Entrega: `not_requested` → `pending` → `sent` o `failed`. Una factura validada es inmutable; los ajustes se hacen mediante el documento tributario que corresponda. Un error de correo no vuelve a emitir la factura.

La operación de emitir usa el ID estable de factura como clave idempotente, bloquea transiciones repetidas y guarda eventos de auditoría. La asociación de una orden, la reserva de inventario y el registro de la factura deberán ser transaccionales para impedir cobros, descuentos o salidas de stock duplicadas.

## Modelo de datos a evolucionar

La migración preservará documentos actuales y permitirá distinguir los borradores antiguos de documentos emitidos después de la integración.

- `config/issuer`: perfil fiscal de una sola identidad tributaria; datos no secretos y referencias de configuración. Certificados y claves no se guardan en Firestore.
- `invoices/{id}`: snapshot comercial inmutable al emitir; emisor, adquirente, líneas, impuestos/totales calculados por el componente confiable, origen, estado fiscal, consecutivo, CUFE, documentos, entrega y marcas de tiempo.
- `invoices/{id}/events/{eventId}`: eventos append-only de cambios de estado, transmisión, respuesta, descarga/entrega y actor.
- `serviceOrders/{id}`: campos de cobro estructurados para mano de obra, repuestos, descuentos e impuestos, agregados de forma compatible con órdenes ya existentes.
- `clients/{id}`: registro de cliente reutilizable y vínculo con usuario cuando exista cuenta. La colección actual no equivale todavía a un portal de clientes.
- `products/{id}` y movimientos de inventario: solo si se confirma que el sistema debe incluir catálogo y stock; hoy no existen.
- `careersApplications/{id}`: colección antigua, no usada para nuevas postulaciones recibidas con Google Forms.

Los administradores verán todas las facturas y postulaciones. Los técnicos solo podrán emitir servicios de órdenes permitidas; los tenderos, ventas de tienda; el cliente, cuando se implemente el rol, solo sus documentos. Estas reglas se aplican en el backend y en las reglas de datos; ocultar botones en Flutter no es autorización.

## Trabaje con nosotros

La página pública tiene el enlace **Trabaje con nosotros** junto a **Sede principal** y **Política y tratamiento**. Abre una página de vacantes publicadas y ofrece un botón que lleva al formulario de Google Forms para adjuntar la hoja de vida PDF.

La página enlaza al formulario de Google Forms del propietario. Para que esta ruta funcione, el formulario debe estar publicado, tener una pregunta de carga PDF y autorización expresa de tratamiento. Google Forms puede exigir que el postulante inicie sesión con una cuenta Google y guarda archivos en el Drive del propietario.

El documento `assets/legal/postulaciones.md` y el consentimiento de Google Forms son borradores. Faltan razón social/nombre completo y NIT, domicilio y canales, finalidad y consentimiento final, plazos de retención, verificación de acceso/almacenamiento en Google y aprobación jurídica. Referencia SIC: [autorización para candidatos y funcionarios](https://sigi.sic.gov.co/SIGI/portal/document_tab.php?id_doc=2077&version=4). La autorización debe solicitarse antes o al momento de recolectar los datos e informar sus finalidades específicas ([orientación SIC](https://sedeelectronica.sic.gov.co/sites/default/files/publicaciones/Concepto_Tratamiento.pdf#page=5)).

## Pendientes de facturación electrónica y correo

1. Completar el registro, pruebas, numeración y asociación de prefijos de Facturación Gratuita DIAN.
2. Definir si RotVag conservará el CUFE/XML/PDF oficial descargado desde DIAN; aún no existe importación o sincronización.
3. Definir inventario y portal de cliente según el alcance.
4. Completar aviso de privacidad, consentimiento y plazo de retención para las hojas de vida.

## Fases implementadas en Firebase

- La app usa Firebase Auth/Firestore; las reglas de acceso se mantienen en `firestore.rules`.
- El vínculo de una factura de servicio y su orden se valida con transacción y reglas `getAfter`.
- Las postulaciones nuevas se reciben en Google Forms y Google Drive.
- La expedición electrónica y el envío automático de correo no se simulan ni se marcan como realizados.

## Estado de la interfaz de postulación

La ruta pública `/trabaje-con-nosotros` muestra las vacantes activas de `careersVacancies` y un cartel cuando no hay vacantes. El documento público `config/careers` controla si el botón para abrir Google Forms está habilitado; el administrador puede cambiarlo desde el panel de postulaciones. Para detener también el enlace directo, debe desactivar la recepción en Google Forms. El formulario debe incluir una pregunta obligatoria para identificar la vacante seleccionada; las hojas de vida no se suben desde Flutter a Firebase Storage. El administrador puede crear, editar, publicar, ocultar y eliminar vacantes desde el panel de postulaciones.

El enlace público de RotVag abre directamente el formulario entregado por el propietario y no depende de documentos de configuración de Firestore. Para pausar la recepción se debe apagar “Aceptar respuestas” en Google Forms. El aviso, la autorización y la política de retención deben completarse y aprobarse antes de recibir hojas de vida; actualmente el documento de postulaciones está marcado como borrador.

## Seguimiento de fases

| Fase | Estado |
|---|---|
| 1. Auditoría | Completada. |
| 2. Arquitectura | Completada para Firebase directo y operación manual mediante Facturación Gratuita DIAN, sin proveedor tecnológico. |
| 3. Modelo Firestore | Líneas cobrables estructuradas añadidas a órdenes; Google Forms/Drive se usa para nuevas postulaciones. Retención de CV sigue pendiente y el catálogo/inventario aún no existe. |
| 4. Backend de facturación | Parcial: Firestore protege la creación/eliminación de borradores y el vínculo transaccional con órdenes. No expide factura electrónica. |
| 5. Interfaz Flutter | Parcial: cobros conectados a Firebase, conceptos de órdenes precargados y acceso a la guía DIAN; la emisión se completa en el portal gratuito. |
| 6. Órdenes y ventas | Parcial: las órdenes ya guardan conceptos, cantidades y precio unitario opcional; facturación precarga esos datos. Falta definir inventario, impuestos aplicables y reglas comerciales de stock. |
| 7. Integración DIAN | Modalidad elegida: Facturación Gratuita DIAN, sin proveedor tecnológico. RotVag conserva borradores y abre la guía oficial; la emisión se hace manualmente en DIAN, que genera el documento validado y lo envía al correo del comprador. No hay transmisión automática desde RotVag. |
| 8. Habilitación y pruebas DIAN | Pendiente: completar en la cuenta DIAN el registro, set de pruebas, certificado gratuito, rangos y prefijos. La guía vigente debe seguirse en el portal oficial. |
| 9. Producción | Parcial: se añadió borrador de privacidad para candidatos y una compuerta de tres indicadores en la app. Pendiente completar y revisar datos legales, configurar consentimiento y retención en Forms/Drive, verificar la cuenta propietaria, desplegar reglas y validar el flujo antes del lanzamiento. |
