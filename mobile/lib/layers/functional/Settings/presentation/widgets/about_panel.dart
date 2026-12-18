import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/AppShell/app_version.dart';
import 'package:kairos/layers/technical/AppShell/server_address.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:url_launcher/url_launcher.dart';

typedef PageOpener = Future<bool> Function(Uri pageUri);

Future<bool> openPageInAppBrowser(Uri pageUri) => launchUrl(pageUri, mode: LaunchMode.inAppBrowserView);

class AboutPanel extends StatelessWidget {
  const AboutPanel({super.key, this.openPage = openPageInAppBrowser});

  final PageOpener openPage;

  @override
  Widget build(BuildContext context) => KairosPanel(
        title: 'À propos',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Kairos $appVersionName', style: TextStyle(color: KairosColors.secondaryText)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => openPage(kairosPageUri('/conditions-utilisation')),
                  child: const Text('Conditions d’utilisation'),
                ),
                TextButton(
                  onPressed: () => openPage(kairosPageUri('/confidentialite')),
                  child: const Text('Politique de confidentialité'),
                ),
              ],
            ),
          ],
        ),
      );
}
