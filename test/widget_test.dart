import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mine/core/providers/firebase_providers.dart';
import 'package:mine/main.dart';

void main() {
  testWidgets('signed-out users see login', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateChangesProvider.overrideWith(
            (ref) => Stream<User?>.value(null),
          ),
        ],
        child: const MineApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Login'), findsOneWidget);
  });
}
