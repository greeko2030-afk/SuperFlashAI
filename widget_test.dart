import 'package:flutter_test/flutter_test.dart';
import 'package:superflash/main.dart';

void main() {
  testWidgets('app starts', (tester) async {
    await tester.pumpWidget(const SuperflashApp());
    expect(find.text('Step 1 ready'), findsOneWidget);
  });
}
