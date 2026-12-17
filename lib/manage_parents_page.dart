
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ManageParentsPage extends StatefulWidget {
  const ManageParentsPage({super.key});

  @override
  State<ManageParentsPage> createState() =>
      _ManageParentsPageState();
}

class _ManageParentsPageState
    extends State<ManageParentsPage> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> parents = [];
  bool isLoading = true;
  String searchQuery = '';
  String? errorMessage;

  static const navy = Color(0xFF10294B);

  @override
  void initState() {
    super.initState();
    loadParents();
  }

  Future<void> loadParents() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await supabase
          .from('profiles')
          .select('id, full_name, phone, role')
          .eq('role', 'parent')
          .order('full_name');

      if (!mounted) return;

      setState(() {
        parents = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load parents.';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredParents = parents.where((parent) {
      final name =
          (parent['full_name'] ?? '').toString().toLowerCase();
      final phone = (parent['phone'] ?? '').toString();

      return name.contains(searchQuery.toLowerCase()) ||
          phone.contains(searchQuery);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Manage Parents'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isLoading ? null : loadParents,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: navy,
              child: ListTile(
                leading: const Icon(
                  Icons.groups,
                  color: Colors.white,
                  size: 40,
                ),
                title: const Text(
                  'Total Registered Parents',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  isLoading || errorMessage != null
                      ? '—'
                      : '${parents.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Search parents...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 20),
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : errorMessage != null
                      ? Center(child: Text(errorMessage!))
                      : filteredParents.isEmpty
                          ? const Center(
                              child: Text('No parents found'),
                            )
                          : ListView.builder(
                              itemCount: filteredParents.length,
                              itemBuilder: (context, index) {
                                final parent =
                                    filteredParents[index];

                                final name =
                                    (parent['full_name'] ?? '')
                                        .toString();

                                return Card(
                                  child: ListTile(
                                    leading: const CircleAvatar(
                                      backgroundColor: navy,
                                      child: Icon(
                                        Icons.person,
                                        color: Colors.white,
                                      ),
                                    ),
                                    title: Text(
                                      name.trim().isEmpty
                                          ? 'Unnamed Parent'
                                          : name,
                                    ),
                                    subtitle: Text(
                                      parent['phone'] ??
                                          'No phone number',
                                    ),
                                    trailing: const Chip(
                                      label: Text('Parent'),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
