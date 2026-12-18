import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kairos/layers/functional/Deliveries/domain/deliveries.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:url_launcher/url_launcher.dart';

enum _CopyOutcome { copied, failed }

class TrackingReferenceView extends StatefulWidget {
  const TrackingReferenceView({super.key, required this.trackingReference});

  final String? trackingReference;

  @override
  State<TrackingReferenceView> createState() => _TrackingReferenceViewState();
}

class _TrackingReferenceViewState extends State<TrackingReferenceView> {
  _CopyOutcome? _copyOutcome;

  Future<void> _copy(String trackingReference) async {
    try {
      await Clipboard.setData(ClipboardData(text: trackingReference));
      if (mounted) setState(() => _copyOutcome = _CopyOutcome.copied);
    } on PlatformException {
      if (mounted) setState(() => _copyOutcome = _CopyOutcome.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trackingReference = widget.trackingReference;
    if (trackingReference == null) {
      return const Text('—', style: TextStyle(color: KairosColors.secondaryText));
    }
    if (isTrackingUrl(trackingReference)) {
      return InkWell(
        onTap: () => launchUrl(Uri.parse(trackingReference), mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            trackingReference,
            style: const TextStyle(color: KairosColors.primary, decoration: TextDecoration.underline, decorationColor: KairosColors.primary),
          ),
        ),
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        SelectableText(trackingReference),
        IconButton(
          tooltip: 'Copier la référence de suivi',
          visualDensity: VisualDensity.compact,
          iconSize: 18,
          icon: Icon(_copyOutcome == _CopyOutcome.copied ? Icons.check : Icons.content_copy),
          onPressed: () => _copy(trackingReference),
        ),
        if (_copyOutcome != null)
          Text(
            _copyOutcome == _CopyOutcome.copied ? 'Copiée' : 'Copie impossible',
            style: const TextStyle(fontSize: 12, color: KairosColors.secondaryText),
          ),
      ],
    );
  }
}
