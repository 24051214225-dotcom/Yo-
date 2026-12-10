import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ayo_sewa_lapangan/widgets/faq_accordion.dart';

void main() {
  testWidgets('FAQ expands and collapses answers when tapped', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: FaqAccordion())),
      ),
    );

    const question = 'Berapa harga sewa lapangan futsal di AYO saat ini?';
    const answer =
        'Tarif normal mulai Rp100.000/jam di Nisrina Futsal Center dan Rp120.000/jam di Baskhara Futsal Arena.';

    expect(find.text(question), findsOneWidget);
    expect(find.text(answer), findsNothing);
    expect(find.byIcon(Icons.add), findsNWidgets(5));

    await tester.tap(find.text(question));
    await tester.pumpAndSettle();

    expect(find.text(answer), findsOneWidget);
    expect(find.byIcon(Icons.remove), findsOneWidget);

    await tester.tap(find.text(question));
    await tester.pumpAndSettle();

    expect(find.text(answer), findsNothing);
    expect(find.byIcon(Icons.add), findsNWidgets(5));
  });
}
