import 'package:flutter/material.dart';

import '../widgets/people_page.dart';

class PlayersScreen extends StatelessWidget {
  const PlayersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PeoplePage(
      collection: 'players',
      title: 'Squad',
      subtitle: 'players registered with the club',
      noun: 'player',
      field: 'position',
      fieldLabel: 'Position',
      fieldOptions: ['Goalkeeper', 'Defender', 'Midfielder', 'Forward'],
      icon: Icons.sports_soccer,
    );
  }
}
