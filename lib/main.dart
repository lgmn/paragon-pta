import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_page.dart';
import 'profile_page.dart';
import 'admin_dashboard.dart';
import 'parent_announcements_page.dart';
import 'parent_events_page.dart';
import 'parent_donations_page.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://mcagmddyaklkdyzmkqub.supabase.co',
    publishableKey: 'sb_publishable_wJ7GHM3JSNuV-B_u30hBwg_7DRhVM-l',
  );

  try {
  final data = await Supabase.instance.client
      .from('connection_test')
      .select('message')
      .single();

  debugPrint(data['message'].toString());
} catch (e) {
  debugPrint('Database connection failed: $e');
}

runApp(const ParagonPTA());
}

class ParagonPTA extends StatelessWidget {
  const ParagonPTA({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paragon PTA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF10294B)),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      home: StreamBuilder<AuthState>(
  stream: Supabase.instance.client.auth.onAuthStateChange,
  builder: (context, snapshot) {
    final session = Supabase.instance.client.auth.currentSession;

    if (session != null) {
  return FutureBuilder(
    future: Supabase.instance.client
        .from('profiles')
        .select('role')
        .eq('id', session.user.id)
        .single(),
    builder: (context, snapshot) {
      if (snapshot.connectionState ==
          ConnectionState.waiting) {
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        );
      }

      if (snapshot.hasError || !snapshot.hasData) {
        return const Scaffold(
          body: Center(
            child: Text('Unable to load profile'),
          ),
        );
      }

      final role = snapshot.data!['role'];

      if (role == 'admin') {
        return const AdminDashboard();
      }

      return const Dashboard();
    },
  );
}

    return const LoginPage();
  },
),
    );
  }
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  static const navy = Color(0xFF10294B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text('Paragon PTA'),
        leading: const Icon(Icons.school),
        actions: [
          IconButton(
  icon: const Icon(Icons.person),
  tooltip: 'My Profile',
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProfilePage(),
      ),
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
          constraints: const BoxConstraints(maxWidth: 850),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: navy,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, Parents!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Together, we build a stronger community.',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Quick Access',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ParentDonationsPage(),
      ),
    );
  },
  child: menuCard(
    context,
    'Donations',
    Icons.volunteer_activism,
    Colors.green,
  ),
),
                  GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ParentAnnouncementsPage(),
      ),
    );
  },
  child: menuCard(
    context,
    'Announcements',
    Icons.campaign,
    Colors.blue,
  ),
),
                  GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ParentEventsPage(),
      ),
    );
  },
  child: menuCard(
    context,
    'Events',
    Icons.calendar_month,
    Colors.purple,
  ),
),
                  menuCard(
                    context,
                    'Charity',
                    Icons.volunteer_activism,
                    Colors.green,
                  ),
                  menuCard(
                    context,
                    'Finance',
                    Icons.account_balance_wallet,
                    Colors.orange,
                  ),
                  menuCard(
                    context,
                    'Sports Clubs',
                    Icons.sports_soccer,
                    Colors.teal,
                  ),
                  menuCard(
                    context,
                    'Parent Voting',
                    Icons.how_to_vote,
                    Colors.pink,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Community Impact',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFFE8F5E9),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Plant for Hope 2026',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('1,455.5 / 1,200 tree sponsorships'),
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(
                        value: 1,
                        color: Colors.green,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '121.3% of target achieved',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Demo campaign data',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget menuCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
  ) {
    return Card(
      color: Colors.white,
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) {
  if (title == 'Announcements') {
    return const ParentAnnouncementsPage();
  }

  if (title == 'Events') {
    return const ParentEventsPage();
  }
if (title == 'Donations') {
  return const ParentDonationsPage();
}
  return ModulePage(title: title, icon: icon);
},
    ),
  );
},
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 36, color: color),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class ModulePage extends StatelessWidget {
  final String title;
  final IconData icon;

  const ModulePage({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFF10294B),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text('Module under development'),
          ],
        ),
      ),
    );
  }
}
