import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/data/account_settings_repository.dart';
import 'package:kairos/layers/functional/Settings/domain/account_settings.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

typedef ClipboardWriter = Future<void> Function(String copiedText);

Future<void> _copyToClipboard(String copiedText) => Clipboard.setData(ClipboardData(text: copiedText));

class InvitationState extends Equatable {
  const InvitationState({this.invitationLink, this.errorMessage, this.hasCopiedLink = false, this.isCreating = false});

  final String? invitationLink;
  final String? errorMessage;
  final bool hasCopiedLink;
  final bool isCreating;

  InvitationState copyWith({
    String? Function()? invitationLink,
    String? Function()? errorMessage,
    bool? hasCopiedLink,
    bool? isCreating,
  }) =>
      InvitationState(
        invitationLink: invitationLink == null ? this.invitationLink : invitationLink(),
        errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
        hasCopiedLink: hasCopiedLink ?? this.hasCopiedLink,
        isCreating: isCreating ?? this.isCreating,
      );

  @override
  List<Object?> get props => [invitationLink, errorMessage, hasCopiedLink, isCreating];
}

class InvitationCubit extends Cubit<InvitationState> {
  InvitationCubit(this._repository, {this._copyText = _copyToClipboard}) : super(const InvitationState());

  static const String creationFailureMessage = "Impossible de créer l'invitation.";
  static const String copyFailureMessage = 'Copie impossible : sélectionnez le lien pour le copier.';

  final AccountSettingsRepository _repository;
  final ClipboardWriter _copyText;

  Future<void> createInvitation() async {
    if (state.isCreating) return;
    emit(state.copyWith(isCreating: true, errorMessage: () => null, hasCopiedLink: false));
    try {
      final invitationCode = await _repository.createInvitationCode();
      if (!isClosed) emit(state.copyWith(isCreating: false, invitationLink: () => invitationLinkOf(invitationCode)));
    } on KairosApiFailure {
      if (!isClosed) emit(state.copyWith(isCreating: false, errorMessage: () => creationFailureMessage));
    }
  }

  Future<void> copyInvitationLink() async {
    final invitationLink = state.invitationLink;
    if (invitationLink == null) return;
    try {
      await _copyText(invitationLink);
      if (!isClosed) emit(state.copyWith(hasCopiedLink: true, errorMessage: () => null));
    } on PlatformException {
      if (!isClosed) emit(state.copyWith(hasCopiedLink: false, errorMessage: () => copyFailureMessage));
    }
  }
}
