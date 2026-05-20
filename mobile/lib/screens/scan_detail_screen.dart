import 'package:flutter/material.dart';

import '../core/api_config.dart';
import '../core/theme.dart';
import '../services/api_client.dart';
import '../widgets/app_background.dart';
import 'results_screen.dart';

class ScanDetailScreen extends StatefulWidget {
  const ScanDetailScreen({super.key, required this.api, required this.scanId});

  final ApiClient api;
  final String scanId;

  @override
  State<ScanDetailScreen> createState() => _ScanDetailScreenState();
}

class _ScanDetailScreenState extends State<ScanDetailScreen> {
  Map<String, dynamic>? _scan;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final scan = await widget.api.getScan(widget.scanId);
      if (!mounted) return;
      setState(() {
        _scan = scan;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  String _imageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${resolveApiBaseUrl()}$path';
  }

  @override
  Widget build(BuildContext context) {
    final scan = _scan;
    final w = MediaQuery.sizeOf(context).width;
    final pad = AppSpacing.pageH(w);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(scan != null ? '${scan['brand']} ${scan['phone_model']}' : 'Scan'),
      ),
      body: AppBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.cyan))
              : scan == null
                  ? const Center(child: Text('Scan not found'))
                  : ListView(
                      padding: EdgeInsets.fromLTRB(pad, 8, pad, 24),
                      children: [
                        GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${scan['brand']} ${scan['phone_model']}',
                                style: outfit(20, FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Mode: ${scan['mode']} · Status: ${scan['status']}',
                                style: dmSans(13, FontWeight.w400, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const SectionLabel('Photos'),
                        const SizedBox(height: 10),
                        _PhotoGrid(
                          photos: (scan['photos'] as List?)?.cast<Map<String, dynamic>>() ?? [],
                          imageUrl: _imageUrl,
                        ),
                        if (scan['status'] == 'complete' && scan['result'] != null) ...[
                          const SizedBox(height: 24),
                          GradientButton(
                            label: 'View AI results',
                            icon: Icons.auto_awesome_rounded,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => ResultsScreen(scan: scan)),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
        ),
      ),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({required this.photos, required this.imageUrl});

  final List<Map<String, dynamic>> photos;
  final String Function(String?) imageUrl;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return Text('No photos uploaded', style: dmSans(14, FontWeight.w400, color: AppColors.muted));
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.1,
      ),
      itemCount: photos.length,
      itemBuilder: (_, i) {
        final p = photos[i];
        final url = imageUrl(p['url'] as String?);
        final step = p['step_key'] as String? ?? '';
        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (url.isNotEmpty)
                Image.network(url, fit: BoxFit.cover)
              else
                Container(color: AppColors.surface),
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(step.toUpperCase(), style: dmSans(10, FontWeight.w700, color: Colors.white)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
