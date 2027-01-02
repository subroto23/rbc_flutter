import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/posts/post_api.dart';
import 'package:rbc_flutter_professional/features/posts/post_card.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/features/site/web_bits.dart';
import 'package:rbc_flutter_professional/shared/widgets/loading_view.dart';
import 'package:rbc_flutter_professional/shared/widgets/pull_refresh.dart';

/// একটি পোস্টের নিজের পাতা: শেয়ার করা লিংক বা বিজ্ঞপ্তি থেকে খোলে
class PostScreen extends StatefulWidget {
  const PostScreen(this.id, {super.key, this.comments = false});

  final String id;
  final bool comments;

  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  Map<String, dynamic>? _post;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      final p = await PostApi(ApiClient.instance).post(widget.id);
      if (mounted) setState(() => _post = p);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('পোস্ট'), actions: const [MenuButton()]),
        body: _post == null && _error == null
            ? const LoadingView()
            : PullRefresh(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    if (_post != null)
                      PostCard(post: _post!, whole: true, openComment: widget.comments, onChanged: () => Navigator.maybePop(context))
                    else
                      loadFailed(_error!, _load),
                  ],
                ),
              ),
      );
}
