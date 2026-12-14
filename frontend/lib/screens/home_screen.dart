import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/category_model.dart';
import '../models/field_model.dart';
import '../services/api_exception.dart';
import '../services/field_service.dart';
import '../utils/app_strings.dart';
import '../widgets/language_toggle_button.dart';
import '../utils/formatters.dart';
import '../widgets/field_visual.dart';
import 'field_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.onBookingCreated,
    required this.onPaymentCompleted,
    required this.themeMode,
    required this.onToggleTheme,
    super.key,
  });

  final VoidCallback onBookingCreated;
  final VoidCallback onPaymentCompleted;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _fieldService = FieldService();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final List<CategoryModel> _categories = [];
  List<FieldModel> _fields = [];
  int? _selectedCategoryId;
  String _sortBy = 'default';
  Timer? _searchDebounce;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final categories = await _fieldService.getCategories();
      final fields = await _fieldService.getFields();
      if (!mounted) return;
      setState(() {
        _categories
          ..clear()
          ..addAll(categories);
        _fields = fields;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadFields() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fields = await _fieldService.getFields(
        categoryId: _selectedCategoryId,
        search: _searchController.text,
      );
      if (mounted) setState(() => _fields = fields);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), _loadFields);
  }

  List<FieldModel> get _sortedFields {
    final fields = List<FieldModel>.of(_fields);
    switch (_sortBy) {
      case 'price_asc':
        fields.sort((a, b) => a.pricePerHour.compareTo(b.pricePerHour));
      case 'price_desc':
        fields.sort((a, b) => b.pricePerHour.compareTo(a.pricePerHour));
      case 'rating_desc':
        fields.sort((a, b) => b.averageRating.compareTo(a.averageRating));
    }
    return fields;
  }

  String _sortLabel(BuildContext context, String sortBy) {
    switch (sortBy) {
      case 'price_asc':
        return tr(context, 'Harga Termurah', 'Lowest Price');
      case 'price_desc':
        return tr(context, 'Harga Termahal', 'Highest Price');
      case 'rating_desc':
        return tr(context, 'Rating Tertinggi', 'Highest Rating');
      default:
        return tr(context, 'Default', 'Recommended');
    }
  }

  Future<void> _openField(FieldModel field) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FieldDetailScreen(
          field: field,
          onBookingCreated: widget.onBookingCreated,
          onPaymentCompleted: widget.onPaymentCompleted,
        ),
      ),
    );
    if (mounted) _loadFields();
  }

  @override
  Widget build(BuildContext context) {
    final sortedFields = _sortedFields;
    final sortIsActive = _sortBy != 'default';
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.sports_soccer_rounded,
                color: Theme.of(context).colorScheme.onPrimary,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'AYO SEWA',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
            ),
          ],
        ),
        actions: [
          const LanguageToggleButton(),
          IconButton(
            tooltip: widget.themeMode == ThemeMode.dark
                ? tr(context, 'Aktifkan tema terang', 'Switch to light mode')
                : tr(context, 'Aktifkan tema gelap', 'Switch to dark mode'),
            onPressed: widget.onToggleTheme,
            icon: Icon(
              widget.themeMode == ThemeMode.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          IconButton(
            tooltip: tr(context, 'Muat ulang', 'Refresh'),
            onPressed: _loading ? null : _loadInitial,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadInitial,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1120
                ? 3
                : constraints.maxWidth >= 700
                ? 2
                : 1;
            return ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                _WelcomeBanner(
                  onBrowse: () {
                    _scrollController.animateTo(
                      260,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOut,
                    );
                  },
                ),
                const SizedBox(height: 25),
                Text(
                  tr(context, 'Cari lapangan', 'Search fields'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: tr(
                            context,
                            'Cari nama atau lokasi lapangan',
                            'Search field name or location',
                          ),
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: tr(
                                    context,
                                    'Hapus pencarian',
                                    'Clear search',
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    _loadFields();
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    PopupMenuButton<String>(
                      tooltip: tr(context, 'Urutkan lapangan', 'Sort fields'),
                      padding: EdgeInsets.zero,
                      onSelected: (value) => setState(() => _sortBy = value),
                      itemBuilder: (context) => [
                        for (final option in [
                          'default',
                          'price_asc',
                          'price_desc',
                          'rating_desc',
                        ])
                          PopupMenuItem<String>(
                            value: option,
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  child: _sortBy == option
                                      ? const Icon(Icons.check, size: 18)
                                      : null,
                                ),
                                Text(_sortLabel(context, option)),
                              ],
                            ),
                          ),
                      ],
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: sortIsActive
                              ? Colors.deepOrange.withValues(alpha: 0.12)
                              : Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: sortIsActive
                                ? Colors.deepOrange
                                : Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.sort_rounded,
                              color: sortIsActive
                                  ? Colors.deepOrange
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              tr(context, 'Urutkan', 'Sort'),
                              style: TextStyle(
                                color: sortIsActive
                                    ? Colors.deepOrange
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _CategoryChip(
                        label: tr(context, 'Semua', 'All'),
                        selected: _selectedCategoryId == null,
                        onTap: () => _selectCategory(null),
                      ),
                      ..._categories.map(
                        (category) => _CategoryChip(
                          label: _categoryDisplayName(context, category.name),
                          selected: _selectedCategoryId == category.id,
                          onTap: () => _selectCategory(category.id),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(context, 'Lapangan pilihan', 'Featured fields'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    Text(
                      tr(
                        context,
                        '${sortedFields.length} tersedia',
                        '${sortedFields.length} available',
                      ),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (_loading) ...[
                  const SizedBox(height: 14),
                  const LinearProgressIndicator(),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  _InlineError(message: _error!, onRetry: _loadFields),
                ],
                const SizedBox(height: 14),
                if (!_loading && sortedFields.isEmpty && _error == null)
                  const _EmptyFields()
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: sortedFields.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: columns == 1 ? 1.45 : 1.13,
                    ),
                    itemBuilder: (context, index) {
                      final field = sortedFields[index];
                      return _FieldCard(
                        field: field,
                        onTap: () => _openField(field),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _selectCategory(int? categoryId) {
    if (_selectedCategoryId == categoryId) return;
    setState(() => _selectedCategoryId = categoryId);
    _loadFields();
  }
}

String _categoryDisplayName(BuildContext context, String name) {
  if (name.trim().toLowerCase() == 'minisoccer') {
    return tr(context, 'Mini Soccer', 'Mini Soccer');
  }
  return name;
}

class _WelcomeBanner extends StatefulWidget {
  const _WelcomeBanner({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  State<_WelcomeBanner> createState() => _WelcomeBannerState();
}

class _WelcomeBannerState extends State<_WelcomeBanner>
    with TickerProviderStateMixin {
  late final AnimationController _motionController;
  late final AnimationController _entranceController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;
  bool _buttonHovered = false;

  @override
  void initState() {
    super.initState();
    _motionController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
    final entranceCurve = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _fadeIn = entranceCurve;
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(entranceCurve);
    _entranceController.forward();
  }

  @override
  void dispose() {
    _motionController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 430;
        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _motionController,
                      builder: (context, _) => CustomPaint(
                        painter: _HeroBackgroundPainter(
                          progress: _motionController.value,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: compact ? -21 : 0,
                  top: compact ? -4 : 4,
                  child: _AnimatedSportBall(
                    controller: _motionController,
                    size: compact ? 144 : 176,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(23),
                  child: FadeTransition(
                    opacity: _fadeIn,
                    child: SlideTransition(
                      position: _slideUp,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth:
                              constraints.maxWidth * (compact ? 0.64 : 0.68),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.17),
                                ),
                              ),
                              child: Text(
                                tr(context, 'WAKTUNYA MAIN', 'TIME TO PLAY'),
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              tr(
                                context,
                                'Main bareng,\nbooking gampang.',
                                'Play together,\nbook easily.',
                              ),
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimary,
                                    fontSize: compact ? 22 : null,
                                    fontWeight: FontWeight.w900,
                                    height: 1.12,
                                    letterSpacing: -0.8,
                                  ),
                            ),
                            const SizedBox(height: 9),
                            Text(
                              tr(
                                context,
                                'Futsal, padel, dan minisoccer ada di sini.',
                                'Futsal, padel, and minisoccer are right here.',
                              ),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onPrimary
                                    .withValues(alpha: 0.82),
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  onEnter: (_) =>
                                      setState(() => _buttonHovered = true),
                                  onExit: (_) =>
                                      setState(() => _buttonHovered = false),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOut,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(30),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: _buttonHovered ? 0.23 : 0.12,
                                          ),
                                          blurRadius: _buttonHovered ? 18 : 8,
                                          offset: Offset(
                                            0,
                                            _buttonHovered ? 7 : 3,
                                          ),
                                        ),
                                      ],
                                    ),
                                    child: FilledButton.tonal(
                                      onPressed: widget.onBrowse,
                                      style: FilledButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xFFC62828,
                                        ),
                                        backgroundColor: Colors.white,
                                        elevation: _buttonHovered ? 5 : 1,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                      ),
                                      child: Text(
                                        tr(
                                          context,
                                          'Jelajahi lapangan',
                                          'Explore fields',
                                        ),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _GooglePlayBadge(
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          tr(
                                            context,
                                            'Aplikasi AYO SEWA segera hadir di Google Play!',
                                            'AYO SEWA is coming soon to Google Play!',
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GooglePlayBadge extends StatelessWidget {
  const _GooglePlayBadge({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(24);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF141414),
              borderRadius: borderRadius,
              border: Border.all(color: Colors.white24),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: Size(16, 16),
                  painter: _PlayStoreLogoPainter(),
                ),
                SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GET IT ON',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      'Google Play',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayStoreLogoPainter extends CustomPainter {
  const _PlayStoreLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 16;
    final scaleY = size.height / 16;
    canvas.save();
    canvas.scale(scaleX, scaleY);
    _drawPolygon(canvas, const [
      Offset(1.5, 1.2),
      Offset(8.1, 8),
      Offset(1.5, 14.8),
    ], const Color(0xFF4285F4));
    _drawPolygon(canvas, const [
      Offset(1.5, 1.2),
      Offset(14.5, 7.2),
      Offset(9.8, 8),
      Offset(8.1, 8),
    ], const Color(0xFF34A853));
    _drawPolygon(canvas, const [
      Offset(1.5, 14.8),
      Offset(8.1, 8),
      Offset(9.8, 8),
      Offset(14.5, 8.8),
    ], const Color(0xFFFBBC04));
    _drawPolygon(canvas, const [
      Offset(9.8, 8),
      Offset(14.5, 7.2),
      Offset(16, 8),
      Offset(14.5, 8.8),
    ], const Color(0xFFEA4335));
    canvas.restore();
  }

  void _drawPolygon(Canvas canvas, List<Offset> points, Color color) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PlayStoreLogoPainter oldDelegate) => false;
}

class _AnimatedSportBall extends StatelessWidget {
  const _AnimatedSportBall({required this.controller, required this.size});

  final AnimationController controller;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final phase = controller.value * math.pi * 2;
          return Transform.translate(
            offset: Offset(0, math.sin(phase) * 5),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(size),
                  painter: _PulseWavePainter(progress: controller.value),
                ),
                Container(
                  width: size * 0.54,
                  height: size * 0.54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.12),
                        blurRadius: 28,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Center(
                    child: RotationTransition(
                      turns: controller,
                      child: Icon(
                        Icons.sports_soccer_rounded,
                        size: size * 0.37,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeroBackgroundPainter extends CustomPainter {
  const _HeroBackgroundPainter({required this.progress, required this.isDark});

  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final lineColor = Colors.white.withValues(alpha: isDark ? 0.09 : 0.14);
    final fieldPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final center = Offset(
      size.width * 0.84 + math.sin(progress * math.pi * 2) * 8,
      size.height * 0.52,
    );
    final radius = size.height * 0.53;

    canvas.drawCircle(center, radius, fieldPaint);
    canvas.drawCircle(center, radius * 0.48, fieldPaint);
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      fieldPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * 0.99, center.dy),
          width: size.height * 0.58,
          height: size.height * 0.8,
        ),
        const Radius.circular(12),
      ),
      fieldPaint,
    );

    final streakPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.035 : 0.055)
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index++) {
      final drift = math.sin(progress * math.pi * 2 + index) * 12;
      final x = size.width * (0.56 + index * 0.12) + drift;
      canvas.drawLine(
        Offset(x, -10),
        Offset(x + size.height * 0.38, size.height + 10),
        streakPaint,
      );
    }

    final lightPaint = Paint();
    for (var index = 0; index < 5; index++) {
      final particleProgress = (progress + index * 0.2) % 1;
      final x = size.width * (0.62 + index * 0.075);
      final y = size.height * (0.2 + particleProgress * 0.66);
      lightPaint.color = Colors.white.withValues(
        alpha: (1 - particleProgress) * 0.3,
      );
      canvas.drawCircle(Offset(x, y), 1.5 + (index % 2), lightPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeroBackgroundPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}

class _PulseWavePainter extends CustomPainter {
  const _PulseWavePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var index = 0; index < 3; index++) {
      final phase = (progress + index / 3) % 1;
      paint.color = Colors.white.withValues(alpha: (1 - phase) * 0.25);
      canvas.drawCircle(center, size.width * (0.25 + phase * 0.25), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PulseWavePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: Theme.of(context).colorScheme.primary,
        backgroundColor: Theme.of(context).colorScheme.surface,
        side: BorderSide(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outlineVariant,
        ),
        labelStyle: TextStyle(
          color: selected
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  const _FieldCard({required this.field, required this.onTap});

  final FieldModel field;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FieldVisual(
                  category: field.categoryName,
                  imageUrl: field.imageUrl,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      field.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _FieldRatingBadge(
                    averageRating: field.averageRating,
                    totalReviews: field.totalReviews,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${formatTime(field.openHour)} - ${formatTime(field.closeHour)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                '${formatRupiah(field.pricePerHour)} ${tr(context, '/ jam', '/ hour')}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldRatingBadge extends StatelessWidget {
  const _FieldRatingBadge({
    required this.averageRating,
    required this.totalReviews,
  });

  final double averageRating;
  final int totalReviews;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Colors.amber, size: 15),
          const SizedBox(width: 2),
          Text(
            totalReviews == 0
                ? tr(context, 'Baru', 'New')
                : averageRating.toStringAsFixed(1),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
          ),
          if (totalReviews > 0) ...[
            const SizedBox(width: 2),
            Text(
              '($totalReviews)',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyFields extends StatelessWidget {
  const _EmptyFields();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42),
      child: Column(
        children: [
          Icon(
            Icons.sports_outlined,
            size: 50,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            tr(context, 'Lapangan tidak ditemukan', 'No fields found'),
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(
            tr(
              context,
              'Coba ubah kategori atau kata kunci.',
              'Try changing the category or search terms.',
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
                fontSize: 13,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(tr(context, 'Coba lagi', 'Try again')),
          ),
        ],
      ),
    );
  }
}
