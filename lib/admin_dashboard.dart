import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_page.dart';
import 'manage_parents_page.dart';
import 'admin_announcements_page.dart';
import 'admin_events_page.dart';
import 'admin_donations_page.dart';
import 'admin_donation_campaigns_page.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  static const navy = Color(0xFF10294B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text('Paragon PTA Admin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'My Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Welcome, Administrator!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Manage your PTA community',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              GridView.extent(
                maxCrossAxisExtent: 280,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.3,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ManageParentsPage(),
                        ),
                      );
                    },
                    child: menuCard(Icons.people, 'Manage Parents'),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminAnnouncementsPage(),
                        ),
                      );
                    },
                    child: menuCard(Icons.campaign, 'Announcements'),
                  ),

                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminEventsPage(),
                        ),
                      );
                    },
                    child: menuCard(Icons.calendar_month, 'Manage Events'),
                  ),

                  GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminDonationsPage(),
      ),
    );
  },
  child: menuCard(Icons.volunteer_activism, 'Donations'),
),
GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminDonationCampaignsPage(),
      ),
    );
  },
  child: menuCard(
    Icons.campaign,
    'Manage Campaigns',
  ),
),
                  menuCard(Icons.sports_soccer, 'Sports Activities'),
                  menuCard(Icons.poll, 'Polls & Surveys'),
                  menuCard(Icons.bar_chart, 'Reports'),
                  menuCard(Icons.settings, 'Settings'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget menuCard(IconData icon, String title) {
    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 42, color: navy),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
        ],
      ),
    );
  }
}
