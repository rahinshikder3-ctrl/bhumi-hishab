import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/banner_ad_model.dart';

class BannerAdSlider extends StatefulWidget {
  const BannerAdSlider({super.key});

  @override
  State<BannerAdSlider> createState() => _BannerAdSliderState();
}

class _BannerAdSliderState extends State<BannerAdSlider> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _currentIndex = 0;
  int _itemCount = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_itemCount <= 1 || !_controller.hasClients) return;
      final next = (_currentIndex + 1) % _itemCount;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openLink(String url) async {
    if (url.trim().isEmpty) return;
    final uri = Uri.tryParse(url.trim());
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('banner_ads')
          .where('active', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snap) {
        final ads = (snap.data?.docs ?? []).map(BannerAdModel.fromFirestore).toList();
        _itemCount = ads.length;
        if (ads.isEmpty) return const SizedBox.shrink();

        return Column(
          children: [
            SizedBox(
              height: 118,
              child: PageView.builder(
                controller: _controller,
                itemCount: ads.length,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemBuilder: (_, i) {
                  final ad = ads[i];
                  return GestureDetector(
                    onTap: () => _openLink(ad.clickUrl),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0F766E), Color(0xFF115E59)],
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (ad.imageUrl.isNotEmpty)
                            Image.network(
                              ad.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                            ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.65),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 10,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    ad.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                if (ad.clickUrl.isNotEmpty)
                                  const Icon(Icons.open_in_new,
                                      color: Colors.amber, size: 16),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (ads.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    ads.length,
                    (i) => Container(
                      width: _currentIndex == i ? 16 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: _currentIndex == i
                            ? const Color(0xFF0F766E)
                            : Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
