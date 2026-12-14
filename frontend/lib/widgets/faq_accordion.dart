import 'package:flutter/material.dart';

import '../utils/app_strings.dart';

class FaqAccordion extends StatefulWidget {
  const FaqAccordion({super.key});

  @override
  State<FaqAccordion> createState() => _FaqAccordionState();
}

class _FaqAccordionState extends State<FaqAccordion> {
  int? expandedIndex;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        question: tr(
          context,
          'Berapa harga sewa lapangan futsal di AYO saat ini?',
          'How much does it cost to rent a futsal field?',
        ),
        answer: tr(
          context,
          'Tarif normal mulai Rp100.000/jam di Nisrina Futsal Center dan Rp120.000/jam di Baskhara Futsal Arena.',
          'Standard rates start at Rp100,000/hour at Nisrina Futsal Center and Rp120,000/hour at Baskhara Futsal Arena.',
        ),
      ),
      (
        question: tr(
          context,
          'Apakah harga sewa lapangan berbeda setiap jam?',
          'Do rental prices vary by time of day?',
        ),
        answer: tr(
          context,
          'Ya, pada jam favorit malam hari pukul 18.00–22.00 berlaku tarif Prime Time (+20%) dari harga dasar.',
          'Yes. Prime Time rates (+20%) apply during popular evening hours from 18:00 to 22:00.',
        ),
      ),
      (
        question: tr(
          context,
          'Bagaimana cara memesan lapangan dan melakukan pembayaran?',
          'How do I book a field and pay?',
        ),
        answer: tr(
          context,
          'Pilih venue, tanggal, dan jam main, masukkan kode promo bila ada, lalu selesaikan pembayaran hingga status Lunas.',
          'Choose a venue, date, and time, enter a promo code if you have one, then complete payment.',
        ),
      ),
      (
        question: tr(
          context,
          'Apakah ada kode promo khusus untuk penyewaan lapangan?',
          'Are there any rental promo codes?',
        ),
        answer: tr(
          context,
          'Gunakan kode MAINBARENG15 untuk diskon 15%.',
          'Use code MAINBARENG15 for 15% off.',
        ),
      ),
      (
        question: tr(
          context,
          'Bagaimana cara menggunakan E-Tiket QR Code saat tiba di venue?',
          'How do I use my QR e-ticket at the venue?',
        ),
        answer: tr(
          context,
          'Buka menu Riwayat Pesanan pada pesanan berstatus Lunas, tekan "Lihat E-Tiket QR", lalu tunjukkan tiket atau tekan Check-In saat tiba di lapangan.',
          'Open a paid booking in your booking history, tap "View QR E-Ticket", then show the ticket or tap Check-In when you arrive.',
        ),
      ),
    ];
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.help_outline_rounded, color: colorScheme.primary),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                tr(
                  context,
                  'Pertanyaan yang Sering Diajukan (FAQ)',
                  'Frequently Asked Questions (FAQ)',
                ),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < items.length; index++) ...[
          _FaqItem(
            question: items[index].question,
            answer: items[index].answer,
            isExpanded: expandedIndex == index,
            onTap: () => setState(
              () => expandedIndex = expandedIndex == index ? null : index,
            ),
          ),
          if (index < items.length - 1)
            Divider(height: 1, color: colorScheme.outlineVariant),
        ],
      ],
    );
  }
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({
    required this.question,
    required this.answer,
    required this.isExpanded,
    required this.onTap,
  });

  final String question;
  final String answer;
  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: isExpanded,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      question,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    isExpanded ? Icons.remove : Icons.add,
                    color: colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: isExpanded
              ? Padding(
                  padding: const EdgeInsets.only(right: 40, bottom: 14),
                  child: Text(
                    answer,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.55,
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity, height: 0),
        ),
      ],
    );
  }
}
