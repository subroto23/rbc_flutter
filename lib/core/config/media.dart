import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';
import 'package:video_player/video_player.dart';

/// ভিডিও ও তার ছবি দুই জায়গায় রাখা: ওয়েবসাইট, আর অ্যাপের কোডের সাথে (media/ ফোল্ডার, ছোট মাপে)।
/// ওয়েবসাইট না থাকলেও তাই ভিডিও চলে।
class Media {
  Media._();

  static const _copy = 'https://raw.githubusercontent.com/subroto23/rbc_flutter/main/media/';

  static List<String> places(String path) => [AppConfig.media(path), '$_copy${path.split('/').last}'];

  /// চালানোর জন্য তৈরি ভিডিও; কোথাও না পেলে ভুল জানায়
  static Future<VideoPlayerController> video(String path, {VideoPlayerController Function(Uri)? open}) async {
    Object? error;
    for (final url in places(path)) {
      final v = (open ?? VideoPlayerController.networkUrl)(Uri.parse(url));
      try {
        await v.initialize();
        return v;
      } catch (e) {
        error = e;
        await v.dispose();
      }
    }
    throw error!;
  }

  static Widget poster(String path, {BoxFit fit = BoxFit.cover}) {
    final [first, second] = places(path);
    return CachedNetworkImage(
      imageUrl: first,
      fit: fit,
      errorWidget: (_, __, ___) => CachedNetworkImage(imageUrl: second, fit: fit, errorWidget: (_, __, ___) => const DefaultPhoto()),
    );
  }
}
