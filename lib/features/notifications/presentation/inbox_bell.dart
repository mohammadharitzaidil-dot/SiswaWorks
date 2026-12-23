import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/bilingual.dart';
import '../data/inbox_repository.dart';
import 'inbox_screen.dart';

/// App-bar bell with an unread count. Opens the inbox, and pops up a banner
/// when a new message arrives while the app is open.
class InboxBell extends StatefulWidget {
  const InboxBell({
    super.key,
    required this.db,
    required this.uid,
    required this.isOrganization,
  });

  final FirebaseFirestore db;
  final String uid;
  final bool isOrganization;

  @override
  State<InboxBell> createState() => _InboxBellState();
}

class _InboxBellState extends State<InboxBell> {
  StreamSubscription<List<InboxItem>>? _subscription;
  List<InboxItem> _unread = const [];

  /// Messages already seen by this widget; null until the first snapshot, so
  /// messages waiting at start-up are counted but not announced.
  Set<String>? _known;

  @override
  void initState() {
    super.initState();
    _subscription = InboxRepository(widget.db)
        .watchUnread(widget.uid)
        .listen(_onUnread, onError: (_) {});
  }

  void _onUnread(List<InboxItem> unread) {
    if (!mounted) return;
    final known = _known;
    final fresh = known == null
        ? const <InboxItem>[]
        : unread.where((item) => !known.contains(item.id)).toList();
    _known = {...?known, ...unread.map((item) => item.id)};
    setState(() => _unread = unread);
    if (fresh.isNotEmpty) _announce(fresh.first, fresh.length);
  }

  void _announce(InboxItem item, int count) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final text = describeInboxItem(context, item);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Row(
            children: [
              Icon(text.icon, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  count > 1
                      ? tr(
                          context,
                          en: '$count new messages',
                          ms: '$count mesej baharu',
                        )
                      : '${text.title}: ${text.body}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: tr(context, en: 'View', ms: 'Lihat'),
            onPressed: _openInbox,
          ),
        ),
      );
  }

  void _openInbox() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => InboxScreen(
        db: widget.db,
        uid: widget.uid,
        isOrganization: widget.isOrganization,
      ),
    ),
  );

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = _unread.length;
    return IconButton(
      tooltip: count == 0
          ? tr(context, en: 'Inbox', ms: 'Peti Masuk')
          : tr(
              context,
              en: 'Inbox, $count unread',
              ms: 'Peti Masuk, $count belum dibaca',
            ),
      onPressed: _openInbox,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '99+' : '$count'),
        child: Icon(
          count > 0
              ? Icons.notifications_active_outlined
              : Icons.notifications_none_rounded,
        ),
      ),
    );
  }
}
