import 'package:flutter/material.dart';

class FaqAccordion extends StatefulWidget {
  const FaqAccordion({super.key});

  @override
  State<FaqAccordion> createState() => _FaqAccordionState();
}

class _FaqAccordionState extends State<FaqAccordion> {
  static const _items = [
    (
      question: 'Berapa harga sewa lapangan futsal di AYO saat ini?',
      answer: 'Tarif normal mulai Rp100.000/jam di Nisrina Futsal Center dan Rp120.000/jam di Baskhara Futsal Arena.',
    ),
    (
      question: 'Apakah harga sewa lapangan berbeda setiap jam?',
      answer: 'Ya, pada jam favorit malam hari pukul 18.00–22.00 berlaku tarif Prime Time (+20%) dari harga dasar.',
    ),
    (
      question: 'Bagaimana cara memesan lapangan dan melakukan pembayaran?',
      answer: 'Pilih venue, tanggal, dan jam main, masukkan kode promo bila ada, lalu selesaikan pembayaran hingga status Lunas.',
    ),
    (
      question: 'Apakah ada kode promo khusus untuk penyewaan lapangan?',
      answer: 'Gunakan kode MAINBARENG10 untuk diskon 10% (min. transaksi Rp100.000) atau FUTSALHEMAT untuk potongan langsung Rp15.000.',
    ),
    (
      question:
          'Bagaimana cara menggunakan E-Tiket QR Code saat tiba di venue?',
      answer: 'Buka menu Riwayat Pesanan pada pesanan berstatus Lunas, tekan "Lihat E-Tiket QR", lalu tunjukkan tiket atau tekan Check-In saat tiba di lapangan.',
    ),
  ];

  int? expandedIndex;

  @override
  Widget build(BuildContext context) {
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
                'Pertanyaan yang Sering Diajukan (FAQ)',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < _items.length; index++) ...[
          _FaqItem(
            question: _items[index].question,
            answer: _items[index].answer,
            isExpanded: expandedIndex == index,
            onTap: () => setState(
              () => expandedIndex = expandedIndex == index ? null : index,
            ),
          ),
          if (index < _items.length - 1)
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
