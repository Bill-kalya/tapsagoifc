import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Club Logo/Header
          Card(
            elevation: 4,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Color(0xFF007BFF),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.sports_soccer,
                      color: Colors.white,
                      size: 60,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'TAPSAGOI FC',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF007BFF),
                      letterSpacing: 2,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Passion • Pride • Power',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 24),

          // Club Story
          _buildSection(
            icon: Icons.history,
            title: 'Our Story',
            content:
            'Founded with a vision to unite talent and passion for football, Tapsagoi Football Club is more than just a team — it\'s a family. Based in the heart of the community, we are committed to developing exceptional players, fostering teamwork, and inspiring fans both on and off the pitch.',
          ),

          SizedBox(height: 20),

          // Mission
          _buildSection(
            icon: Icons.flag,
            title: 'Our Mission',
            content:
            'With a spirit rooted in discipline, dedication, and determination, Tapsagoi FC competes fiercely in local and regional competitions, aiming to bring glory to our supporters. Our motto — "Play with heart, win with pride" — reflects our relentless pursuit of excellence.',
          ),

          SizedBox(height: 20),

          // Values
          _buildSection(
            icon: Icons.star,
            title: 'Our Values',
            content: '',
            children: [
              _buildValueItem('🏆 Excellence', 'Striving for the highest standards in everything we do'),
              _buildValueItem('🤝 Teamwork', 'Unity and collaboration both on and off the field'),
              _buildValueItem('💪 Discipline', 'Commitment to training, preparation, and sportsmanship'),
              _buildValueItem('🌱 Development', 'Nurturing young talent and continuous improvement'),
              _buildValueItem('🏅 Integrity', 'Playing fair and respecting opponents, officials, and fans'),
            ],
          ),

          SizedBox(height: 20),

          // Contact Info
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.contact_page, color: Color(0xFF007BFF)),
                      SizedBox(width: 12),
                      Text(
                        'Get In Touch',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  _buildContactItem(Icons.email, 'Email', 'info@tapsagoifc.com', 'mailto:info@tapsagoifc.com'),
                  _buildContactItem(Icons.phone, 'Phone', '+1 (555) 123-4567', 'tel:+15551234567'),
                  _buildContactItem(Icons.location_on, 'Address', '123 Sports Arena, City, State 12345', 'https://maps.google.com'),
                  _buildContactItem(Icons.language, 'Website', 'www.tapsagoifc.com', 'https://www.tapsagoifc.com'),
                ],
              ),
            ),
          ),

          SizedBox(height: 24),

          // Social Media
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'Follow Us',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildSocialButton(Icons.facebook, 'Facebook', 'https://facebook.com/tapsagoifc'),
                      _buildSocialButton(Icons.camera_alt, 'Instagram', 'https://instagram.com/tapsagoifc'),
                      _buildSocialButton(Icons.chat, 'Twitter', 'https://twitter.com/tapsagoifc'),
                      _buildSocialButton(Icons.play_arrow, 'YouTube', 'https://youtube.com/tapsagoifc'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 32),

          // Call to Action
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF007BFF), Color(0xFF0056B3)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  'Ready to Join Our Journey?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 12),
                Text(
                  'Whether you\'re a player, supporter, or sponsor, there\'s a place for you in the Tapsagoi FC family.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          // Navigate to players screen
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white),
                        ),
                        child: Text('Join as Player'),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          // Navigate to officials screen
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Color(0xFF007BFF),
                        ),
                        child: Text('Become Official'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required String content,
    List<Widget> children = const [],
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Color(0xFF007BFF)),
                SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            if (content.isNotEmpty)
              Text(
                content,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Colors.grey[700],
                ),
              ),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildValueItem(String title, String description) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              title.split(' ')[0], // Emoji
              style: TextStyle(fontSize: 16),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem(IconData icon, String label, String value, String url) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: GestureDetector(
        onTap: () => _launchUrl(url),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.grey),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialButton(IconData icon, String label, String url) {
    return Column(
      children: [
        IconButton(
          icon: Icon(icon, size: 28, color: Color(0xFF007BFF)),
          onPressed: () => _launchUrl(url),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 10),
        ),
      ],
    );
  }

  Future<void> _launchUrl(String url) async {
    try {
      if (await canLaunch(url)) {
        await launch(url);
      }
    } catch (e) {
      print('Could not launch $url: $e');
    }
  }
}