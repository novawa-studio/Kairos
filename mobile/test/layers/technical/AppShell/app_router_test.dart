import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/technical/AppShell/app_router.dart';
import 'package:kairos/layers/technical/AppShell/navigation_entries.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Session/session_user.dart';

void main() {
  const signedIn = SessionSignedIn(SessionUser(id: 'id', email: 'member@example.com', displayName: 'Member', isAdmin: false));

  test('keeps signed-out visitors on the sign in pages', () {
    expect(decideRedirect(const SessionSignedOut(), '/stock'), '/connexion');
    expect(decideRedirect(const SessionSignedOut(), '/connexion'), isNull);
    expect(decideRedirect(const SessionSignedOut(), '/invitation/abc'), isNull);
    expect(decideRedirect(const SessionSignedOut(), '/lier-novawa'), isNull);
  });

  test('sends signed-in members away from the sign in pages', () {
    expect(decideRedirect(signedIn, '/connexion'), '/');
    expect(decideRedirect(signedIn, '/invitation/abc'), '/');
    expect(decideRedirect(signedIn, '/chargement'), '/');
    expect(decideRedirect(signedIn, '/stock/abc'), isNull);
  });

  test('waits on the loading page while the session is restored', () {
    expect(decideRedirect(const SessionRestoring(), '/stock'), '/chargement');
    expect(decideRedirect(const SessionRestoring(), '/chargement'), isNull);
  });

  test('highlights the navigation entry of the current page', () {
    expect(isNavigationEntryActive('/', '/'), isTrue);
    expect(isNavigationEntryActive('/', '/stock'), isFalse);
    expect(isNavigationEntryActive('/stock', '/produits/abc'), isTrue);
    expect(isNavigationEntryActive('/reglages', '/reglages/correspondances'), isTrue);
  });
}
