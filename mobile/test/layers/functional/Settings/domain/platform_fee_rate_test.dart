import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

void main() {
  group('parseFeePercentInput', () {
    test('reads comma and dot decimals, with or without the percent sign', () {
      expect(parseFeePercentInput('12,5'), 1250);
      expect(parseFeePercentInput('12.55 %'), 1255);
      expect(parseFeePercentInput('100'), 10000);
    });

    test('refuses more than 100 % and unreadable text', () {
      expect(parseFeePercentInput('101'), isNull);
      expect(parseFeePercentInput('douze'), isNull);
      expect(parseFeePercentInput('1,234'), isNull);
    });
  });

  group('formatFeePercentInput', () {
    test('drops useless decimals', () {
      expect(formatFeePercentInput(1250), '12,5');
      expect(formatFeePercentInput(1255), '12,55');
      expect(formatFeePercentInput(10000), '100');
      expect(formatFeePercentInput(5), '0,05');
      expect(formatFeePercentInput(0), '0');
    });
  });

  group('describePlatformFeeRate', () {
    test('shows the percentage alone without a fixed fee', () {
      expect(describePlatformFeeRate(feeBasisPoints: 1250, fixedFeeCents: 0), '12,5 %');
      expect(describePlatformFeeRate(feeBasisPoints: 0, fixedFeeCents: 0), '0 %');
    });

    test('adds the fixed fee in euros', () {
      expect(describePlatformFeeRate(feeBasisPoints: 500, fixedFeeCents: 30), '5 % + ${formatEuros(30)}');
    });
  });

  group('PlatformFeeRateTexts.fromRate', () {
    test('fills the form, leaving a zero fixed fee empty', () {
      expect(
        PlatformFeeRateTexts.fromRate(const PlatformFeeRate(id: 'rate-1', platform: 'Vinted', feeBasisPoints: 500, fixedFeeCents: 70)),
        const PlatformFeeRateTexts(platformText: 'Vinted', feePercentText: '5', fixedFeeText: '0,70'),
      );
      expect(
        PlatformFeeRateTexts.fromRate(const PlatformFeeRate(id: 'rate-2', platform: 'eBay', feeBasisPoints: 1290, fixedFeeCents: 0)),
        const PlatformFeeRateTexts(platformText: 'eBay', feePercentText: '12,9', fixedFeeText: ''),
      );
    });
  });

  group('buildPlatformFeeRateDraft', () {
    String? errorMessageOf(PlatformFeeRateDraftOutcome outcome) => switch (outcome) {
          RejectedPlatformFeeRateDraft(:final errorMessage) => errorMessage,
          AcceptedPlatformFeeRateDraft() => null,
        };

    test('requires a platform', () {
      expect(
        errorMessageOf(buildPlatformFeeRateDraft(const PlatformFeeRateTexts(platformText: '  ', feePercentText: '', fixedFeeText: ''))),
        'La plateforme est obligatoire.',
      );
    });

    test('refuses a commission outside 0 to 100 %', () {
      expect(
        errorMessageOf(buildPlatformFeeRateDraft(const PlatformFeeRateTexts(platformText: 'Vinted', feePercentText: '120', fixedFeeText: ''))),
        'La commission doit être un pourcentage entre 0 et 100.',
      );
    });

    test('refuses an unreadable fixed fee', () {
      expect(
        errorMessageOf(buildPlatformFeeRateDraft(const PlatformFeeRateTexts(platformText: 'Vinted', feePercentText: '5', fixedFeeText: 'x'))),
        'Le montant fixe est invalide.',
      );
    });

    test('treats empty amounts as zero and trims the platform', () {
      final outcome = buildPlatformFeeRateDraft(const PlatformFeeRateTexts(platformText: ' eBay ', feePercentText: '', fixedFeeText: ''));

      expect((outcome as AcceptedPlatformFeeRateDraft).draft.toJson(), {'platform': 'eBay', 'feeBasisPoints': 0, 'fixedFeeCents': 0});
    });

    test('builds the draft from typed texts', () {
      final outcome = buildPlatformFeeRateDraft(const PlatformFeeRateTexts(platformText: 'Vinted', feePercentText: '5 %', fixedFeeText: '0,70'));

      expect((outcome as AcceptedPlatformFeeRateDraft).draft, const PlatformFeeRateDraft(platform: 'Vinted', feeBasisPoints: 500, fixedFeeCents: 70));
    });
  });
}
