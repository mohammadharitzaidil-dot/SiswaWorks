import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../jobs/presentation/job_detail_screen.dart';

class OrganiserPremiumTab extends StatefulWidget {
  const OrganiserPremiumTab({
    super.key,
    required this.db,
    required this.uid,
    required this.approved,
  });

  final FirebaseFirestore db;
  final String uid;
  final bool approved;

  @override
  State<OrganiserPremiumTab> createState() => _OrganiserPremiumTabState();
}

class _OrganiserPremiumTabState extends State<OrganiserPremiumTab> {
  late final _planStream = widget.db
      .collection('organiser_plans')
      .doc(widget.uid)
      .snapshots();
  late final _ordersStream = widget.db
      .collection('demo_orders')
      .where('ownerOrgUid', isEqualTo: widget.uid)
      .snapshots();

  String _selectedMethod = 'fpx_demo';
  bool _processing = false;
  String? _message;

  Future<void> _openMockCheckout() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final scheme = Theme.of(ctx).colorScheme;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.large),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.workspace_premium, color: scheme.primary),
                    const SizedBox(width: AppSpacing.small),
                    Expanded(
                      child: Text(
                        tr(
                          ctx,
                          en: 'Demo Premium Checkout (Simulation)',
                          ms: 'Pembayaran Simulasi Premium Demo',
                        ),
                        style: Theme.of(ctx).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.small),
                Card(
                  elevation: 0,
                  color: scheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.medium),
                    child: Text(
                      tr(
                        ctx,
                        en: 'Academic E-Commerce Demo (BIT34103): Non-payable simulation. RM 0.00 real charge; creates a verified demo_orders receipt and activates 30-day Premium.',
                        ms: 'Demo E-Dagang Akademik (BIT34103): Simulasi tanpa bayaran sebenar. Caj sebenar RM 0.00; merekodkan resit demo_orders dan mengaktifkan Premium 30 hari.',
                      ),
                      style: TextStyle(color: scheme.onSecondaryContainer),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
                Text(
                  tr(
                    ctx,
                    en: 'Select Simulated Payment Method',
                    ms: 'Pilih Kaedah Pembayaran Simulasi',
                  ),
                  style: Theme.of(ctx).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.small),
                RadioGroup<String>(
                  groupValue: _selectedMethod,
                  onChanged: (v) {
                    if (v != null) {
                      setModalState(() => _selectedMethod = v);
                      setState(() => _selectedMethod = v);
                    }
                  },
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        value: 'fpx_demo',
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          tr(
                            ctx,
                            en: 'FPX Online Banking (Simulated)',
                            ms: 'Perbankan Dalam Talian FPX (Simulasi)',
                          ),
                        ),
                      ),
                      RadioListTile<String>(
                        value: 'siswapay_demo',
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          tr(
                            ctx,
                            en: 'SiswaPay Campus E-Wallet (Simulated)',
                            ms: 'E-Dompet Kampus SiswaPay (Simulasi)',
                          ),
                        ),
                      ),
                      RadioListTile<String>(
                        value: 'card_demo',
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          tr(
                            ctx,
                            en: 'Debit / Credit Card (Simulated)',
                            ms: 'Kad Debit / Kredit (Simulasi)',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      tr(
                        ctx,
                        en: 'SiswaWorks Organiser Premium (30 Days)',
                        ms: 'Premium Penganjur SiswaWorks (30 Hari)',
                      ),
                    ),
                    const Text(
                      'RM 9.90 (DEMO)',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.large),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.verified_outlined),
                  label: Text(
                    tr(
                      ctx,
                      en: 'Complete Simulated Purchase',
                      ms: 'Sahkan Pembelian Simulasi',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (confirmed != true || !mounted) return;
    await _executeSimulatedOrder();
  }

  Future<void> _executeSimulatedOrder() async {
    setState(() {
      _processing = true;
      _message = null;
    });
    try {
      final orderRef = widget.db.collection('demo_orders').doc();
      final planRef = widget.db.collection('organiser_plans').doc(widget.uid);
      final expiresAt = Timestamp.fromDate(
        DateTime.now().toUtc().add(const Duration(days: 30)),
      );

      await widget.db.runTransaction((tx) async {
        tx.set(orderRef, {
          'ownerOrgUid': widget.uid,
          'planId': 'organiser_premium_30d',
          'amountSen': 990,
          'currency': 'MYR',
          'paymentMethod': _selectedMethod,
          'status': 'simulated_paid',
          'isDemo': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
        tx.set(planRef, {
          'ownerOrgUid': widget.uid,
          'tier': 'premium',
          'monthlyQuota': 30,
          'lastOrderId': orderRef.id,
          'startsAt': FieldValue.serverTimestamp(),
          'expiresAt': expiresAt,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      if (mounted) {
        setState(
          () => _message = tr(
            context,
            en: 'Demo Premium activated! Monthly quota upgraded to 30 posts/month and open jobs receive Priority Recommended placement.',
            ms: 'Premium Demo diaktifkan! Kuota bulanan dinaikkan kepada 30 iklan/bulan dan iklan terbuka mendapat keutamaan dalam tab Disyorkan.',
          ),
        );
        final hook = JobDetailScreen.onApplicationSuccess;
        if (hook != null) {
          await hook(
            context,
            tr(
              context,
              en: 'Demo Premium Activated!',
              ms: 'Premium Demo Diaktifkan!',
            ),
            tr(
              context,
              en: '30 posts/month & Featured Organiser priority sorting unlocked for 30 days.',
              ms: '30 iklan/bulan & keutamaan Penganjur Pilihan diaktifkan selama 30 hari.',
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = tr(
            context,
            en: 'Checkout simulation failed. Ensure your organisation is approved and connected.',
            ms: 'Simulasi pembayaran gagal. Pastikan organisasi anda telah diluluskan dan bersambung.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _planStream,
      builder: (context, planSnap) {
        if (!planSnap.hasData && !planSnap.hasError) {
          return const DashboardSkeleton();
        }
        final planData = planSnap.data?.data();
        final expiresAt = (planData?['expiresAt'] as Timestamp?)?.toDate();
        final isPremium =
            planData?['tier'] == 'premium' &&
            expiresAt != null &&
            expiresAt.isAfter(DateTime.now());

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.medium),
          children: [
            Text(
              tr(
                context,
                en: 'SiswaWorks Organiser Plans',
                ms: 'Pelan Penganjur SiswaWorks',
              ),
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                context,
                en: 'Scale campus recruitment during convocation, orientation, and mega faculty festivals.',
                ms: 'Tingkatkan pengambilan kru pelajar semasa konvokesyen, minggu haluan siswa, dan karnival fakulti.',
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            _PlanComparisonCard(
              title: tr(
                context,
                en: 'Free Campus Tier',
                ms: 'Pelan Kampus Percuma',
              ),
              price: tr(context, en: 'RM 0.00 / month', ms: 'RM 0.00 / bulan'),
              highlighted: false,
              activeLabel: !isPremium
                  ? tr(context, en: 'Current Plan', ms: 'Pelan Semasa')
                  : null,
              features: [
                tr(
                  context,
                  en: 'Up to 10 published job posts per month',
                  ms: 'Sehingga 10 iklan kerja diterbitkan sebulan',
                ),
                tr(
                  context,
                  en: 'Standard listing in Recommended & All Jobs',
                  ms: 'Senarai standard dalam Disyorkan & Semua Kerja',
                ),
                tr(
                  context,
                  en: 'Full candidate review (Accept / Reject)',
                  ms: 'Semakan penuh calon (Terima / Tolak)',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.medium),
            _PlanComparisonCard(
              title: tr(
                context,
                en: 'Organiser Premium (Demo)',
                ms: 'Premium Penganjur (Demo)',
              ),
              price: tr(
                context,
                en: 'RM 9.90 / 30 days (Simulated)',
                ms: 'RM 9.90 / 30 hari (Simulasi)',
              ),
              highlighted: true,
              activeLabel: isPremium
                  ? '${tr(context, en: 'Active until', ms: 'Aktif sehingga')} ${formatMytDate(expiresAt)}'
                  : null,
              features: [
                tr(
                  context,
                  en: '3x Monthly Quota: Up to 30 published job posts per month',
                  ms: '3x Kuota Bulanan: Sehingga 30 iklan kerja diterbitkan sebulan',
                ),
                tr(
                  context,
                  en: 'Priority Placement: Sorted first among eligible jobs in Student Recommended tab',
                  ms: 'Susunan Keutamaan: Dipapar teratas bagi kerja layak dalam tab Disyorkan pelajar',
                ),
                tr(
                  context,
                  en: 'Featured Organiser badge on all your open job posts',
                  ms: 'Lencana Penganjur Pilihan pada semua iklan terbuka anda',
                ),
              ],
              action: FilledButton.icon(
                onPressed: _processing || !widget.approved
                    ? null
                    : _openMockCheckout,
                icon: const Icon(Icons.shopping_cart_checkout),
                label: Text(
                  isPremium
                      ? tr(
                          context,
                          en: 'Renew 30-Day Demo Premium',
                          ms: 'Perbaharui 30 Hari Premium Demo',
                        )
                      : tr(
                          context,
                          en: 'Activate Demo Premium (RM 9.90 Sim)',
                          ms: 'Aktifkan Premium Demo (Sim RM 9.90)',
                        ),
                ),
              ),
            ),
            if (_processing) ...[
              const SizedBox(height: AppSpacing.medium),
              const LinearProgressIndicator(),
            ],
            if (_message != null) ...[
              const SizedBox(height: AppSpacing.medium),
              NoticeBanner(message: _message!),
            ],
            const SizedBox(height: AppSpacing.large),
            Text(
              tr(context, en: 'Demo Order Receipts', ms: 'Resit Pesanan Demo'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.small),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _ordersStream,
              builder: (context, orderSnap) {
                if (orderSnap.connectionState == ConnectionState.waiting) {
                  return const SkeletonShimmer(
                    child: SkeletonBox(
                      height: 72,
                      radius: AppSpacing.cardRadius,
                    ),
                  );
                }
                if (!orderSnap.hasData || orderSnap.data!.docs.isEmpty) {
                  return Text(
                    tr(
                      context,
                      en: 'No simulated orders placed yet.',
                      ms: 'Belum ada pesanan simulasi direkodkan.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  );
                }
                final docs = orderSnap.data!.docs.toList()
                  ..sort((a, b) {
                    final aT =
                        (a.data()['createdAt'] as Timestamp?)?.seconds ?? 0;
                    final bT =
                        (b.data()['createdAt'] as Timestamp?)?.seconds ?? 0;
                    return bT.compareTo(aT);
                  });

                return Column(
                  children: [
                    for (final doc in docs)
                      Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.small),
                        child: ListTile(
                          leading: const Icon(Icons.receipt_long_outlined),
                          title: Text(
                            'RM ${(((doc.data()['amountSen'] as num?)?.toInt() ?? 990) / 100).toStringAsFixed(2)} · ${(doc.data()['paymentMethod'] as String? ?? 'demo').toUpperCase()}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '#${doc.id.substring(0, doc.id.length.clamp(0, 8))} · ${formatMytDateTime(doc.data()['createdAt'])} (MYT)',
                          ),
                          trailing: Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              tr(context, en: 'SIMULATED', ms: 'SIMULASI'),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _PlanComparisonCard extends StatelessWidget {
  const _PlanComparisonCard({
    required this.title,
    required this.price,
    required this.highlighted,
    required this.features,
    this.activeLabel,
    this.action,
  });

  final String title;
  final String price;
  final bool highlighted;
  final List<String> features;
  final String? activeLabel;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(
          color: highlighted ? scheme.primary : scheme.outlineVariant,
          width: highlighted ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (highlighted) ...[
                  Icon(Icons.workspace_premium, color: scheme.primary),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                if (activeLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      activeLabel!,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              price,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            for (final item in features)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(item)),
                  ],
                ),
              ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.medium),
              SizedBox(width: double.infinity, child: action),
            ],
          ],
        ),
      ),
    );
  }
}
