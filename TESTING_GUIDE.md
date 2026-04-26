# Testing Suggestions for Food Express

To ensure a robust application, follow these testing patterns.

## 1. Unit Tests
Create unit tests for your models and services.

**Example Model Test (`test/models/menu_item_test.dart`):**
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:food_express/models/menu_item_model.dart';

void main() {
  group('MenuItem Model', () {
    test('should convert from JSON correctly', () {
      final json = {'id': '1', 'name': 'Burger', 'price': 500.0};
      final item = MenuItem.fromJson(json);
      expect(item.name, 'Burger');
      expect(item.price, 500.0);
    });
  });
}
```

## 2. Widget Tests
Test your standardized UI components to ensure they render correctly across states.

**Example Widget Test (`test/core/widgets/loading_state_test.dart`):**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_express/core/widgets/loading_state.dart';

void main() {
  testWidgets('LoadingState shows message', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LoadingState(message: 'Loading...')),
    ));

    expect(find.text('Loading...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
```

## 3. Integration Tests
Test full user flows (e.g., Login -> Browse -> Add to Cart).

## Recommended Commands
- Run all tests: `flutter test`
- Generate coverage: `flutter test --coverage`
- View coverage: `genhtml coverage/lcov.info -o coverage/html` (requires lcov)
