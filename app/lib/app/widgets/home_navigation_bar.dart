import 'package:flutter/material.dart';

import '../navigation/home_destination.dart';

/// Bottom navigation for phones, with a hairline on top.
class HomeNavigationBar extends StatelessWidget {
  final HomeDestination selected;
  final ValueChanged<HomeDestination> onSelect;

  const HomeNavigationBar({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(),
        NavigationBar(
          selectedIndex: selected.index,
          onDestinationSelected: (index) =>
              onSelect(HomeDestination.values[index]),
          destinations: [
            for (final destination in HomeDestination.values)
              NavigationDestination(
                icon: Icon(destination.icon),
                selectedIcon: Icon(destination.selectedIcon),
                label: destination.label,
              ),
          ],
        ),
      ],
    );
  }
}
