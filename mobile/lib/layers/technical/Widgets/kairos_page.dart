import 'package:flutter/material.dart';

class KairosPage extends StatelessWidget {
  const KairosPage({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.onRefresh,
    this.floatingActionButton,
    this.showsBackButton = true,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final Future<void> Function()? onRefresh;
  final Widget? floatingActionButton;
  final bool showsBackButton;

  @override
  Widget build(BuildContext context) {
    final content = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(height: 16),
          child,
        ],
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions, automaticallyImplyLeading: showsBackButton),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        top: false,
        child: onRefresh == null ? content : RefreshIndicator(onRefresh: onRefresh!, child: content),
      ),
    );
  }
}
