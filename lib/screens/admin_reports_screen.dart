import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cloud Excel Reports Archive')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirestoreService().streamReports(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No Excel reports uploaded to Cloudinary yet.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data = docs[i].data() as Map<String, dynamic>;
              final url = data['cloudinary_url'] ?? '';
              final type = (data['type'] ?? 'report').toString().toUpperCase();
              final fileName = data['file_name'] ?? 'QRJ_Report.xlsx';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: const Icon(Icons.description, color: AppColors.bronzeGold, size: 34),
                  title: Text(fileName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Type: $type'),
                  trailing: IconButton(
                    icon: const Icon(Icons.cloud_download, color: AppColors.richBrown),
                    onPressed: () {
                      if (url.isNotEmpty) {
                        launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}