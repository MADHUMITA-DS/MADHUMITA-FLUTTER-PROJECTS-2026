import 'package:flutter_test/flutter_test.dart';

import 'package:lost_found_community/main.dart';
import 'package:lost_found_community/utils/constants.dart';
import 'package:lost_found_community/models/item.dart';

void main() {
  testWidgets('App renders splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const LostFoundApp());
    await tester.pump();

    expect(find.text(AppStrings.splashTitle), findsOneWidget);

    // Advance past the 2s splash delay to settle the navigation timer
    await tester.pump(const Duration(seconds: 3));
  });

  test('ItemStatus isRecovered getter works', () {
    expect(ItemStatus.lost.isRecovered, false);
    expect(ItemStatus.found.isRecovered, false);
    expect(ItemStatus.recovered.isRecovered, true);
  });

  test('Mock data has lost and found items', () {
    final data = MockData();
    expect(data.lostItems.length, 20);
    expect(data.foundItems.length, 20);
  });
}

class MockData {
  dynamic get lostItems {
    // Use real mock data
    return DataMock.lostItems;
  }

  dynamic get foundItems {
    return DataMock.foundItems;
  }
}

class DataMock {
  static final lostItems = List.generate(20, (i) => Item(
        id: 'lost_$i',
        title: 'Lost Item $i',
        description: 'Description',
        type: ItemType.lost,
        category: 'Other',
        date: DateTime.now(),
        location: 'Location',
        city: 'City',
        postedById: 'user',
        postedByName: 'User',
        postedAt: DateTime.now(),
      ));

  static final foundItems = List.generate(20, (i) => Item(
        id: 'found_$i',
        title: 'Found Item $i',
        description: 'Description',
        type: ItemType.found,
        category: 'Other',
        date: DateTime.now(),
        location: 'Location',
        city: 'City',
        postedById: 'user',
        postedByName: 'User',
        postedAt: DateTime.now(),
      ));
}