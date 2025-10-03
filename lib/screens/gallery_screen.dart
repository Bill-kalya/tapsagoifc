import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/connectivity_service.dart';

class GalleryScreen extends StatefulWidget {
  @override
  _GalleryScreenState createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final List<String> _sampleImages = [
    'https://images.unsplash.com/photo-1575361204480-aadea25e6e68?w=400',
    'https://images.unsplash.com/photo-1516466723877-e4ec1d736c8a?w=400',
    'https://images.unsplash.com/photo-1546519638-68e109498ffc?w=400',
    'https://images.unsplash.com/photo-1495563923587-bdc4282494d0?w=400',
    'https://images.unsplash.com/photo-1519070994522-88c6b756330e?w=400',
    'https://images.unsplash.com/photo-1574629810360-7efbbe195018?w=400',
  ];

  @override
  Widget build(BuildContext context) {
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
                  Icon(Icons.photo_library, color: Colors.purple, size: 32),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Team Gallery',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Memories and moments',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  if (connectivity.isOnline)
                    ElevatedButton.icon(
                      onPressed: _showComingSoon,
                      icon: Icon(Icons.add_photo_alternate),
                      label: Text('Add Photo'),
                    ),
                ],
              ),
            ),
          ),

          // Coming Soon Message
          SizedBox(height: 32),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.photo_library, size: 80, color: Colors.purple),
                  SizedBox(height: 24),
                  Text(
                    'Gallery Coming Soon!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'We\'re working on an amazing gallery feature\nwhere you can upload and view team photos,\nmatch moments, and memorable events.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      height: 1.5,
                    ),
                  ),
                  SizedBox(height: 32),

                  // Sample Gallery Grid
                  Text(
                    'Preview of what\'s coming:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 16),

                  Expanded(
                    child: GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 0.8,
                      ),
                      itemCount: _sampleImages.length,
                      itemBuilder: (context, index) {
                        return Card(
                          elevation: 2,
                          child: Column(
                            children: [
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(4)),
                                    image: DecorationImage(
                                      image: NetworkImage(_sampleImages[index]),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                padding: EdgeInsets.all(8),
                                child: Text(
                                  'Team Photo ${index + 1}',
                                  style: TextStyle(fontSize: 12),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showComingSoon() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Feature Coming Soon'),
        content: Text(
            'The gallery upload feature is currently under development. Stay tuned for updates!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }
}
