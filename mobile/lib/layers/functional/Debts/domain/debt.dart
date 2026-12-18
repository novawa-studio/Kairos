import 'package:equatable/equatable.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

enum DebtDirection {
  owedToMe('owed-to-me', 'On me doit'),
  iOwe('i-owe', 'Je dois');

  const DebtDirection(this.code, this.label);

  final String code;
  final String label;

  static DebtDirection fromCode(String? code) => values.firstWhere((direction) => direction.code == code, orElse: () => owedToMe);
}

class Debt extends Equatable {
  const Debt({
    required this.id,
    required this.personId,
    required this.personName,
    required this.amountCents,
    required this.direction,
    required this.reason,
    required this.createdOn,
    this.settledOn,
  });

  factory Debt.fromJson(Map<String, dynamic> json) => Debt(
        id: json['id'] as String,
        personId: json['personId'] as String,
        personName: json['personName'] as String? ?? '',
        amountCents: (json['amountCents'] as num).toInt(),
        direction: DebtDirection.fromCode(json['direction'] as String?),
        reason: json['reason'] as String? ?? '',
        createdOn: json['createdOn'] as String,
        settledOn: json['settledOn'] as String?,
      );

  final String id;
  final String personId;
  final String personName;
  final int amountCents;
  final DebtDirection direction;
  final String reason;
  final String createdOn;
  final String? settledOn;

  @override
  List<Object?> get props => [id, personId, personName, amountCents, direction, reason, createdOn, settledOn];
}

class DebtBalance extends Equatable {
  const DebtBalance({required this.personId, required this.personName, required this.balanceCents});

  factory DebtBalance.fromJson(Map<String, dynamic> json) => DebtBalance(
        personId: json['personId'] as String,
        personName: json['personName'] as String? ?? '',
        balanceCents: (json['balanceCents'] as num).toInt(),
      );

  final String personId;
  final String personName;
  final int balanceCents;

  @override
  List<Object> get props => [personId, personName, balanceCents];
}

class DebtsOverview extends Equatable {
  const DebtsOverview({required this.balances, required this.openDebts, required this.settledDebts});

  final List<DebtBalance> balances;
  final List<Debt> openDebts;
  final List<Debt> settledDebts;

  @override
  List<Object> get props => [balances, openDebts, settledDebts];
}

enum BalanceTone { neutral, positive, negative }

BalanceTone balanceToneOf(int balanceCents) => switch (balanceCents) {
      0 => BalanceTone.neutral,
      > 0 => BalanceTone.positive,
      _ => BalanceTone.negative,
    };

String describeBalance(int balanceCents) {
  if (balanceCents == 0) {
    return 'soldé';
  }
  final directionLabel = balanceCents < 0 ? DebtDirection.iOwe.label : DebtDirection.owedToMe.label;
  return '$directionLabel ${formatEuros(balanceCents.abs())}';
}

String describeOpenDebtHeading(Debt debt) => '${debt.personName} · ${debt.direction.label}';

String describeOpenDebtDetail(Debt debt) => '${debt.reason} · ${debt.createdOn}';

String describeSettledDebt(Debt debt) =>
    '${debt.personName} · ${debt.direction.label} ${formatEuros(debt.amountCents)} · ${debt.reason} · réglée le ${debt.settledOn ?? ''}';
