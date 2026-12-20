//lib/app/shell/nav_items.dart

import 'package:material_ui/material_ui.dart';

import '../../core/session/session.dart';

class NavItem {
  const NavItem(this.label, this.icon, this.path);
  final String label;
  final IconData icon;
  final String path;
}

List<NavItem> navItemsFor(Role role) => switch (role) {
  Role.admin => const [
    NavItem('Resumen', Icons.dashboard, '/admin'),
    NavItem('Solicitudes y clientes', Icons.people_alt, '/admin/leads'),
    NavItem('Hojas de vida', Icons.work_outline, '/admin/postulaciones'),
    NavItem('Tickets', Icons.confirmation_number, '/admin/tickets'),
    NavItem('Ventas y órdenes', Icons.point_of_sale, '/admin/operaciones'),
    NavItem('Órdenes de servicio', Icons.build, '/tecnico/ordenes'),
    NavItem('Registrar cobro', Icons.receipt_long, '/facturacion'),
    NavItem('Datos del emisor', Icons.business, '/admin/emisor'),
    NavItem('Landing: precios de planes', Icons.sell, '/admin/planes'),
    NavItem('Recepción mensual de actas', Icons.qr_code, '/admin/recepcion'),
    NavItem('Usuarios', Icons.manage_accounts, '/admin/usuarios'),
    NavItem('Mi perfil', Icons.account_circle_outlined, '/perfil'),
  ],
  Role.tecnico => const [
    NavItem('Inicio', Icons.home, '/tecnico'),
    NavItem('Mis tickets', Icons.confirmation_number, '/tecnico/tickets'),
    NavItem('Mis órdenes', Icons.build, '/tecnico/ordenes'),
    NavItem('Acta de intervención', Icons.draw, '/tecnico/acta'),
    NavItem('Recibir equipos en tienda', Icons.qr_code_scanner, '/tecnico/recepcion'),
    NavItem('Registrar cobro', Icons.receipt_long, '/facturacion'),
    NavItem('Mi perfil', Icons.account_circle_outlined, '/perfil'),
  ],
  Role.tendero => const [
    NavItem('Mis tickets', Icons.confirmation_number, '/tendero/tickets'),
    NavItem('Registrar cobro', Icons.receipt_long, '/facturacion'),
    NavItem('Mi perfil', Icons.account_circle_outlined, '/perfil'),
  ],
};

NavItem? currentItem(List<NavItem> items, String location) {
  NavItem? best;
  for (final i in items) {
    final match = location == i.path || location.startsWith('${i.path}/');
    if (match && (best == null || i.path.length > best.path.length)) best = i;
  }
  return best;
}
