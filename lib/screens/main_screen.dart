import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import 'home_screen.dart';
import 'players_screen.dart';
import 'officials_screen.dart';
import 'fixtures_screen.dart';
import 'standings_screen.dart';
import 'gallery_screen.dart';
import 'about_screen.dart';

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    HomeScreen(),
    PlayersScreen(),
    OfficialsScreen(),
    FixturesScreen(),
    StandingsScreen(),
    GalleryScreen(),
    AboutScreen(),
  ];

  final List<String> _appBarTitles = [
    'Club Chat',
    'Players',
    'Officials',
    'Fixtures',
    'Standings',
    'Gallery',
    'About Club'
  ];

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final connectivity = Provider.of<ConnectivityService>(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(_appBarTitles[_currentIndex]),
            if (!connectivity.isOnline) ...[
              SizedBox(width: 8),
              Icon(Icons.wifi_off, size: 16, color: Colors.orange),
            ],
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                if (!connectivity.isOnline)
                  Tooltip(
                    message: 'Offline Mode - Using cached data',
                    child: Icon(Icons.cloud_off, color: Colors.orange, size: 16),
                  ),
                SizedBox(width: 8),
                Text(
                  authService.currentUser?.email ?? '',
                  style: TextStyle(fontSize: 14),
                ),
                SizedBox(width: 8),
                Chip(
                  label: authService.isAdmin
                      ? Text('ADMIN', style: TextStyle(color: Colors.white, fontSize: 10))
                      : Text('MEMBER', style: TextStyle(color: Colors.white, fontSize: 10)),
                  backgroundColor: authService.isAdmin ? Colors.red : Colors.green,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () => authService.signOut(),
          ),
        ],
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: Color(0xFF007BFF),
          unselectedItemColor: Colors.grey,
          selectedLabelStyle: TextStyle(fontWeight: FontWeight.w500),
          items: [
            BottomNavigationBarItem(
              icon: Stack(
                children: [
                  Icon(Icons.chat),
                  if (!connectivity.isOnline)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Icon(Icons.wifi_off, size: 10, color: Colors.orange),
                    ),
                ],
              ),
              label: 'Chat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people),
              label: 'Players',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.badge),
              label: 'Officials',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.event),
              label: 'Fixtures',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.leaderboard),
              label: 'Standings',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.photo_library),
              label: 'Gallery',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.info),
              label: 'About',
            ),
          ],
        ),
      ),
      // PWA Install prompt (would be shown conditionally)
      persistentFooterButtons: [
        if (_showPWAInstallPrompt())
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            color: Colors.blue[50],
            child: Row(
              children: [
                Icon(Icons.install_desktop, color: Colors.blue),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Install Tapsagoi FC app for better experience',
                    style: TextStyle(fontSize: 14),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // PWA install logic
                  },
                  child: Text('INSTALL'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  bool _showPWAInstallPrompt() {
    // Logic to show PWA install prompt
    return false; // Implement based on your PWA install logic
  }
}