import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/connectivity_service.dart';
import '../services/offline_service.dart';

class FixturesScreen extends StatefulWidget {
  @override
  _FixturesScreenState createState() => _FixturesScreenState();
}

class _FixturesScreenState extends State<FixturesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _matchController = TextEditingController();
  final _dateController = TextEditingController();
  final _typeController = TextEditingController();
  final _venueController = TextEditingController();
  bool _showForm = false;

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final firestoreService = Provider.of<FirestoreService>(context);
    final connectivity = Provider.of<ConnectivityService>(context);

    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Header with Add Button
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.event, color: Color(0xFF007BFF), size: 32),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Match Fixtures',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Upcoming matches and schedule',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  if (authService.isAdmin && connectivity.isOnline)
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _showForm = !_showForm),
                      icon: Icon(Icons.add),
                      label: Text('Add Fixture'),
                    ),
                ],
              ),
            ),
          ),

          // Add Fixture Form (Admin only)
          if (_showForm && authService.isAdmin && connectivity.isOnline) ...[
            SizedBox(height: 16),
            Card(
              elevation: 2,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Text(
                        'Add New Fixture',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 16),
                      TextFormField(
                        controller: _matchController,
                        decoration: InputDecoration(
                          labelText: 'Match Details',
                          hintText: 'e.g., Tapsagoi FC vs Opponent',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.sports_soccer),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter match details';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 12),
                      TextFormField(
                        controller: _dateController,
                        decoration: InputDecoration(
                          labelText: 'Date & Time',
                          hintText: 'e.g., 2024-01-15 15:00',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter date and time';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 12),
                      TextFormField(
                        controller: _typeController,
                        decoration: InputDecoration(
                          labelText: 'Match Type',
                          hintText: 'e.g., League, Friendly, Cup',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.category),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter match type';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 12),
                      TextFormField(
                        controller: _venueController,
                        decoration: InputDecoration(
                          labelText: 'Venue',
                          hintText: 'e.g., Main Stadium',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.location_on),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter venue';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() => _showForm = false);
                                _formKey.currentState?.reset();
                              },
                              child: Text('Cancel'),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _addFixture,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF007BFF),
                                foregroundColor: Colors.white,
                              ),
                              child: Text('Add Fixture'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          // Offline Indicator
          if (!connectivity.isOnline) ...[
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off, size: 16, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Showing cached fixtures',
                      style: TextStyle(color: Colors.orange[800])),
                ],
              ),
            ),
          ],

          // Fixtures List
          SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: OfflineService.getCachedOrLiveStream(
                'fixtures',
                query: firestoreService.getFixturesQuery(),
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
                        Text('Error loading fixtures'),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    connectivity.isOnline) {
                  return Center(child: CircularProgressIndicator());
                }

                final fixtures = snapshot.data?.docs ?? [];

                if (fixtures.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No fixtures scheduled yet',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        if (authService.isAdmin && connectivity.isOnline)
                          ElevatedButton(
                            onPressed: () => setState(() => _showForm = true),
                            child: Text('Add First Fixture'),
                          ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: fixtures.length,
                  itemBuilder: (context, index) {
                    final fixture = fixtures[index];
                    final data = fixture.data() as Map<String, dynamic>;

                    return FixtureCard(
                      fixture: data,
                      fixtureId: fixture.id,
                      isAdmin: authService.isAdmin,
                      isOnline: connectivity.isOnline,
                      onDelete: connectivity.isOnline
                          ? () => firestoreService.deleteFixture(fixture.id)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addFixture() async {
    if (!_formKey.currentState!.validate()) return;

    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    try {
      await firestoreService.addFixture({
        'match': _matchController.text.trim(),
        'date': _dateController.text.trim(),
        'type': _typeController.text.trim(),
        'venue': _venueController.text.trim(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Fixture added successfully!')),
      );

      setState(() => _showForm = false);
      _formKey.currentState?.reset();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add fixture: ${e.toString()}')),
      );
    }
  }
}

class FixtureCard extends StatelessWidget {
  final Map<String, dynamic> fixture;
  final String fixtureId;
  final bool isAdmin;
  final bool isOnline;
  final VoidCallback? onDelete;

  const FixtureCard({
    required this.fixture,
    required this.fixtureId,
    required this.isAdmin,
    required this.isOnline,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sports_soccer, color: Color(0xFF007BFF)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fixture['match'] ?? '',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isAdmin && isOnline)
                  IconButton(
                    icon: Icon(Icons.delete, color: Colors.red, size: 20),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text('Delete Fixture'),
                          content: Text(
                              'Are you sure you want to delete this fixture?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () {
                                onDelete?.call();
                                Navigator.pop(context);
                              },
                              child: Text('Delete',
                                  style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
            SizedBox(height: 8),
            _buildFixtureDetail(
                Icons.calendar_today, 'Date & Time', fixture['date'] ?? ''),
            _buildFixtureDetail(Icons.category, 'Type', fixture['type'] ?? ''),
            _buildFixtureDetail(
                Icons.location_on, 'Venue', fixture['venue'] ?? ''),
            if (!isOnline) ...[
              SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.wifi_off, size: 12, color: Colors.grey),
                  SizedBox(width: 4),
                  Text('Cached data',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFixtureDetail(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
