import 'package:flutter/material.dart';

/// Footer row appended to the end of a paginated ListView when more items
/// may exist server-side. Screens grow their query's `limit` and resubscribe
/// on tap - see individual repository `streamX({int? limit})` params.
class LoadMoreFooter extends StatelessWidget {
  const LoadMoreFooter({super.key, required this.onLoadMore});

  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: OutlinedButton.icon(
          onPressed: onLoadMore,
          icon: const Icon(Icons.expand_more),
          label: const Text('Load more'),
        ),
      ),
    );
  }
}
