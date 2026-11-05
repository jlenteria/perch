import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_info.dart';
import '../../core/models/tv_app.dart';
import '../../core/models/tv_brand.dart';
import '../../core/models/tv_platform.dart';
import '../../core/theme/perch_theme.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/perch_notice.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/signal_badge.dart';
import '../../platforms/platform_ports.dart';
import '../../platforms/platform_registry.dart';
import '../support/support_screen.dart';
import 'about_screen_view_model.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AboutScreenViewModel>(
      create: (_) => AboutScreenViewModel()..load(),
      child: const _AboutView(),
    );
  }
}

class _AboutView extends StatelessWidget {
  const _AboutView();

  Future<void> _copyEmail(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: AppInfo.supportEmail));
    if (!context.mounted) return;
    showNotice(
      context,
      const PerchNotice(
        title: 'Email address copied',
        tone: NoticeTone.success,
      ),
    );
  }

  void _openSupport(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SupportScreen()));
  }

  void _openLicences(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: AppInfo.listingTitle,
      applicationVersion: context
          .read<AboutScreenViewModel>()
          .info
          ?.displayVersion,
      applicationIcon: Image.asset(
        AppInfo.logoAsset,
        width: 48,
        height: 48,
        semanticLabel: AppInfo.name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewModel = context.watch<AboutScreenViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: CircleIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        leadingWidth: 64,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 28, 18, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: Entrance.stagger([
                _Hero(versionLabel: viewModel.versionLabel),
                const SectionLabel('What it does'),
                const _WhatItDoes(),
                SectionLabel(
                  'Supported TVs & ports',
                  trailing: Text(
                    '${TvPlatform.values.length} platforms',
                    style: const TextStyle(
                      fontSize: 12,
                      color: PerchColors.textFaint,
                    ),
                  ),
                ),
                for (final platform in TvPlatform.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PlatformCard(
                      platform: platform,
                      initiallyExpanded: platform == TvPlatform.vidaa,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  'Only the control ports are probed during a scan. If a TV is '
                  'not found, check that your router does not isolate Wi-Fi '
                  'clients from each other.',
                  style: theme.textTheme.bodySmall,
                ),
                const SectionLabel('Privacy'),
                const _PrivacyCard(),
                const SectionLabel('Contact'),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    'Questions, bug reports or feature requests are welcome by email.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: PerchColors.textMuted,
                    ),
                  ),
                ),
                _LinkCard(
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                    leading: const _LinkIcon(
                      icon: Icons.mail_outline_rounded,
                      color: PerchColors.primarySoft,
                    ),
                    title: const SelectableText(
                      AppInfo.supportEmail,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Copy',
                          style: TextStyle(
                            fontSize: 13,
                            color: PerchColors.textMuted,
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(
                          Icons.copy_rounded,
                          size: 17,
                          color: PerchColors.textMuted,
                        ),
                      ],
                    ),
                    onTap: () => _copyEmail(context),
                  ),
                ),
                const SizedBox(height: 12),
                _LinkCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                        leading: const _LinkIcon(
                          icon: Icons.favorite_rounded,
                          color: Color(0xFFF472B6),
                        ),
                        title: const Text(
                          'Support the project',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openSupport(context),
                      ),
                      const Divider(indent: 14, endIndent: 14),
                      ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                        leading: const _LinkIcon(
                          icon: Icons.description_outlined,
                          color: PerchColors.textMuted,
                        ),
                        title: const Text(
                          'Open-source licences',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openLicences(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  '${AppInfo.name} · ${viewModel.versionLabel}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: PerchColors.textFaint,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.versionLabel});

  final String versionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: PerchColors.primary.withValues(alpha: 0.45),
                blurRadius: 36,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Image.asset(
              AppInfo.logoAsset,
              width: 92,
              height: 92,
              semanticLabel: AppInfo.name,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(AppInfo.name, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 2),
        Text(
          AppInfo.category.toUpperCase(),
          style: PerchStyle.eyebrow.copyWith(color: PerchColors.primarySoft),
        ),
        const SizedBox(height: 8),
        Text(
          AppInfo.tagline,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: PerchColors.textMuted,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        SignalBadge(
          label: versionLabel,
          color: PerchColors.primarySoft,
          mono: true,
        ),
      ],
    );
  }
}

class _WhatItDoes extends StatelessWidget {
  const _WhatItDoes();

  static const _facts = [
    ('No cloud', 'Local network only'),
    ('No account', 'Nothing to sign up for'),
    ('No tracking', 'No analytics or ads'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: PerchStyle.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Discovers TVs on your local Wi-Fi and controls them directly, '
              'without accounts, cloud services or internet access. This device '
              'and the TV must be on the same network.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const Divider(),
          LayoutBuilder(
            builder: (context, constraints) {
              // Three columns of two-word facts stop reading well once each
              // one is only a couple of words wide; stack them instead.
              if (constraints.maxWidth < 340) {
                return Column(
                  children: [
                    for (final (i, (title, detail)) in _facts.indexed) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      _fact(title, detail, horizontal: true),
                    ],
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  children: [
                    for (final (i, (title, detail)) in _facts.indexed) ...[
                      if (i > 0) const VerticalDivider(width: 1),
                      Expanded(child: _fact(title, detail)),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _fact(String title, String detail, {bool horizontal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: horizontal
          ? Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: PerchColors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    detail,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: PerchColors.textMuted,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: PerchColors.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: PerchColors.textMuted,
                  ),
                ),
              ],
            ),
    );
  }
}

class _PlatformCard extends StatelessWidget {
  const _PlatformCard({required this.platform, this.initiallyExpanded = false});

  final TvPlatform platform;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final controlPorts = PlatformRegistry.driverFor(
      platform,
    ).discoveryPorts.join(', ');
    final apps = TvApp.values.map((a) => a.label).join(' & ');
    final brands = [
      for (final brand in TvBrand.values)
        if (brand.fallbackPlatform == platform) brand.label,
    ];
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(PerchStyle.radiusCard),
      side: const BorderSide(color: PerchColors.border),
    );
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        shape: shape,
        collapsedShape: shape,
        backgroundColor: PerchColors.card,
        collapsedBackgroundColor: PerchColors.card,
        iconColor: PerchColors.textMuted,
        collapsedIconColor: PerchColors.textMuted,
        tilePadding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: PerchColors.online.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(
              color: PerchColors.online.withValues(alpha: 0.3),
            ),
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 17,
            color: PerchColors.online,
          ),
        ),
        title: Text(
          platform.label,
          style: const TextStyle(
            fontFamily: PerchFonts.display,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: PerchColors.text,
          ),
        ),
        subtitle: Text(
          'Control ports: $controlPorts',
          style: PerchStyle.mono.copyWith(fontSize: 11.5),
        ),
        children: [
          Container(
            decoration: BoxDecoration(
              color: PerchColors.canvas,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: PerchColors.hairline),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Column(
              children: [
                for (final port in PlatformPorts.forPlatform(platform))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 84,
                          child: Text(
                            '${port.protocol}/${port.port}',
                            style: PerchStyle.mono.copyWith(fontSize: 11.5),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            port.service,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: PerchColors.textBody,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (brands.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.business_rounded,
                  size: 15,
                  color: PerchColors.textFaint,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Known brands: ${brands.join(', ')}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: PerchColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.apps_rounded,
                size: 15,
                color: PerchColors.textFaint,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Opens $apps · speaks ${platform.transport}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: PerchColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: PerchStyle.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _LinkIcon(icon: Icons.shield_outlined, color: PerchColors.online),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stays on your network',
                      style: TextStyle(
                        fontFamily: PerchFonts.display,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: PerchColors.text,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'On-device storage only',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: PerchColors.online,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Everything stays on your network. The app stores your TV list and '
            'pairing tokens on this device only, and never sends data to a server.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PerchColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PerchStyle.radiusCard),
        side: const BorderSide(color: PerchColors.border),
      ),
      child: child,
    );
  }
}

class _LinkIcon extends StatelessWidget {
  const _LinkIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Icon(icon, size: 19, color: color),
    );
  }
}
