import 'dart:typed_data' show ByteBuffer;
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'app_avatar.dart';

Future<String> thumbnail(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    final frame = await codec.getNextFrame();
    final picture = frame.image;
    try {
      final pixels = await picture.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (pixels == null) throw const FormatException();
      return await compute(_encode, (
        pixels.buffer,
        picture.width,
        picture.height,
      ));
    } finally {
      picture.dispose();
    }
  } finally {
    codec.dispose();
  }
}

String _encode((ByteBuffer, int, int) input) {
  final source = img.Image.fromBytes(
    width: input.$2,
    height: input.$3,
    bytes: input.$1,
    numChannels: 4,
  );
  final square = img.copyResizeCropSquare(
    source,
    size: 192,
    interpolation: img.Interpolation.linear,
  );
  for (final quality in [85, 70, 50]) {
    final value =
        photoPrefix + base64Encode(img.encodeJpg(square, quality: quality));
    if (value.length <= photoLimit) return value;
  }
  throw const FormatException();
}

class PhotoButton extends StatefulWidget {
  const PhotoButton({
    super.key,
    required this.onSave,
    this.public = false,
    this.portfolio = false,
  });
  final Future<void> Function(String) onSave;
  final bool public, portfolio;
  @override
  State<PhotoButton> createState() => _PhotoButtonState();
}

class _PhotoButtonState extends State<PhotoButton> {
  bool busy = false;
  Future<void> choose() async {
    setState(() => busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 768,
        maxHeight: 768,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final data = await thumbnail(await file.readAsBytes());
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Use this photo?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.portfolio)
                Image.memory(
                  base64Decode(data.substring(photoPrefix.length)),
                  width: 160,
                  height: 160,
                )
              else
                AppAvatar(imageUrl: data, size: 120),
              const SizedBox(height: 16),
              Text(
                widget.public
                    ? 'Customers will see this photo on your professional listing.'
                    : 'This photo will appear on your Home and Profile screens.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save photo'),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
      await widget.onSave(data);
      if (widget.portfolio) return;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile photo updated.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not update your photo. Check photo access and your connection, then try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: busy ? null : choose,
    icon: const Icon(Icons.add_a_photo_outlined),
    label: Text(
      busy
          ? 'Updating photo…'
          : widget.portfolio
          ? 'Add work photo'
          : 'Choose profile photo',
    ),
  );
}
