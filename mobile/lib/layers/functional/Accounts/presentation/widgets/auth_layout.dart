import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/AppShell/server_address.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.title, required this.children, this.showsLegalLinks = true});

  final String title;
  final List<Widget> children;
  final bool showsLegalLinks;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const KairosWordmark(),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 16),
                            ...children,
                          ],
                        ),
                      ),
                    ),
                    if (showsLegalLinks) const LegalLinks(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class KairosWordmark extends StatelessWidget {
  const KairosWordmark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Kairos',
        excludeSemantics: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/kairos-mark.png', width: 44, height: 44),
            const SizedBox(width: 12),
            const Text('kairos', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: KairosColors.text)),
          ],
        ),
      );
}

class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  Future<void> _openLegalPage(String path) =>
      launchUrl(kairosPageUri(path), mode: LaunchMode.inAppBrowserView);

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: 'Informations légales',
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(onPressed: () => _openLegalPage('/conditions-utilisation'), child: const Text('Conditions d’utilisation')),
              TextButton(onPressed: () => _openLegalPage('/confidentialite'), child: const Text('Politique de confidentialité')),
            ],
          ),
        ),
      );
}
