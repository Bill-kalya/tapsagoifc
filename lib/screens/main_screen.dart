import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'about_screen.dart';
import 'auth_screen.dart' show ClubCrest;
import 'fixtures_screen.dart';
import 'gallery_screen.dart';
import 'home_screen.dart';
import 'officials_screen.dart';
import 'players_screen.dart';
import 'standings_screen.dart';

class _Page {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _Page(this.label, this.icon, this.activeIcon);
}

const _pages = [
  _Page('Chat', Icons.forum_outlined, Icons.forum),
  _Page('Squad', Icons.groups_outlined, Icons.groups),
  _Page('Officials', Icons.badge_outlined, Icons.badge),
  _Page('Fixtures', Icons.event_outlined, Icons.event),
  _Page('Table', Icons.leaderboard_outlined, Icons.leaderboard),
  _Page('Gallery', Icons.photo_library_outlined, Icons.photo_library),
  _Page('About', Icons.info_outline, Icons.info),
];

/// Page indexes, so other screens can link to a page by name.
class Pages {
  static const squad = 1, officials = 2, fixtures = 3, table = 4;
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  static const _wide = 900.0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;

  void _go(int index) {
    setState(() => _index = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) Navigator.pop(context);
  }

  Widget _page() {
    switch (_index) {
      case 0:
        return const HomeScreen();
      case 1:
        return const PlayersScreen();
      case 2:
        return const OfficialsScreen();
      case 3:
        return const FixturesScreen();
      case 4:
        return const StandingsScreen();
      case 5:
        return const GalleryScreen();
      default:
        return AboutScreen(onNavigate: _go);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= _wide;
      final gap = wide ? 20.0 : 12.0;
      final sidebar = Sidebar(index: _index, onNavigate: _go);
      return Scaffold(
        key: _scaffoldKey,
        drawer: wide
            ? null
            : Drawer(
                backgroundColor: Colors.transparent,
                elevation: 0,
                width: 300,
                child: SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: sidebar)),
              ),
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(gap, gap, gap, wide ? gap : 0),
            child: Stack(
              children: [
                Column(
                  children: [
                    _TopBar(wide: wide, onMenu: () => _scaffoldKey.currentState?.openDrawer()),
                    const _OfflineNotice(),
                    SizedBox(height: gap),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (wide) ...[
                            SizedBox(width: 290, child: sidebar),
                            SizedBox(width: gap),
                          ],
                          Expanded(
                            child: Padding(
                              // Pages end at the bottom bar's lower edge, so content only
                              // passes behind the glass, never below it.
                              padding: EdgeInsets.only(bottom: wide ? 0 : _BottomNav.margin),
                              // On phones the page runs under the floating bottom bar;
                              // the bottom padding tells lists to leave room for it.
                              child: MediaQuery(
                                data: MediaQuery.of(context).copyWith(
                                  padding: MediaQuery.paddingOf(context).copyWith(bottom: wide ? 0 : _BottomNav.space),
                                ),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: KeyedSubtree(key: ValueKey(_index), child: _page()),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!wide)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _BottomNav(
                      index: _index,
                      onSelect: _go,
                      onMore: () => _scaffoldKey.currentState?.openDrawer(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// The floating, rounded bar across the top: club identity and account.
class _TopBar extends StatelessWidget {
  final bool wide;
  final VoidCallback onMenu;

  const _TopBar({required this.wide, required this.onMenu});

  @override
  Widget build(BuildContext context) {
    return Glass(
      blur: true,
      radius: Radii.chrome,
      opacity: 0.5,
      padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 6),
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            if (!wide) IconButton(tooltip: 'Open menu', icon: const Icon(Icons.menu), onPressed: onMenu),
            ClubCrest(size: wide ? 38 : 34),
            const SizedBox(width: 10),
            Expanded(child: _ClubName(size: wide ? 22 : 21)),
            const _AccountButton(),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// The floating bar at the bottom with the pages people open every day.
class _BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onMore;

  const _BottomNav({required this.index, required this.onSelect, required this.onMore});

  static const _daily = [0, 3, 4, 1]; // Chat, Fixtures, Table, Squad

  /// Gap between the bar and the bottom of the screen.
  static const margin = 12.0;

  /// Room pages leave at the bottom so their last item clears the bar.
  static const space = 84.0;

  @override
  Widget build(BuildContext context) {
    final inMore = !_daily.contains(index);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: margin),
      child: Glass(
        blur: true,
        radius: Radii.chrome,
        opacity: 0.5,
        shadow: 1.3,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (final i in _daily)
                Expanded(
                  child: _NavButton(
                    icon: _pages[i].icon,
                    activeIcon: _pages[i].activeIcon,
                    label: _pages[i].label,
                    active: index == i,
                    onTap: () => onSelect(i),
                  ),
                ),
              Expanded(
                child: _NavButton(
                  icon: Icons.menu,
                  activeIcon: Icons.menu,
                  label: inMore ? _pages[index].label : 'More',
                  active: inMore,
                  onTap: onMore,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? Palette.blue : Palette.muted;
    return Semantics(
      selected: active,
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.panel),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: active ? glassTint(Palette.blue, 0.14) : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(active ? activeIcon : icon, color: color, size: 24),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontSize: 12, fontWeight: active ? FontWeight.w700 : FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClubName extends StatelessWidget {
  final double size;
  const _ClubName({required this.size});

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<FirestoreService>(context, listen: false);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.club(),
      builder: (context, snap) => Text(
        (snap.data?.data()?['name'] ?? '') as String,
        overflow: TextOverflow.ellipsis,
        style: display(size),
      ),
    );
  }
}

/// Appears under the top bar only when the device is offline.
class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    final online = Provider.of<ConnectivityService>(context).isOnline;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: online
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Glass(
                radius: 999,
                tint: Palette.red,
                opacity: 0.85,
                shadow: 0.6,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off, color: Colors.white, size: 16),
                    SizedBox(width: 8),
                    Text('Offline. Showing the last data loaded.',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
            ),
    );
  }
}

class _AccountButton extends StatelessWidget {
  const _AccountButton();

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final email = auth.currentUser?.email ?? '';
    return PopupMenuButton<String>(
      tooltip: 'Account',
      offset: const Offset(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.panel)),
      onSelected: (v) {
        if (v == 'out') auth.signOut();
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(email, style: const TextStyle(color: Palette.night, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(auth.isAdmin ? 'Club admin' : 'Member', style: const TextStyle(color: Palette.muted, fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'out',
          child: Row(children: [Icon(Icons.logout, size: 18), SizedBox(width: 10), Text('Sign out')]),
        ),
      ],
      child: InitialsAvatar(name: email, size: 38),
    );
  }
}

/// The floating panel beside the page: the club, its next match, its place
/// in the table, and the signed-in account. All of it comes from Firestore.
class Sidebar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onNavigate;

  const Sidebar({super.key, required this.index, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<FirestoreService>(context, listen: false);
    final auth = Provider.of<AuthService>(context);
    final email = auth.currentUser?.email ?? '';

    return Glass(
      blur: true,
      radius: Radii.chrome,
      opacity: 0.55,
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: db.club(),
        builder: (context, clubSnap) {
          final club = clubSnap.data?.data() ?? const {};
          final clubName = (club['name'] ?? '') as String;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              // Club header on a strip of pitch.
              SizedBox(
                height: 128,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: PitchPainter()),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Palette.pitchDark.withValues(alpha: 0.92)],
                          stops: const [0.1, 0.85],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(clubName, style: display(30, color: Colors.white)),
                          if (club['motto'] != null)
                            Text(club['motto'],
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Every page of the app.
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
                child: Column(
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      _SideNavItem(page: _pages[i], active: i == index, onTap: () => onNavigate(i)),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 18, endIndent: 18),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _NextMatch(onOpen: () => onNavigate(Pages.fixtures)),
                    const SizedBox(height: 14),
                    _TablePosition(clubName: clubName, onOpen: () => onNavigate(Pages.table)),
                    const SizedBox(height: 22),
                    const Divider(height: 1),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        InitialsAvatar(name: email, size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(email,
                                  overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(auth.isAdmin ? 'Club admin' : 'Member',
                                  style: const TextStyle(color: Palette.muted, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: auth.signOut,
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  final _Page page;
  final bool active;
  final VoidCallback onTap;

  const _SideNavItem({required this.page, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? Palette.blue : Palette.night;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: active ? glassTint(Palette.blue, 0.14) : Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.control),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.control),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(active ? page.activeIcon : page.icon, color: active ? Palette.blue : Palette.muted, size: 22),
                const SizedBox(width: 14),
                Text(page.label,
                    style:
                        TextStyle(color: color, fontSize: 16, fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NextMatch extends StatelessWidget {
  final VoidCallback onOpen;
  const _NextMatch({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<FirestoreService>(context, listen: false);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.fixtures(),
      builder: (context, snap) {
        final now = DateTime.now();
        final upcoming = (snap.data?.docs ?? [])
            .map((d) => d.data())
            .where((f) => (f['kickoff'] as Timestamp?)?.toDate().isAfter(now) ?? false)
            .toList();
        final next = upcoming.isEmpty ? null : upcoming.first;
        return _SideCard(
          title: 'Next match',
          onTap: onOpen,
          child: next == null
              ? const Text('No upcoming matches yet.', style: TextStyle(color: Palette.muted))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(next['match'] ?? '', style: display(20)),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('EEE d MMM, h:mm a').format((next['kickoff'] as Timestamp).toDate()),
                      style: const TextStyle(color: Palette.muted),
                    ),
                    Text(next['venue'] ?? '', style: const TextStyle(color: Palette.muted)),
                  ],
                ),
        );
      },
    );
  }
}

class _TablePosition extends StatelessWidget {
  final String clubName;
  final VoidCallback onOpen;
  const _TablePosition({required this.clubName, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<FirestoreService>(context, listen: false);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.standings(),
      builder: (context, snap) {
        final rows = (snap.data?.docs ?? []).map((d) => d.data()).toList()..sort(compareStandings);
        final pos = rows.indexWhere((r) => (r['team'] ?? '').toString().toLowerCase() == clubName.toLowerCase());
        return _SideCard(
          title: 'League position',
          onTap: onOpen,
          child: pos < 0
              ? const Text('Not in the table yet.', style: TextStyle(color: Palette.muted))
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${pos + 1}', style: display(44, color: pos == 0 ? Palette.pitch : Palette.night)),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('of ${rows.length}', style: const TextStyle(color: Palette.muted)),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${rows[pos]['points'] ?? 0} pts', style: display(20)),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _SideCard extends StatelessWidget {
  final String title;
  final Widget child;
  final VoidCallback onTap;

  const _SideCard({required this.title, required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(Radii.panel),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.panel),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Palette.muted, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
