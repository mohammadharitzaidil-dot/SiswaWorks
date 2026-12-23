import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../jobs/presentation/job_detail_screen.dart';
import '../data/inbox_repository.dart';

/// Wording, icon and tone for one inbox message, in the current language.
({String title, String body, IconData icon, Tone tone}) describeInboxItem(
  BuildContext context,
  InboxItem item,
) => switch (item.type) {
  InboxType.applicationSubmitted => (
    title: tr(context, en: 'New applicant', ms: 'Pemohon baharu'),
    body: tr(
      context,
      en: '${item.actorName} applied for "${item.jobTitle}".',
      ms: '${item.actorName} memohon untuk "${item.jobTitle}".',
    ),
    icon: Icons.person_add_alt_1_outlined,
    tone: Tone.info,
  ),
  InboxType.applicationAccepted => (
    title: tr(context, en: 'Application accepted', ms: 'Permohonan diterima'),
    body: tr(
      context,
      en: 'Congratulations! You were accepted for "${item.jobTitle}".',
      ms: 'Tahniah! Anda diterima untuk "${item.jobTitle}".',
    ),
    icon: Icons.celebration_outlined,
    tone: Tone.success,
  ),
  InboxType.applicationRejected => (
    title: tr(
      context,
      en: 'Application not successful',
      ms: 'Permohonan tidak berjaya',
    ),
    body: tr(
      context,
      en: 'Your application for "${item.jobTitle}" was not accepted this time.',
      ms: 'Permohonan anda untuk "${item.jobTitle}" tidak diterima kali ini.',
    ),
    icon: Icons.info_outline,
    tone: Tone.neutral,
  ),
};

String _ago(BuildContext context, DateTime? time) {
  if (time == null) return tr(context, en: 'Just now', ms: 'Baru sahaja');
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return tr(context, en: 'Just now', ms: 'Baru sahaja');
  if (diff.inHours < 1) {
    return tr(
      context,
      en: '${diff.inMinutes} min ago',
      ms: '${diff.inMinutes} min lalu',
    );
  }
  if (diff.inDays < 1) {
    return tr(
      context,
      en: '${diff.inHours} h ago',
      ms: '${diff.inHours} jam lalu',
    );
  }
  if (diff.inDays < 7) {
    return tr(
      context,
      en: '${diff.inDays} d ago',
      ms: '${diff.inDays} hari lalu',
    );
  }
  return friendlyMytDate(context, time);
}

/// Opens the job a message is about, marking the message read.
Future<void> openInboxItem(
  BuildContext context, {
  required FirebaseFirestore db,
  required String uid,
  required bool isOrganization,
  required InboxItem item,
}) async {
  if (!item.read) unawaited(InboxRepository(db).markRead(uid, item.id));
  if (item.jobId.isEmpty) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => JobDetailScreen(
        db: db,
        jobId: item.jobId,
        uid: uid,
        isOrganization: isOrganization,
      ),
    ),
  );
}

class InboxScreen extends StatefulWidget {
  const InboxScreen({
    super.key,
    required this.db,
    required this.uid,
    required this.isOrganization,
  });

  final FirebaseFirestore db;
  final String uid;
  final bool isOrganization;

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  late final InboxRepository _repo = InboxRepository(widget.db);
  late Stream<List<InboxItem>> _stream = _repo.watch(widget.uid);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<InboxItem>>(
    stream: _stream,
    builder: (context, snapshot) {
      final items = snapshot.data ?? const <InboxItem>[];
      final unread = items.where((item) => !item.read).toList();
      return Scaffold(
        appBar: AppBar(
          title: Text(tr(context, en: 'Inbox', ms: 'Peti Masuk')),
          actions: [
            if (unread.isNotEmpty)
              TextButton.icon(
                onPressed: () => _repo.markAllRead(widget.uid, unread),
                icon: const Icon(Icons.done_all, size: 20),
                label: Text(
                  tr(context, en: 'Mark all read', ms: 'Tanda semua dibaca'),
                ),
              ),
            const SizedBox(width: AppSpacing.small),
          ],
        ),
        body: SafeArea(child: _body(context, snapshot, items)),
      );
    },
  );

  Widget _body(
    BuildContext context,
    AsyncSnapshot<List<InboxItem>> snapshot,
    List<InboxItem> items,
  ) {
    if (snapshot.hasError) {
      return Center(
        child: StateMessage.error(
          context: context,
          title: tr(
            context,
            en: 'Could not load your inbox',
            ms: 'Gagal memuatkan peti masuk',
          ),
          onRetry: () => setState(() => _stream = _repo.watch(widget.uid)),
        ),
      );
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (items.isEmpty) {
      return Center(
        child: StateMessage(
          icon: Icons.notifications_none_rounded,
          title: tr(context, en: 'No messages yet', ms: 'Tiada mesej lagi'),
          message: widget.isOrganization
              ? tr(
                  context,
                  en: 'You will be told here when students apply to your jobs.',
                  ms: 'Anda akan dimaklumkan di sini apabila pelajar memohon kerja anda.',
                )
              : tr(
                  context,
                  en: 'Updates on your job applications will appear here.',
                  ms: 'Kemas kini permohonan kerja anda akan dipaparkan di sini.',
                ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.medium),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.small),
      itemBuilder: (context, index) {
        final item = items[index];
        return EntranceAnimation(
          index: index,
          child: Dismissible(
            key: ValueKey(item.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              ),
              child: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
            onDismissed: (_) => _repo.delete(widget.uid, item.id),
            child: _InboxTile(
              item: item,
              onTap: () => openInboxItem(
                context,
                db: widget.db,
                uid: widget.uid,
                isOrganization: widget.isOrganization,
                item: item,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InboxTile extends StatelessWidget {
  const _InboxTile({required this.item, required this.onTap});

  final InboxItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final text = describeInboxItem(context, item);
    return Card(
      color: item.read ? null : scheme.primaryContainer.withValues(alpha: 0.45),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(text.icon, tone: text.tone, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            text.title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: item.read
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          _ago(context, item.createdAt),
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text.body,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!item.read) ...[
                const SizedBox(width: 8),
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
