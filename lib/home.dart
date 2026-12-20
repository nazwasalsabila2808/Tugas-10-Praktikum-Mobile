import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _tugasController = TextEditingController();

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  Future<void> _tambahTugas() async {
    final user = _auth.currentUser;
    final teksTugas = _tugasController.text.trim();

    if (user != null && teksTugas.isNotEmpty) {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('todos')
          .add({
        'task': teksTugas,
        'isCompleted': false,
        'createdAt': Timestamp.now(),
      });

      _tugasController.clear();
    }
  }

  Future<void> _ubahStatusTugas(DocumentReference docRef, bool nilaiBaru) async {
    await docRef.update({
      'isCompleted': nilaiBaru,
    });
  }

  Future<void> _hapusTugas(DocumentReference docRef) async {
    await docRef.delete();
  }

  @override
  void dispose() {
    _tugasController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Tugas'),
        actions: [
          IconButton(
            onPressed: () => _auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            color: Colors.white,
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _tugasController,
                      decoration: const InputDecoration(
                        hintText: 'Masukkan Tugas Anda...',
                        prefixIcon: Icon(Icons.edit),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _tambahTugas,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
          ),
          const Text('Daftar Tugas Anda'),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('users')
                  .doc(user.uid)
                  .collection('todos')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('Tugas Kosong'));
                }

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final String judulTugas = data['task'] ?? '';
                    final bool isCompleted = data['isCompleted'] ?? false;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: Checkbox(
                          value: isCompleted,
                          onChanged: (bool? nilaiBaru) {
                            if (nilaiBaru != null) {
                              _ubahStatusTugas(doc.reference, nilaiBaru);
                            }
                          },
                        ),
                        title: Text(
                          judulTugas,
                          style: TextStyle(
                            decoration: isCompleted
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                            color: isCompleted ? Colors.grey : null,
                          ),
                        ),
                        trailing: IconButton(
                          onPressed: () => _hapusTugas(doc.reference),
                          icon: const Icon(Icons.delete, color: Colors.red),
                        ),
                      ),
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