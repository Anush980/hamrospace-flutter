import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hamrospace/core/utils/media_url.dart';

/// Full-screen listing gallery: swipe between photos and tap a thumbnail below
/// to jump to it.
class ListingPhotoViewerScreen extends StatefulWidget {
  const ListingPhotoViewerScreen({
    super.key,
    required this.imageUrls,
    this.initialIndex = 0,
  });

  final List<String> imageUrls;
  final int initialIndex;

  static Future<void> show(
    BuildContext context, {
    required List<String> imageUrls,
    int initialIndex = 0,
  }) {
    if (imageUrls.isEmpty) return Future.value();
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ListingPhotoViewerScreen(
          imageUrls: imageUrls,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  State<ListingPhotoViewerScreen> createState() =>
      _ListingPhotoViewerScreenState();
}

class _ListingPhotoViewerScreenState extends State<ListingPhotoViewerScreen> {
  static const _thumbSize = 58.0;
  static const _thumbGap = 8.0;

  late final PageController _pageController;
  final _thumbController = ScrollController();
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.imageUrls.length - 1).toInt();
    _pageController = PageController(initialPage: _index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revealThumbnail(_index);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _thumbController.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
    _revealThumbnail(index);
  }

  void _revealThumbnail(int index) {
    if (!_thumbController.hasClients) return;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final target =
        index * (_thumbSize + _thumbGap) - (screenWidth - _thumbSize) / 2;
    _thumbController.animateTo(
      target.clamp(0.0, _thumbController.position.maxScrollExtent).toDouble(),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final urls = widget.imageUrls;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: PageView.builder(
                controller: _pageController,
                itemCount: urls.length,
                onPageChanged: (index) {
                  setState(() => _index = index);
                  _revealThumbnail(index);
                },
                itemBuilder: (_, index) => _FullPhoto(
                  url: urls[index],
                  index: index,
                  count: urls.length,
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _TopBar(
                index: _index,
                count: urls.length,
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _ThumbnailStrip(
                urls: urls,
                selected: _index,
                controller: _thumbController,
                onSelected: _select,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullPhoto extends StatelessWidget {
  const _FullPhoto({
    required this.url,
    required this.index,
    required this.count,
  });

  final String url;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Colors.black,
      child: Center(
        child: SizedBox(
          width: 30,
          height: 30,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
      ),
    );
    return Semantics(
      image: true,
      label: 'Photo ${index + 1} of $count',
      child: SizedBox.expand(
        child: CachedNetworkImage(
          imageUrl: resolveMediaUrl(url),
          fit: BoxFit.contain,
          placeholder: (_, __) => placeholder,
          errorWidget: (_, __, ___) => const ColoredBox(
            color: Colors.black,
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 42,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.index,
    required this.count,
    required this.onClose,
  });

  final int index;
  final int count;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xB3000000), Color(0x00000000)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 30),
          child: Row(
            children: [
              _RoundButton(
                tooltip: 'Close',
                icon: Icons.close_rounded,
                onTap: onClose,
              ),
              const Spacer(),
              if (count > 1)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    '${index + 1} / $count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _ThumbnailStrip extends StatelessWidget {
  const _ThumbnailStrip({
    required this.urls,
    required this.selected,
    required this.controller,
    required this.onSelected,
  });

  final List<String> urls;
  final int selected;
  final ScrollController controller;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xD9000000), Color(0x00000000)],
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 90,
          child: ListView.separated(
            controller: controller,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
            itemCount: urls.length,
            separatorBuilder: (_, __) => const SizedBox(width: _gap),
            itemBuilder: (_, index) {
              final isSelected = index == selected;
              return Semantics(
                button: true,
                selected: isSelected,
                label: 'Show photo ${index + 1}',
                child: GestureDetector(
                  key: ValueKey('photo-thumb-$index'),
                  onTap: () => onSelected(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: _size,
                    height: _size,
                    padding: EdgeInsets.all(isSelected ? 2 : 0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: isSelected ? Colors.white : Colors.white24,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: resolveMediaUrl(urls[index]),
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            const ColoredBox(color: Color(0xFF202020)),
                        errorWidget: (_, __, ___) => const ColoredBox(
                          color: Color(0xFF202020),
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white38,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static const _size = 58.0;
  static const _gap = 8.0;
}
