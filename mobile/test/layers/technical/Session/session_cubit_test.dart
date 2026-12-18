import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Session/session_store.dart';

import '../../../support/kairos_test_harness.dart';

const StoredSession storedMemberSession = StoredSession(accessToken: 'kairos_stored', user: testMember);

void main() {
  test('reopens the stored session and refreshes the member from the server', () async {
    final server = FakeKairosServer((request) => {...testMember.toJson(), 'displayName': 'Noé renommé'});
    final dependencies = buildTestDependencies(server);
    (dependencies.sessionStore as InMemorySessionStore).storedSession = storedMemberSession;
    final sessionCubit = dependencies.createSessionCubit();
    addTearDown(sessionCubit.close);

    await sessionCubit.restore();

    expect(sessionCubit.signedInUser?.displayName, 'Noé renommé');
    expect(dependencies.accessTokenHolder.accessToken, 'kairos_stored');
    expect(server.requestsTo('GET', '/api/auth/me'), hasLength(1));
  });

  test('keeps the stored session when the server cannot be reached', () async {
    final server = FakeKairosServer((request) => const FakeApiResponse(503, 'Indisponible'));
    final dependencies = buildTestDependencies(server);
    (dependencies.sessionStore as InMemorySessionStore).storedSession = storedMemberSession;
    final sessionCubit = dependencies.createSessionCubit();
    addTearDown(sessionCubit.close);

    await sessionCubit.restore();

    expect(sessionCubit.state, const SessionSignedIn(testMember));
  });

  test('signs out with a notice when the stored token is refused', () async {
    final server = FakeKairosServer((request) => const FakeApiResponse(401, 'Authentification requise'));
    final dependencies = buildTestDependencies(server);
    (dependencies.sessionStore as InMemorySessionStore).storedSession = storedMemberSession;
    final sessionCubit = dependencies.createSessionCubit();
    addTearDown(sessionCubit.close);

    await sessionCubit.restore();
    await Future<void>.delayed(Duration.zero);

    expect(sessionCubit.state, const SessionSignedOut(notice: SessionCubit.expiredNotice));
    expect((dependencies.sessionStore as InMemorySessionStore).storedSession, isNull);
    expect(dependencies.accessTokenHolder.accessToken, isNull);
  });

  blocTest<SessionCubit, SessionState>(
    'revokes the token and forgets the session on sign out',
    build: () {
      final server = FakeKairosServer((request) => null);
      return buildTestDependencies(server).createSessionCubit();
    },
    act: (sessionCubit) async {
      await sessionCubit.start(storedMemberSession);
      await sessionCubit.signOut();
    },
    expect: () => [const SessionSignedIn(testMember), const SessionSignedOut()],
  );

  test('starts signed out without a stored session', () async {
    final sessionCubit = buildTestDependencies(FakeKairosServer((request) => null)).createSessionCubit();
    addTearDown(sessionCubit.close);

    await sessionCubit.restore();

    expect(sessionCubit.state, const SessionSignedOut());
  });
}
