import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Debts/domain/debt.dart';
import 'package:kairos/layers/functional/Debts/domain/debt_draft.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

void main() {
  const openDebt = Debt(
    id: 'debt-1',
    personId: 'person-1',
    personName: 'Camille',
    amountCents: 1250,
    direction: DebtDirection.iOwe,
    reason: 'Booster',
    createdOn: '2026-12-01',
  );

  group('Debt.fromJson', () {
    test('reads a labelled debt row', () {
      final debt = Debt.fromJson({
        'id': 'debt-2',
        'ownerId': 'member-id',
        'personId': 'person-2',
        'personName': 'Lou',
        'amountCents': 500,
        'direction': 'owed-to-me',
        'reason': 'Prêt',
        'purchaseId': null,
        'saleId': null,
        'stockItemId': null,
        'createdOn': '2026-11-30',
        'settledOn': '2026-12-02',
        'stockItemProductName': null,
      });

      expect(
        debt,
        const Debt(
          id: 'debt-2',
          personId: 'person-2',
          personName: 'Lou',
          amountCents: 500,
          direction: DebtDirection.owedToMe,
          reason: 'Prêt',
          createdOn: '2026-11-30',
          settledOn: '2026-12-02',
        ),
      );
    });
  });

  group('describeBalance', () {
    test('says settled when the balance is zero', () => expect(describeBalance(0), 'soldé'));

    test('says what I owe for a negative balance', () => expect(describeBalance(-1200), 'Je dois ${formatEuros(1200)}'));

    test('says what is owed to me for a positive balance', () => expect(describeBalance(350), 'On me doit ${formatEuros(350)}'));

    test('picks the tone from the sign', () {
      expect(balanceToneOf(0), BalanceTone.neutral);
      expect(balanceToneOf(1), BalanceTone.positive);
      expect(balanceToneOf(-1), BalanceTone.negative);
    });
  });

  group('debt descriptions', () {
    test('describes an open debt with the raw creation date', () {
      expect(describeOpenDebtHeading(openDebt), 'Camille · Je dois');
      expect(describeOpenDebtDetail(openDebt), 'Booster · 2026-12-01');
    });

    test('describes a settled debt on one line', () {
      const settledDebt = Debt(
        id: 'debt-3',
        personId: 'person-1',
        personName: 'Camille',
        amountCents: 1250,
        direction: DebtDirection.owedToMe,
        reason: 'Booster',
        createdOn: '2026-12-01',
        settledOn: '2026-12-05',
      );

      expect(describeSettledDebt(settledDebt), 'Camille · On me doit ${formatEuros(1250)} · Booster · réglée le 2026-12-05');
    });
  });

  group('buildDebtDraft', () {
    DebtDraftOutcome draftWith({String? personId = 'person-1', String amountText = '12,50', String reasonText = ' Booster '}) =>
        buildDebtDraft(personId: personId, direction: DebtDirection.iOwe, amountText: amountText, reasonText: reasonText, createdOn: '2026-12-18');

    String? errorMessageOf(DebtDraftOutcome outcome) => switch (outcome) {
          RejectedDebtDraft(:final errorMessage) => errorMessage,
          AcceptedDebtDraft() => null,
        };

    test('requires a person first', () => expect(errorMessageOf(draftWith(personId: null, amountText: '', reasonText: '')), 'Choisissez une personne.'));

    test('refuses an unreadable or zero amount', () {
      expect(errorMessageOf(draftWith(amountText: 'abc')), 'Le montant est invalide.');
      expect(errorMessageOf(draftWith(amountText: '0')), 'Le montant est invalide.');
      expect(errorMessageOf(draftWith(amountText: '')), 'Le montant est invalide.');
    });

    test('requires a reason', () => expect(errorMessageOf(draftWith(reasonText: '   ')), 'Le motif est obligatoire.'));

    test('builds the request body with a trimmed reason', () {
      final outcome = draftWith();

      expect(outcome, isA<AcceptedDebtDraft>());
      expect((outcome as AcceptedDebtDraft).draft.toJson(), {
        'personId': 'person-1',
        'amountCents': 1250,
        'direction': 'i-owe',
        'reason': 'Booster',
        'createdOn': '2026-12-18',
      });
    });
  });
}
