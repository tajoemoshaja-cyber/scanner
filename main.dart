import 'dart:io';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

void main() => runApp(MaterialApp(
      title: 'Pemindai',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF00695C)),
      darkTheme: ThemeData(
          colorSchemeSeed: const Color(0xFF00695C),
          brightness: Brightness.dark),
      home: const Beranda(),
    ));

class Beranda extends StatefulWidget {
  const Beranda({super.key});
  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> {
  List<File> berkas = [];
  bool sibuk = false;

  @override
  void initState() {
    super.initState();
    muat();
  }

  String nama(File f) => f.uri.pathSegments.last;

  Future<void> muat() async {
    final dir = await getApplicationDocumentsDirectory();
    final daftar = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.pdf'))
        .toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    if (mounted) setState(() => berkas = daftar);
  }

  Future<void> pindai() async {
    setState(() => sibuk = true);
    try {
      final gambar = await CunningDocumentScanner.getPictures();
      if (gambar == null || gambar.isEmpty) return;
      final pdf = pw.Document();
      for (final path in gambar) {
        final foto = pw.MemoryImage(await File(path).readAsBytes());
        pdf.addPage(pw.Page(
            margin: pw.EdgeInsets.zero,
            build: (_) =>
                pw.Center(child: pw.Image(foto, fit: pw.BoxFit.contain))));
      }
      final dir = await getApplicationDocumentsDirectory();
      final file = File(
          '${dir.path}/Pindaian_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());
      await muat();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal memindai: $e')));
      }
    } finally {
      if (mounted) setState(() => sibuk = false);
    }
  }

  Future<void> bagikan(File f) async {
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
  }

  Future<void> hapus(File f) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus dokumen ini?'),
        content: Text(nama(f)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ya == true) {
      await f.delete();
      await muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dokumen saya')),
      body: berkas.isEmpty
          ? const Center(child: Text('Tekan "Pindai" untuk mulai.'))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: berkas.length,
              itemBuilder: (_, i) {
                final f = berkas[i];
                return ListTile(
                  leading: const Icon(Icons.picture_as_pdf),
                  title: Text(nama(f)),
                  subtitle: Text('${(f.lengthSync() / 1024).round()} KB'),
                  onTap: () => bagikan(f),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Hapus',
                    onPressed: () => hapus(f),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: sibuk ? null : pindai,
        icon: const Icon(Icons.document_scanner),
        label: Text(sibuk ? 'Memproses…' : 'Pindai'),
      ),
    );
  }
}
