import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:kairos/layers/functional/Settings/data/account_settings_repository.dart';
import 'package:kairos/layers/functional/Settings/domain/account_settings.dart';
import 'package:kairos/layers/functional/Settings/presentation/invitation_cubit.dart';

import '../../../../support/kairos_test_harness.dart';

void main() {
  AccountSettingsRepository repositoryAnsweringCode() => AccountSettingsRepository(
        buildTestDependencies(FakeKairosServer((request) => {'code': 'invitation-code', 'expiresAt': '2027-01-17T10:00:00.000Z'})).api,
      );

  final invitationLink = invitationLinkOf('invitation-code');

  blocTest<InvitationCubit, InvitationState>(
    'creates a new link and forgets the previous copy',
    build: () => InvitationCubit(repositoryAnsweringCode(), copyText: (copiedText) async {}),
    seed: () => const InvitationState(invitationLink: 'https://kairos.test/invitation/old', hasCopiedLink: true),
    act: (cubit) => cubit.createInvitation(),
    expect: () => [
      const InvitationState(invitationLink: 'https://kairos.test/invitation/old', isCreating: true),
      InvitationState(invitationLink: invitationLink),
    ],
  );

  blocTest<InvitationCubit, InvitationState>(
    'asks to select the link by hand when the clipboard refuses it',
    build: () => InvitationCubit(
      repositoryAnsweringCode(),
      copyText: (copiedText) async => throw PlatformException(code: 'clipboard-unavailable'),
    ),
    seed: () => InvitationState(invitationLink: invitationLink),
    act: (cubit) => cubit.copyInvitationLink(),
    expect: () => [InvitationState(invitationLink: invitationLink, errorMessage: InvitationCubit.copyFailureMessage)],
  );

  blocTest<InvitationCubit, InvitationState>(
    'confirms the copy and clears a previous error',
    build: () => InvitationCubit(repositoryAnsweringCode(), copyText: (copiedText) async {}),
    seed: () => InvitationState(invitationLink: invitationLink, errorMessage: InvitationCubit.copyFailureMessage),
    act: (cubit) => cubit.copyInvitationLink(),
    expect: () => [InvitationState(invitationLink: invitationLink, hasCopiedLink: true)],
  );
}
