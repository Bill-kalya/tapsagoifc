import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/connectivity_service.dart';
import '../services/offline_service.dart';

class StandingsScreen extends StatefulWidget {
  @override
  _StandingsScreenState createState() => _StandingsScreenState();
}

class _StandingsScreenState extends State<StandingsScreen> {
  final List<TextEditingController> _teamControllers = [];
  final List<TextEditingController> _playedControllers = [];
  final List<TextEditingController> _wonControllers = [];
  final List<TextEditingController> _drawnControllers = [];
  final List<TextEditingController> _lostControllers = [];
  final List<TextEditingController> _goalsForControllers = [];
  final List<TextEditingController> _goalsAgainstControllers = [];

  @override
  void dispose() {
    for (final controller in _teamControllers) {
      controller.dispose();
    }
    for (final controller in _playedControllers) {
      controller.dispose();
    }
    for (final controller in _wonControllers) {
      controller.dispose();
    }
    for (final controller in _drawnControllers) {
      controller.dispose();
    }
    for (final controller in _lostControllers) {
      controller.dispose();
    }
    for (final controller in _goalsForControllers) {
      controller.dispose();
    }
    for (final controller in _goalsAgainstControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initializeControllers(int length) {
    while (_teamControllers.length < length) {
      _teamControllers.add(TextEditingController());
      _playedControllers.add(TextEditingController());
      _wonControllers.add(TextEditingController());
      _drawnControllers.add(TextEditingController());
      _lostControllers.add(TextEditingController());
      _goalsForControllers.add(TextEditingController());
      _goalsAgainstControllers.add(TextEditingController());
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final firestoreService = Provider.of<FirestoreService>(context);
    final connectivity = Provider.of<ConnectivityService>(context);

    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Header
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.leaderboard, color: Colors.green, size: 32),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'League Standings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Current tournament rankings',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  if (authService.isAdmin && connectivity.isOnline)
                    ElevatedButton.icon(
                      onPressed: _addTeam,
                      icon: Icon(Icons.add),
                      label: Text('Add Team'),
                    ),
                ],
              ),
            ),
          ),

          // Offline Indicator
          if (!connectivity.isOnline) ...[
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off, size: 16, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Viewing cached standings',
                      style: TextStyle(color: Colors.orange.shade800)),
                ],
              ),
            ),
          ],

          // Standings Table
          SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: OfflineService.getCachedOrLiveStream(
                'standings',
                query: firestoreService.getStandingsQuery(),
                context: context,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, size: 64, color: Colors.red),
                        SizedBox(height: 16),
                        Text('Error loading standings'),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    connectivity.isOnline) {
                  return Center(child: CircularProgressIndicator());
                }

                final standings = snapshot.data?.docs ?? [];

                if (standings.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.leaderboard, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No standings data available',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        if (authService.isAdmin && connectivity.isOnline)
                          ElevatedButton(
                            onPressed: _addTeam,
                            child: Text('Add First Team'),
                          ),
                      ],
                    ),
                  );
                }

                // Sort standings by points, then goal difference, then goals for
                standings.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;

                  final aPoints = aData['points'] ?? 0;
                  final bPoints = bData['points'] ?? 0;
                  if (bPoints != aPoints) return bPoints.compareTo(aPoints);

                  final aGD = aData['gd'] ?? 0;
                  final bGD = bData['gd'] ?? 0;
                  if (bGD != aGD) return bGD.compareTo(aGD);

                  final aGF = aData['gf'] ?? 0;
                  final bGF = bData['gf'] ?? 0;
                  return bGF.compareTo(aGF);
                });

                _initializeControllers(standings.length);

                return Column(
                  children: [
                    // Table Header
                    _buildTableHeader(),
                    SizedBox(height: 8),

                    // Table Content
                    Expanded(
                      child: ListView.builder(
                        itemCount: standings.length,
                        itemBuilder: (context, index) {
                          final standing = standings[index];
                          final data = standing.data() as Map<String, dynamic>;

                          return _buildTeamRow(
                            data,
                            standing.id,
                            index + 1,
                            authService.isAdmin,
                            connectivity.isOnline,
                            firestoreService,
                          );
                        },
                      ),
                    ),

                    // Save Button for Admin
                    if (authService.isAdmin && connectivity.isOnline) ...[
                      SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () =>
                            _saveStandings(standings, firestoreService),
                        icon: Icon(Icons.save),
                        label: Text('Save Standings'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          minimumSize: Size(double.infinity, 50),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          SizedBox(width: 40, child: Text('#', style: _headerTextStyle())),
          Expanded(flex: 2, child: Text('Team', style: _headerTextStyle())),
          SizedBox(width: 30, child: Text('MP', style: _headerTextStyle())),
          SizedBox(width: 30, child: Text('W', style: _headerTextStyle())),
          SizedBox(width: 30, child: Text('D', style: _headerTextStyle())),
          SizedBox(width: 30, child: Text('L', style: _headerTextStyle())),
          SizedBox(width: 30, child: Text('GF', style: _headerTextStyle())),
          SizedBox(width: 30, child: Text('GA', style: _headerTextStyle())),
          SizedBox(width: 30, child: Text('GD', style: _headerTextStyle())),
          SizedBox(width: 40, child: Text('Pts', style: _headerTextStyle())),
          SizedBox(width: 40, child: Text('', style: _headerTextStyle())),
        ],
      ),
    );
  }

  Widget _buildTeamRow(
    Map<String, dynamic> data,
    String docId,
    int position,
    bool isAdmin,
    bool isOnline,
    FirestoreService firestoreService,
  ) {
    final index = position - 1;

    // Initialize controllers with current data
    _teamControllers[index].text = data['team'] ?? '';
    _playedControllers[index].text = (data['mp'] ?? 0).toString();
    _wonControllers[index].text = (data['w'] ?? 0).toString();
    _drawnControllers[index].text = (data['d'] ?? 0).toString();
    _lostControllers[index].text = (data['l'] ?? 0).toString();
    _goalsForControllers[index].text = (data['gf'] ?? 0).toString();
    _goalsAgainstControllers[index].text = (data['ga'] ?? 0).toString();

    final mp = data['mp'] ?? 0;
    final points = data['points'] ?? 0;
    final gd = data['gd'] ?? 0;

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: position % 2 == 0 ? Colors.grey.shade50 : Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          SizedBox(width: 40, child: Text('$position', style: _rowTextStyle())),
          Expanded(
            flex: 2,
            child: isAdmin && isOnline
                ? TextField(
                    controller: _teamControllers[index],
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.all(8),
                    ),
                    style: _rowTextStyle(),
                  )
                : Text(data['team'] ?? '', style: _rowTextStyle()),
          ),
          SizedBox(width: 30, child: Text('$mp', style: _rowTextStyle())),
          SizedBox(
            width: 30,
            child: isAdmin && isOnline
                ? TextField(
                    controller: _wonControllers[index],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.all(8),
                    ),
                    style: _rowTextStyle(),
                    onChanged: (_) => _recalculateRow(index),
                  )
                : Text('${data['w'] ?? 0}', style: _rowTextStyle()),
          ),
          SizedBox(
            width: 30,
            child: isAdmin && isOnline
                ? TextField(
                    controller: _drawnControllers[index],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.all(8),
                    ),
                    style: _rowTextStyle(),
                    onChanged: (_) => _recalculateRow(index),
                  )
                : Text('${data['d'] ?? 0}', style: _rowTextStyle()),
          ),
          SizedBox(
            width: 30,
            child: isAdmin && isOnline
                ? TextField(
                    controller: _lostControllers[index],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.all(8),
                    ),
                    style: _rowTextStyle(),
                    onChanged: (_) => _recalculateRow(index),
                  )
                : Text('${data['l'] ?? 0}', style: _rowTextStyle()),
          ),
          SizedBox(
            width: 30,
            child: isAdmin && isOnline
                ? TextField(
                    controller: _goalsForControllers[index],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.all(8),
                    ),
                    style: _rowTextStyle(),
                    onChanged: (_) => _recalculateRow(index),
                  )
                : Text('${data['gf'] ?? 0}', style: _rowTextStyle()),
          ),
          SizedBox(
            width: 30,
            child: isAdmin && isOnline
                ? TextField(
                    controller: _goalsAgainstControllers[index],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.all(8),
                    ),
                    style: _rowTextStyle(),
                    onChanged: (_) => _recalculateRow(index),
                  )
                : Text('${data['ga'] ?? 0}', style: _rowTextStyle()),
          ),
          SizedBox(width: 30, child: Text('$gd', style: _rowTextStyle())),
          SizedBox(
              width: 40,
              child: Text('$points',
                  style: _rowTextStyle(fontWeight: FontWeight.bold))),
          SizedBox(
            width: 40,
            child: isAdmin && isOnline
                ? IconButton(
                    icon: Icon(Icons.delete, color: Colors.red, size: 18),
                    onPressed: () => _deleteTeam(docId, firestoreService),
                  )
                : SizedBox(),
          ),
        ],
      ),
    );
  }

  TextStyle _headerTextStyle() {
    return TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.bold,
      fontSize: 12,
    );
  }

  TextStyle _rowTextStyle({FontWeight fontWeight = FontWeight.normal}) {
    return TextStyle(
      fontSize: 12,
      fontWeight: fontWeight,
    );
  }

  void _recalculateRow(int index) {
    // This would recalculate MP, GD, and Points in real-time
    // Implementation would update the displayed values
  }

  void _addTeam() {
    // Implementation for adding a new team
  }

  Future<void> _saveStandings(List<QueryDocumentSnapshot<Object?>> standings,
      FirestoreService firestoreService) async {
    try {
      for (int i = 0; i < standings.length; i++) {
        final standing = standings[i];
        final team = _teamControllers[i].text.trim();

        if (team.isNotEmpty) {
          final w = int.tryParse(_wonControllers[i].text) ?? 0;
          final d = int.tryParse(_drawnControllers[i].text) ?? 0;
          final l = int.tryParse(_lostControllers[i].text) ?? 0;
          final gf = int.tryParse(_goalsForControllers[i].text) ?? 0;
          final ga = int.tryParse(_goalsAgainstControllers[i].text) ?? 0;

          final mp = w + d + l;
          final gd = gf - ga;
          final points = (w * 3) + d;

          await firestoreService.updateStandings(standing.id, {
            'team': team,
            'mp': mp,
            'w': w,
            'd': d,
            'l': l,
            'gf': gf,
            'ga': ga,
            'gd': gd,
            'points': points,
          });
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Standings updated successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save standings: ${e.toString()}')),
      );
    }
  }

  Future<void> _deleteTeam(
      String docId, FirestoreService firestoreService) async {
    final shouldDelete = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Team'),
        content:
            Text('Are you sure you want to delete this team from standings?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await firestoreService.deleteStanding(docId);
    }
  }
}
