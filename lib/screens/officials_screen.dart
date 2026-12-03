import 'package:flutter/material.dart';

import '../widgets/people_page.dart';

class OfficialsScreen extends StatelessWidget {
  const OfficialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PeoplePage(
      collection: 'officials',
      title: 'Officials',
      subtitle: 'people running the club',
      noun: 'official',
      field: 'role',
      fieldLabel: 'Role',
      icon: Icons.badge_outlined,
    );
  }
}
