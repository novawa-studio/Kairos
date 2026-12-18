import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Debts/domain/debt.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

class DebtDraft extends Equatable {
  const DebtDraft({
    required this.personId,
    required this.amountCents,
    required this.direction,
    required this.reason,
    required this.createdOn,
  });

  final String personId;
  final int amountCents;
  final DebtDirection direction;
  final String reason;
  final String createdOn;

  Map<String, Object> toJson() => {
        'personId': personId,
        'amountCents': amountCents,
        'direction': direction.code,
        'reason': reason,
        'createdOn': createdOn,
      };

  @override
  List<Object> get props => [personId, amountCents, direction, reason, createdOn];
}

sealed class DebtDraftOutcome {
  const DebtDraftOutcome();
}

class AcceptedDebtDraft extends DebtDraftOutcome {
  const AcceptedDebtDraft(this.draft);

  final DebtDraft draft;
}

class RejectedDebtDraft extends DebtDraftOutcome {
  const RejectedDebtDraft(this.errorMessage);

  final String errorMessage;
}

DebtDraftOutcome buildDebtDraft({
  required String? personId,
  required DebtDirection direction,
  required String amountText,
  required String reasonText,
  required String createdOn,
}) {
  if (personId == null) {
    return const RejectedDebtDraft('Choisissez une personne.');
  }
  final amountCents = parseEuroInput(amountText);
  if (amountCents == null || amountCents == 0) {
    return const RejectedDebtDraft('Le montant est invalide.');
  }
  final reason = reasonText.trim();
  if (reason.isEmpty) {
    return const RejectedDebtDraft('Le motif est obligatoire.');
  }
  return AcceptedDebtDraft(
    DebtDraft(personId: personId, amountCents: amountCents, direction: direction, reason: reason, createdOn: createdOn),
  );
}
