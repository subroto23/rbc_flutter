import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/calculation/calculation_api.dart';
import 'package:rbc_flutter_professional/shared/widgets/loading_view.dart';
import 'package:rbc_flutter_professional/shared/widgets/pro_table.dart';

class PujaPronamiScreen extends StatefulWidget {
  const PujaPronamiScreen({
    super.key,
    this.embed = false,
    this.camp = '',
  });

  final bool embed;

  /// কোন পূজার তালিকা; ফাঁকা হলে চলতিটি
  final String camp;

  @override
  State<PujaPronamiScreen> createState() => _PujaPronamiScreenState();
}

class _PujaPronamiScreenState extends State<PujaPronamiScreen> {
  late String camp = widget.camp;
  late Future<(List<dynamic>, List<Map<String, dynamic>>)> future = _load();

  Future<(List<dynamic>, List<Map<String, dynamic>>)> _load() async {
    final api = CalculationApi(ApiClient.instance);
    final lists = api.pronamiLists().catchError((Object _) => <Map<String, dynamic>>[]);
    return (await api.pujaPronami(camp), await lists);
  }

  void _pick(String id) => setState(() {
        camp = id;
        future = _load();
      });

  @override
  Widget build(BuildContext context) {
    final embed = widget.embed;
    final body = FutureBuilder<(List<dynamic>, List<Map<String, dynamic>>)>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(
            message: 'পূজার প্রণামীর তথ্য লোড হচ্ছে...',
          );
        }

        if (snapshot.hasError) {
          return EmptyView(
            title: 'তথ্য লোড করা যায়নি',
            message: ApiClient.messageFrom(snapshot.error!),
          );
        }

        final (data, lists) = snapshot.data!;
        if (data.isEmpty && lists.length < 2) {
          return const EmptyView(
            title: 'কোনো তথ্য পাওয়া যায়নি',
            message: 'পূজার প্রণামীর কোনো তথ্য এখনো যুক্ত করা হয়নি।',
          );
        }

        final now = lists.where((c) => camp.isEmpty ? c['current'] == true : c['_id'] == camp).firstOrNull;
        final title = '${now?['title'] ?? 'পূজার প্রণামী'}';

            return ListView.builder(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                embed ? 96 : 28,
              ),
              itemCount: data.length + 2,
              itemBuilder: (context, i) {
                if (i == 0) {
                  final heading = Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: RbcColors.accent,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(.06),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: RbcColors.onAccent,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        height: 1.35,
                      ),
                    ),
                  );
                  if (lists.length < 2) return heading;
                  return Column(children: [
                    heading,
                    SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final c in lists)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text('${c['title'] ?? ''}'),
                                selected: c['_id'] == now?['_id'],
                                selectedColor: RbcColors.accent,
                                onSelected: (_) => _pick('${c['_id']}'),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ]);
                }

                if (i == 1) {
                  return const ProTableHeader(
                    columns: [
                      'নাম',
                      'ধার্যকৃত অর্থ',
                      'প্রদানকৃত অর্থ',
                    ],
                  );
                }

                final item = data[i - 2];

                if (item is! Map) {
                  return const SizedBox.shrink();
                }

                return ProTableRow(
                  values: [
                    '${item['name'] ?? ''}',
                    '${item['fixedTk'] ?? ''}',
                    '${item['paidTk'] ?? ''}',
                  ],
                );
              },
            );
      },
    );

    if (embed) return body;

    return Scaffold(
      backgroundColor: RbcColors.page,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('পূজার প্রণামী'), actions: const [MenuButton()]),
      body: body,
    );
  }
}