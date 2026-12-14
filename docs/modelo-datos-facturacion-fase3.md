# Fase 3 — Modelo de datos y migración

## Alcance

Este modelo conserva Cloud Firestore y los documentos que ya crea la app. Flutter accede directamente a Firebase; `firestore.rules` valida permisos y forma de las escrituras. La emisión y los estados fiscales oficiales requieren una integración confiable adicional, ya que las reglas no pueden comunicarse con DIAN ni con proveedores.

El modelo real y sus reglas existentes están dentro de este repositorio (`firestore.rules`, `firestore.indexes.json` y los repositorios Flutter). Antes de desplegar cambios de reglas en producción, respalda la base y compara las versiones activas.

## Colecciones existentes

### `invoices/{id}` — legado v1

La app Flutter crea documentos con estos campos principales:

| Campo | Significado actual |
|---|---|
| `issueDate`, `issueTime`, `currency` | Fecha, hora y moneda del borrador. |
| `issuer` | Snapshot del perfil de `config/issuer`. |
| `buyer` | `documentType`, `documentNumber`, `name`, `email`, `address`. |
| `items` | Conceptos y montos calculados en el cliente. |
| `totals` | Subtotal, descuentos, impuestos y valor a pagar. |
| `status`, `electronic` | Se crean como `draft` y `false`. |
| `sourceType`, `sourceId` | `store`, `service` o `manual`; opcionalmente ID de orden. |
| `paymentMethod`, `createdBy`, `creatorName`, `createdAt` | Datos operativos y trazabilidad. |
| `delivery` | Estado de archivo local. La entrega oficial por correo ocurre en Facturación Gratuita DIAN, fuera de RotVag. |

No se actualizarán los borradores históricos para hacerlos parecer validados. Los documentos que no tengan `schemaVersion` se leerán como legado v1. Una futura integración fiscal confiable podrá guardar v2.

### `config/issuer`

Ya existe para una sola identidad fiscal; contiene tipo de persona, NIT, DV, nombre legal, dirección, correo, teléfono y `complete`. Se conserva la ruta para evitar duplicar perfiles. La evolución puede agregar versión, ubicación fiscal, responsabilidades, actividades, numeración autorizada y ambiente. La clave privada, contraseñas, tokens y certificados no forman parte de este documento.

Firestore Rules permiten editar el perfil desde admin, pero la pantalla no puede declarar por sí misma que la información fue validada por la DIAN. La verificación fiscal real requiere una integración con evidencia.

### `serviceOrders/{id}`

La orden conserva sus repuestos de texto para compatibilidad y ahora acepta `chargeLines`: tipo (repuesto/material, mano de obra u otro servicio), descripción, cantidad y precio unitario opcional. La pantalla de factura precarga las líneas y datos de cliente disponibles; el usuario debe verificar documento e impuesto. No hay catálogo de productos ni inventario. Impuesto y total fiscal final no se consideran validados por DIAN.

La relación de factura con orden se escribe con una transacción Firestore: comprobar propiedad y que no esté cobrada, crear factura y asignar su ID en `invoiceId`, junto con `isInvoiced`. Las reglas validan ambas escrituras atómicas con `getAfter`; al borrar un borrador vinculado se libera la orden en el mismo batch.

### `clients/{id}`

Hoy esta colección se crea al activar un lead comercial y contiene `nombre`, `email`, `tipo`, `plan`, `estado`, `leadId` y `createdAt`. No representa todavía un catálogo de compradores con documento fiscal ni tiene rol de autenticación de cliente.

El modelo v2 puede sumar campos de comprador reutilizables (tipo y número de identificación, dirección y contactos) y la referencia a un UID cuando el cliente tenga cuenta. Solo se recopilarán los datos necesarios. Una factura conservará un snapshot del comprador que no cambiará si su perfil se actualiza después.

## Esquema propuesto para factura v2

Se conservan los campos compatibles actuales y se agregan estructura versionada. El modelo interno no representa el XML oficial de DIAN.

| Grupo | Campos propuestos |
|---|---|
| Identidad | `schemaVersion: 2`, `createdAt`, `createdBy`, `creatorRole`, `sourceType`, `sourceId`, `idempotencyKey`. |
| Snapshot fiscal | `issuer` con datos fiscales capturados al emitir; una factura no cambia si se edita `config/issuer`. |
| Comprador | `buyer` con identificación, nombre y datos de entrega; `clientId` opcional. |
| Líneas y totales | `items`, `totals`, moneda COP. Cada línea guarda importes como cadenas decimales o enteros menores (centavos) en una única convención documentada. Una integración confiable deberá recalcular antes de emitir. |
| Estado de emisión | En el alcance actual, RotVag conserva `draft`; el estado DIAN no se cambia desde la app. |
| Resultado fiscal | La factura oficial, CUFE y validación solo existen en el documento emitido por DIAN; no se copian ni inventan dentro de RotVag. |
| Entrega | La plataforma gratuita DIAN envía el documento al comprador durante la emisión; RotVag no registra el resultado de ese envío. |
| Documentos | `documents.pdf`, `documents.xml` y `documents.validation` guardan ruta privada, nombre, tipo MIME, tamaño y hash; no URL pública permanente. |

`electronic` puede conservarse temporalmente para lectores antiguos. Las reglas actuales solo permiten `false`; Flutter no puede marcar una factura como electrónica, validada ni portadora de CUFE.

## Eventos de auditoría

Una futura sincronización de documentos DIAN requeriría registrar eventos verificables de importación. En el uso actual del portal gratuito, RotVag no registra transiciones fiscales ni datos de respuesta DIAN.

La emisión, validación, notas y entrega se gestionan en la plataforma de la DIAN; los borradores locales no declaran esos eventos como realizados.

## Postulaciones con hoja de vida

Las postulaciones nuevas se reciben mediante Google Forms y Google Drive, no se copian a Firestore. La colección antigua `careersApplications` queda solo para lectura/gestión administrativa de registros previos.

El botón de la página abre el formulario publicado. En Google Forms debe existir un campo obligatorio para adjuntar PDF, restricciones de tipo/tamaño y consentimiento para tratar los datos. El propietario del formulario administra las respuestas y la carpeta de archivos desde su cuenta Google. Las personas postulantes requieren iniciar sesión en Google para cargar un archivo.

## Inventario y ventas

No existen `products`, existencias ni movimientos de inventario en este proyecto. Por ello el esquema v2 permite que `items` referencie un `productId`, pero no se asumirá catálogo, precio o impuesto predeterminado. Si inventario entra en alcance, se definirá aparte `products/{id}` y un registro inmutable de movimientos de stock.

Una venta y su salida de stock deberán confirmarse en una transacción idempotente. Reintentar emisión o envío de correo no vuelve a descontar existencias ni descuentos. La política para ventas parciales, devoluciones y reservas requiere definir reglas de negocio antes del desarrollo.

## Índices y consultas

El índice actual cubre `createdBy + createdAt desc` para facturas. El backend debe implementar filtros con paginación por cursor y se agregarán índices a partir de consultas reales, por ejemplo estado y fecha, cliente y fecha, o creador y fecha. No se crearán combinaciones especulativas hasta revisar las rutas y filtros definitivos.

## Migración compatible

1. Respaldar Firestore y revisar las reglas desplegadas antes de aplicar cambios de esquema.
2. Mantener lectores compatibles con documentos v1; no transformar borradores históricos en facturas validadas.
3. Desarrollar una integración fiscal confiable separada, incluyendo eventos y estados de entrega, sin permitir que Flutter cambie estados oficiales.
4. Verificar las operaciones en un proyecto de pruebas y comparar informes e historiales antes de producción.

No se requiere migración masiva inicial: los borradores antiguos pueden permanecer legibles como v1. Los campos fiscales, CUFE, estado DIAN y correo histórico no se rellenan con valores inventados.

## Pendientes para cerrar Fase 3

- Definir la política de retención de hojas de vida en Google Drive.
- Definir si facturas de una orden son siempre únicas o se permitirán facturas parciales.
- Definir si inventario forma parte de la primera entrega o de una fase posterior.

## Fase 4 — Operaciones de facturación protegidas por Firestore

El cliente solo crea borradores con `status: draft` y `electronic: false`. Para cobros de servicio, la transacción escribe el borrador y actualiza `serviceOrders/{id}.invoiceId` e `isInvoiced` a la vez. Las reglas comprueban el vínculo en el estado posterior de ambos documentos. Al eliminar un borrador no electrónico vinculado, el mismo batch elimina la factura y libera la orden.

Esta fase protege la consistencia de los datos operativos. No convierte el cálculo del cliente en un cálculo fiscal confiable, no asigna numeración DIAN, no genera CUFE, no emite documentos electrónicos y no envía correos.
