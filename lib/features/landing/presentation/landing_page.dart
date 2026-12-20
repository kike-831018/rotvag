//lib/features/landing/presentation/landing_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rotvag/app/theme.dart';
import 'package:rotvag/shared/widgets/brand_logo.dart';
import 'package:rotvag/shared/widgets/floating_mascot.dart';
import 'package:rotvag/shared/widgets/section_title.dart';
import 'package:rotvag/shared/widgets/service_card.dart';

import 'plan_prices_providers.dart';

import 'package:url_launcher/url_launcher.dart';

typedef _Card = (String title, String body);

const _values = <_Card>[
  (
    'Transparencia',
    'Decir la verdad, incluso cuando no es la más fácil. La honestidad es fundamental en nuestra labor, siendo claros, confiables y responsables en cada acción.',
  ),
  (
    'Cercanía y Humanidad',
    'Cada cliente es una historia, no un número. Escuchamos con atención, entendiendo su situación antes de ofrecer una solución.',
  ),
  (
    'Evolución Constante',
    'La mejora no se busca, se vive día a día. Fomentamos el aprendizaje continuó y la curiosidad, porque la tecnología exige actualización constante.',
  ),
];

const _services = <_Card>[
  (
    'Soporte Técnico & Mantenimiento',
    'Soporte técnico, mantenimiento preventivo y correctivo de equipos de cómputo. Atención y soporte remoto mediante call center técnico.',
  ),
  (
    'Infraestructura y Redes',
    'Diseño, instalación y configuración de redes. Gestión de sistemas y servidores, incluyendo configuración y reparación de impresoras.',
  ),
  (
    'Desarrollo de Software Propio',
    'Programación y desarrollo de software personalizado, aplicaciones, páginas web y herramientas digitales.',
  ),
];

const _innovation = <_Card>[
  (
    'Servicio de escritorio Rot-Vag',
    'Plataforma tecnológica desarrollada desde cero para ofrecer un servicio más flexible y moderno. El conocimiento y la atención están centralizados.',
  ),
  (
    'Cultura de Prevención y Educación',
    'No solo solucionamos fallas, también enseñamos al usuario el porqué de los problemas para evitar que se repitan. Cada enseñanza reduce un fallo.',
  ),
  (
    'Gamificación y Auditoría Humana',
    'Convertimos el soporte en un juego serio con insignias para técnicos y auditamos los procesos humanos (comunicación, desorganización) para corregir errores de raíz.',
  ),
];

class _Plan {
  const _Plan({
    required this.name,
    required this.audience,
    this.price,
    this.features = const [],
    this.blurb,
    this.planKey,
    this.cta,
  });
  final String name, audience;
  final String? price, blurb, planKey, cta;
  final List<String> features;
}

const _plans = <_Plan>[
  _Plan(
    planKey: 'rotundo-digital',
    name: 'Rotundo Digital',
    audience: 'Para hogares y usuarios individuales',
    price: r'$39.900 COP / mes',
    features: [
      'Soporte técnico remoto ilimitado',
      'Diagnóstico continuo',
      'Eliminación de virus y optimización básica',
      'Acompañamiento humano y educativo',
    ],
    cta: 'Quiero este plan',
  ),
  _Plan(
    planKey: 'vagabundo-digital',
    name: 'Vagabundo Digital',
    audience: 'Para usuarios exigentes',
    price: r'$69.900 COP / mes',
    features: [
      'Todo el plan Rotundo Digital',
      'Mantenimiento preventivo remoto trimestral',
      '1 visita presencial anual (Bogotá)',
      'Atención prioritaria',
      'Educación preventiva personalizada',
    ],
    cta: 'Quiero este plan',
  ),
  _Plan(
    planKey: 'rotundo-vagabundo',
    name: 'Rotundo Vagabundo',
    audience: 'Para usuarios exigentes',
    price: r'$99.900 COP / mes',
    features: [
      'Todo el plan Vagabundo Digital',
      'Mantenimiento preventivo de impresora',
      '4 visitas presenciales anuales (Bogotá)',
      'Educación de asesoria para tecnologia',
    ],
    cta: 'Quiero este plan',
  ),
  _Plan(
    planKey: 'rot-vag-empresarial',
    name: 'Rot-Vag Empresarial',
    audience: 'Para negocios y empresas',
    blurb: '¿Necesitas saber sobre los planes para empresas?, ¡no dudes en contactarnos!',
    cta: 'Hablemos',
  ),
  _Plan(
    planKey: 'otros-vagabundos-soporte',
    name: 'Otros Vagabundos',
    audience: 'General',
    price: r'Desde $30.000 COP',
    features: [
      'Asesoria tecnica en tecnologia',
      'Instalacion Sistema Operativo',
      'instalacion de programas',
      'Correcciones en equipos',
      'Limpieza interna de equipos',
      'Mantenimiento cuarto de IT',
    ],
  ),
  _Plan(
    planKey: 'otros-vagabundos-instalaciones',
    name: 'Otros Vagabundos',
    audience: 'General',
    price: r'Desde $30.000 COP',
    features: [
      'Instalacion de impresoras',
      'Instalacion de camaras',
      'Configuracion de servidores',
      'Creacion de programas y aplicaciones',
      'Redes e internet',
      'Limpieza interna de impresoras',
    ],
  ),
];

class LandingPage extends ConsumerStatefulWidget {
  const LandingPage({super.key});
  @override
  ConsumerState<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends ConsumerState<LandingPage> {
  final _keys = {
    for (final k in ['esencia', 'servicios', 'innovacion', 'planes'])
      k: GlobalKey(),
  };

  void _scrollTo(String key) {
    final ctx = _keys[key]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  double _hPad(BuildContext c) =>
      (MediaQuery.sizeOf(c).width * 0.10).clamp(20.0, 160.0);

  Widget _section({
    Key? key,
    required String title,
    String? intro,
    required Widget body,
    bool surface = false,
    bool dark = false,
  }) {
    final t = Theme.of(context).textTheme;
    return Container(
      key: key,
      width: double.infinity,
      color: dark ? AppColors.primary : (surface ? Colors.white : null),
      padding: EdgeInsets.symmetric(horizontal: _hPad(context), vertical: 60),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              SectionTitle(
                title,
                color: dark ? Colors.white : AppColors.primary,
                underline: dark ? Colors.white : AppColors.accent,
              ),
              if (intro != null)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Text(
                      intro,
                      textAlign: TextAlign.center,
                      style: t.bodyLarge?.copyWith(
                        color: dark ? AppColors.textLight : AppColors.text,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 40),
              body,
            ],
          ),
        ),
      ),
    );
  }

  Widget _cards(List<_Card> items) => Wrap(
    spacing: 30,
    runSpacing: 30,
    alignment: WrapAlignment.center,
    children: [
      for (final (title, body) in items)
        ServiceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(body),
            ],
          ),
        ),
    ],
  );

  Widget _planCard(_Plan p) {
    final t = Theme.of(context).textTheme;
    final prices = ref.watch(planPricesProvider).value;
    final price = p.planKey == null
        ? p.price
        : p.planKey == 'rot-vag-empresarial'
        ? null
        : p.planKey!.startsWith('otros-vagabundos-')
        ? 'Desde \$${prices?[p.planKey] ?? 30000} COP'
        : '\$${prices?[p.planKey] ?? 39900} COP / mes';
    return ServiceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            p.name,
            style: t.titleLarge?.copyWith(
              color: AppColors.accent,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(p.audience, style: t.bodySmall),
          if (price != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 15),
              child: Text(
                price,
                style: t.headlineSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          if (p.blurb != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(p.blurb!),
            ),
          for (final f in p.features)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('✔  $f'),
            ),
          if (p.cta != null) ...[
            const SizedBox(height: 16),
            Center(
              child: FilledButton(
                onPressed: () => context.push('/contacto?plan=${p.planKey}'),
                child: Text(p.cta!),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: const BrandLogo(height: 80),
        actions: [
          if (MediaQuery.sizeOf(context).width >= 900) ...[
            for (final e in const {
              'esencia': 'Nuestra Esencia',
              'servicios': 'Servicios',
              'innovacion': 'Innovación',
              'planes': 'Planes',
            }.entries)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => _scrollTo(e.key),
                child: Text(e.value),
              ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => context.go('/login'),
              child: const Text('Acceso'),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 16),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => context.push('/contacto'),
                child: const Text('Contacto'),
              ),
            ),
          ] else
            PopupMenuButton<String>(
              icon: const Icon(Icons.menu),
              onSelected: (v) {
                if (v == 'login') {
                  context.go('/login');
                } else if (v == 'contacto') {
                  context.push('/contacto');
                } else {
                  _scrollTo(v);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'esencia', child: Text('Nuestra Esencia')),
                PopupMenuItem(value: 'servicios', child: Text('Servicios')),
                PopupMenuItem(value: 'innovacion', child: Text('Innovación')),
                PopupMenuItem(value: 'planes', child: Text('Planes')),
                PopupMenuItem(value: 'contacto', child: Text('Contacto')),
                PopupMenuItem(value: 'login', child: Text('Acceso al equipo')),
              ],
            ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: _hPad(context),
                    vertical: 100,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, AppColors.brandDeep],
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Rebeldía con Propósito, Tecnología con Corazón.',
                        textAlign: TextAlign.center,
                        style: t.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 900),
                        child: Text(
                          'Somos una empresa de soporte tecnológico con innovación y humanidad.',
                          textAlign: TextAlign.center,
                          style: t.headlineSmall?.copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 30),
                      FilledButton(
                        onPressed: () => context.push('/contacto'),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Text('Quiero un Soporte Humano y Confiable'),
                        ),
                      ),
                    ],
                  ),
                ),
                _section(
                  key: _keys['esencia'],
                  title: 'Nuestra Esencia: Rebeldes con Propósito.',
                  intro: 'Rotundos Vagabundos nació para romper el molde. Somos mas que un movimiento impulsado por la idea más humana: querer ser felices haciendo lo que amamos, no somos una empresa de "números y métricas vacías", somos un aliado que transforma la experiencia de la tecnología.',
                  body: _cards(_values),
                ),
                _section(
                  key: _keys['servicios'],
                  surface: true,
                  title: 'Servicios: Soluciones Integrales y Acceso Continuo.',
                  intro: 'Brindamos soluciones tecnológicas integrales, desde el soporte técnico hasta el desarrollo de software personalizado. Nuestro compromiso es garantizar sistemas confiables y colaboradores satisfechos.',
                  body: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cards(_services),
                      const SizedBox(height: 24),
                      Text(
                        'Implementación del Modelo de Suscripción',
                        style: t.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Implementamos un sistema de membresía mensual para hogares y empresas. Esto garantiza acompañamiento continuo, soporte remoto o presencial, y mantenimiento preventivo sin complicaciones.',
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => _scrollTo('planes'),
                        child: const Text('Ver Planes y Contratar'),
                      ),
                    ],
                  ),
                ),
                _section(
                  key: _keys['innovacion'],
                  title: 'Nuestra Innovación: Transformando la Experiencia Tecnológica.',
                  intro: 'Nuestra innovación es humana, práctica y viva. No buscamos solo "hacer soporte técnico"; buscamos transformar la experiencia de la tecnología para el bienestar.',
                  body: _cards(_innovation),
                ),
                _section(
                  key: _keys['planes'],
                  surface: true,
                  title: 'Planes de Membresía',
                  intro: 'No vendemos arreglos aislados. Creamos relaciones de confianza para que la tecnología deje de ser un problema y vuelva a ser una herramienta confiable en tu día a día.',
                  body: Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [for (final p in _plans) _planCard(p)],
                  ),
                ),
                _section(
                  dark: true,
                  title: '¡Seamos Aliados! Honestidad, Inclusión y Calidad.',
                  intro: 'Estamos comprometidos con la Inclusión Laboral, fomentando que al menos el 40% del personal esté conformado por mujeres y/o integrantes de grupos con baja representación. ¡Valoramos la actitud y el conocimiento sobre el título!.',
                  body: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => context.push('/contacto'),
                          icon: const Icon(Icons.mail_outline),
                          label: const Text('Ir al formulario de contacto'),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  color: AppColors.primary,
                  padding: EdgeInsets.symmetric(
                    horizontal: _hPad(context),
                    vertical: 40,
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '© ® 2025 Rotundos Vagabundos, Servicios Técnicos y Soluciones Digitales.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white),
                      ),
                      const Text(
                        'Ubicación: Bogotá.',
                        style: TextStyle(color: Colors.white),
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        runAlignment: WrapAlignment.center,
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => launchUrl(
                              Uri.parse(
                                'https://maps.app.goo.gl/R49tW6H2NCWWLG697',
                              ),
                              mode: LaunchMode.externalApplication,
                            ),
                            child: const Text('Sede principal'),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () =>
                                context.push('/trabaje-con-nosotros'),
                            child: const Text('Trabaje con nosotros'),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => context.push('/legal/privacidad'),
                            child: const Text('Política de Privacidad'),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => context.push('/legal/terminos'),
                            child: const Text('Términos de Servicio'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const FloatingMascot(),
        ],
      ),
    );
  }
}
