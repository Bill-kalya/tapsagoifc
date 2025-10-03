import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/connectivity_service.dart';
import '../services/offline_service.dart';

class OfficialsScreen extends StatefulWidget {
  @override
  _OfficialsScreenState createState() => _OfficialsScreenState();
}

class _OfficialsScreenState extends State<OfficialsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roleController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _showForm = false;
  bool _isRegistered = false;

  @override
  void initState() {
    super.initState();
    _checkRegistration();
  }

  Future<void> _checkRegistration() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    final registered = await firestoreService
        .isOfficialRegistered(authService.currentUser!.email!);
    setState(() => _isRegistered = registered);
  }

  Future<void> _registerOfficial() async {
    if (!_formKey.currentState!.validate()) return;

    final authService = Provider.of<AuthService>(context, listen: false);
    final firestoreService =
        Provider.of<FirestoreService>(context, listen: false);

    try {
      await firestoreService.registerOfficial({
        'role': _roleController.text.trim(),
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'email': authService.currentUser!.email!,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Official registration successful!')),
      );

      setState(() {
        _showForm = false;
        _isRegistered = true;
      });

      _roleController.clear();
      _nameController.clear();
      _phoneController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registration failed: ${e.toString()}')),
      );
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
          // Header with Register Button
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.badge, color: Color(0xFF007BFF), size: 32),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Club Officials',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Team management and staff',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  if (!_isRegistered)
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _showForm = !_showForm),
                      icon: Icon(Icons.person_add),
                      label: Text('Register'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Registration Form
          if (_showForm && !_isRegistered) ...[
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
                        'Official Registration',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 16),
                      TextFormField(
                        controller: _roleController,
                        decoration: InputDecoration(
                          labelText: 'Role/Position',
                          hintText: 'e.g., Coach, Manager, Medic',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.work),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your role';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 12),
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your name';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneController,
                        decoration: InputDecoration(
                          labelText: 'Phone Number',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.phone),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your phone number';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  setState(() => _showForm = false),
                              child: Text('Cancel'),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _registerOfficial,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                              ),
                              child: Text('Register'),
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
                  Text('Showing cached data',
                      style: TextStyle(color: Colors.orange[800])),
                ],
              ),
            ),
          ],

          // Officials List
          SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: OfflineService.getCachedOrLiveStream(
                'officials',
                query: firestoreService.getOfficialsQuery(),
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
                        Text('Error loading officials'),
                        if (!connectivity.isOnline)
                          ElevatedButton(
                            onPressed: () => setState(() {}),
                            child: Text('Retry'),
                          ),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    connectivity.isOnline) {
                  return Center(child: CircularProgressIndicator());
                }

                final officials = snapshot.data?.docs ?? [];

                if (officials.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.badge, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No officials registered yet',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        if (!_isRegistered && !_showForm)
                          ElevatedButton(
                            onPressed: () => setState(() => _showForm = true),
                            child: Text('Be the first to register'),
                          ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: officials.length,
                  itemBuilder: (context, index) {
                    final official = officials[index];
                    final data = official.data() as Map<String, dynamic>;

                    return OfficialCard(
                      official: data,
                      officialId: official.id,
                      isAdmin: authService.isAdmin,
                      isOnline: connectivity.isOnline,
                      onDelete: connectivity.isOnline
                          ? () => firestoreService.deleteOfficial(official.id)
                          : null,
                      index: index + 1,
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
}

class OfficialCard extends StatelessWidget {
  final Map<String, dynamic> official;
  final String officialId;
  final bool isAdmin;
  final bool isOnline;
  final VoidCallback? onDelete;
  final int index;

  const OfficialCard({
    required this.official,
    required this.officialId,
    required this.isAdmin,
    required this.isOnline,
    this.onDelete,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 4),
      elevation: 1,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.orange,
          child: Text(
            index.toString(),
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          official['name'] ?? '',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Chip(
              label: Text(
                official['role']?.toString().toUpperCase() ?? '',
                style: TextStyle(fontSize: 10, color: Colors.white),
              ),
              backgroundColor: Colors.orange,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            SizedBox(height: 4),
            Text('Phone: ${official['phone'] ?? '-'}'),
            Text('Email: ${official['email'] ?? ''}'),
          ],
        ),
        trailing: isAdmin && isOnline
            ? IconButton(
                icon: Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text('Delete Official'),
                      content: Text(
                          'Are you sure you want to delete ${official['name']}?'),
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
              )
            : null,
      ),
    );
  }
}
