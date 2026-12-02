import 'package:flutter/material.dart';

/// Desktop preview only; the app and its Navigator stay inside the phone.
class WindowsPhonePreview extends StatefulWidget {
  const WindowsPhonePreview({super.key, required this.child});

  final Widget child;

  @override
  State<WindowsPhonePreview> createState() => _WindowsPhonePreviewState();
}

class _WindowsPhonePreviewState extends State<WindowsPhonePreview> {
  static const _sizes = [Size(375, 667), Size(390, 844), Size(430, 932)];
  Size _size = _sizes[1];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xff24262a),
      child: Column(
        children: [
          SizedBox(
            height: 52,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text('iPhone  ', style: TextStyle(color: Colors.white)),
                  for (final size in _sizes)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(
                          '${size.width.toInt()} × ${size.height.toInt()}',
                        ),
                        selected: _size == size,
                        onSelected: (_) => setState(() => _size = size),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Container(
                    width: _size.width + 24,
                    height: _size.height + 24,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          size: _size,
                          padding: const EdgeInsets.only(top: 44, bottom: 24),
                          viewPadding: const EdgeInsets.only(top: 44, bottom: 24),
                          viewInsets: EdgeInsets.zero,
                          devicePixelRatio: 1,
                        ),
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
