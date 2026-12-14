import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/session/session.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/user_repository.dart';
import 'user_providers.dart';

class UsersPage extends ConsumerStatefulWidget {
  const UsersPage({super.key});
  @override
  ConsumerState<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends ConsumerState<UsersPage> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _search = TextEditingController();
  Role _role = Role.tecnico;
  String? _editingId;
  bool _busy = false;

  void _snack(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  void _reset() {
    _form.currentState?.reset();
    _nombre.clear();
    _email.clear();
    _password.clear();
    setState(() {
      _editingId = null;
      _role = Role.tecnico;
    });
  }

  void _edit(AppUser user) {
    _nombre.text = user.nombre;
    _email.text = user.email;
    _password.clear();
    setState(() {
      _editingId = user.id;
      _role = user.role;
    });
  }

  Future<void> _sendReset() async {
    try {
      await ref.read(userRepositoryProvider).sendPasswordReset(_email.text);
      _snack('Correo de restablecimiento enviado.');
    } catch (e) {
      _snack(e.toString());
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final editing = _editingId != null;
      await ref
          .read(userRepositoryProvider)
          .save(
            id: _editingId,
            nombre: _nombre.text.trim(),
            email: _email.text.trim(),
            role: _role,
            password: _password.text,
          );
      _reset();
      ref.invalidate(usersProvider);
      _snack(editing ? 'Usuario actualizado.' : 'Usuario creado.');
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(AppUser user) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content: Text(
          '¿Quieres eliminar a ${user.nombre} (${user.email})? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(userRepositoryProvider).remove(user.id);
      ref.invalidate(usersProvider);
      _snack('Usuario eliminado.');
    } catch (e) {
      _snack(e.toString());
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _email.dispose();
    _password.dispose();
    _search.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Este campo es obligatorio.' : null;

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(usersProvider);
    final currentUid = ref.watch(authControllerProvider).value?.uid;
    final theme = Theme.of(context);
    final fmt = DateFormat.yMMMd('es_CO');

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    child: const Icon(Icons.manage_accounts_outlined),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Usuarios', style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 3),
                        Text(
                          'Administra accesos, roles y restablecimiento de contraseña.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _editingId == null
                              ? 'Crear usuario'
                              : 'Editar usuario',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _editingId == null
                              ? 'Asigna un correo y un rol para habilitar el acceso.'
                              : 'Actualiza el nombre o el rol de esta cuenta.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final fieldWidth = constraints.maxWidth > 640
                                ? (constraints.maxWidth - 16) / 2
                                : constraints.maxWidth;
                            return Wrap(
                              spacing: 16,
                              runSpacing: 4,
                              children: [
                                SizedBox(
                                  width: fieldWidth,
                                  child: TextFormField(
                                    controller: _nombre,
                                    maxLength: 120,
                                    decoration: const InputDecoration(
                                      labelText: 'Nombre completo',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                    validator: (v) => _required(v),
                                  ),
                                ),
                                SizedBox(
                                  width: fieldWidth,
                                  child: TextFormField(
                                    controller: _email,
                                    readOnly: _editingId != null,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: const InputDecoration(
                                      labelText: 'Correo electrónico',
                                      prefixIcon: Icon(Icons.email_outlined),
                                    ),
                                    validator: (v) => _required(v),
                                  ),
                                ),
                                SizedBox(
                                  width: fieldWidth,
                                  child: DropdownButtonFormField<Role>(
                                    initialValue: _role,
                                    decoration: const InputDecoration(
                                      labelText: 'Rol',
                                      prefixIcon: Icon(Icons.badge_outlined),
                                    ),
                                    items: [
                                      for (final role in Role.values)
                                        DropdownMenuItem(
                                          value: role,
                                          child: Text(role.label),
                                        ),
                                    ],
                                    onChanged: (role) =>
                                        setState(() => _role = role ?? _role),
                                  ),
                                ),
                                if (_editingId == null)
                                  SizedBox(
                                    width: fieldWidth,
                                    child: TextFormField(
                                      controller: _password,
                                      obscureText: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Contraseña inicial',
                                        helperText: 'Mínimo 12 caracteres',
                                        prefixIcon: Icon(Icons.lock_outline),
                                      ),
                                      validator: (v) => (v ?? '').length < 12
                                          ? 'Usa al menos 12 caracteres.'
                                          : null,
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: _busy ? null : _save,
                              icon: Icon(
                                _editingId == null
                                    ? Icons.person_add_alt_1
                                    : Icons.save_outlined,
                              ),
                              label: Text(
                                _editingId == null
                                    ? 'Crear usuario'
                                    : 'Guardar cambios',
                              ),
                            ),
                            if (_editingId != null) ...[
                              OutlinedButton.icon(
                                onPressed: _sendReset,
                                icon: const Icon(
                                  Icons.mark_email_read_outlined,
                                ),
                                label: const Text('Restablecer contraseña'),
                              ),
                              TextButton(
                                onPressed: _reset,
                                child: const Text('Cancelar edición'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Cuentas registradas',
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Actualizar lista',
                            onPressed: () => ref.invalidate(usersProvider),
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Buscar por nombre o correo',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Limpiar búsqueda',
                                  onPressed: () {
                                    _search.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      users.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (error, _) => Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text('No se pudo cargar la lista: $error'),
                        ),
                        data: (allUsers) {
                          final query = _search.text.trim().toLowerCase();
                          final filtered = allUsers.where((user) {
                            return query.isEmpty ||
                                user.nombre.toLowerCase().contains(query) ||
                                user.email.toLowerCase().contains(query);
                          }).toList();
                          if (filtered.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.all(16),
                              child: Center(
                                child: Text(
                                  allUsers.isEmpty
                                      ? 'Todavía no hay usuarios registrados.'
                                      : 'No hay resultados para esta búsqueda.',
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (final user in filtered)
                                Card.outlined(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 4,
                                    ),
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          theme.colorScheme.secondaryContainer,
                                      child: Icon(
                                        user.role == Role.admin
                                            ? Icons
                                                  .admin_panel_settings_outlined
                                            : user.role == Role.tecnico
                                            ? Icons.handyman_outlined
                                            : Icons.storefront_outlined,
                                      ),
                                    ),
                                    title: Text(
                                      user.nombre.isEmpty
                                          ? 'Sin nombre'
                                          : user.nombre,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        '${user.email}\n${user.role.label}'
                                        '${user.createdAt == null ? '' : ' · Creado ${fmt.format(user.createdAt!)}'}',
                                      ),
                                    ),
                                    isThreeLine: true,
                                    trailing: Wrap(
                                      spacing: 2,
                                      children: [
                                        IconButton(
                                          tooltip: 'Editar usuario',
                                          onPressed: () => _edit(user),
                                          icon: const Icon(Icons.edit_outlined),
                                        ),
                                        IconButton(
                                          tooltip: user.id == currentUid
                                              ? 'No puedes eliminar tu propia cuenta'
                                              : 'Eliminar usuario',
                                          onPressed: user.id == currentUid
                                              ? null
                                              : () => _delete(user),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
