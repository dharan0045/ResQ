import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:disaster_ai/main.dart';

void main() {
  testWidgets(
    'splash transitions to chat and returns filtered local guidance',
    (WidgetTester tester) async {
      await tester.pumpWidget(const ResQApp(enableNativeInference: false));
      expect(find.text('ResQ'), findsOneWidget);
      expect(find.text('I am ResQ. Ask your questions.'), findsNothing);

      await tester.pump(const Duration(milliseconds: 2499));
      expect(find.text('I am ResQ. Ask your questions.'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('I am ResQ. Ask your questions.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('resq-message-input')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('resq-send-button')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('resq-message-input')),
        'What is the water survival minimum per day?',
      );
      await tester.tap(find.byKey(const ValueKey<String>('resq-send-button')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Absolute Survival Minimum (Water)'),
        findsOneWidget,
      );
      expect(find.textContaining('Phase 1 (Cyclone Watch)'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey<String>('resq-message-input')),
        'How are you?',
      );
      await tester.tap(find.byKey(const ValueKey<String>('resq-send-button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Local AI is unavailable'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('resq-message-input')),
        'medical',
      );
      await tester.tap(find.byKey(const ValueKey<String>('resq-send-button')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('I could not find a matching local protocol'),
        findsNothing,
      );
    },
  );
}
