import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_background.dart';
import '../../models/chaingpt_event_model.dart';
import '../../services/chaingpt_events_service.dart';


class EventsScreen extends StatefulWidget {
  const EventsScreen({Key? key}) : super(key: key);

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen>
    with TickerProviderStateMixin {
  final ChainGPTEventsService _service = ChainGPTEventsService();

  List<ChainGPTEvent> _events = [];
  bool _loading = true;
  String? _error;
  String _activeFilter = 'all'; // all | active | upcoming | completed

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.fetchEvents();
      if (mounted) setState(() => _events = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<ChainGPTEvent> get _filtered {
    if (_activeFilter == 'all') return _events;
    final target = EventStatus.values.firstWhere(
      (s) => s.name == _activeFilter,
      orElse: () => EventStatus.completed,
    );
    return _events.where((e) => e.status == target).toList();
  }

  int _countByStatus(String filter) {
    if (filter == 'all') return _events.length;
    final target = EventStatus.values.firstWhere(
      (s) => s.name == filter,
      orElse: () => EventStatus.completed,
    );
    return _events.where((e) => e.status == target).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(),
                Expanded(
                  child: _loading
                      ? _buildLoading()
                      : _error != null
                          ? _buildError()
                          : _buildContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── App Bar ───
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                color: AppTheme.textSecondary, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 4),
          Text(
            'All ',
            style: GoogleFonts.spaceGrotesk(
              color: AppTheme.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          ShaderMask(
            shaderCallback: (bounds) =>
                AppTheme.primaryGradient.createShader(bounds),
            child: Text(
              'Events',
              style: GoogleFonts.spaceGrotesk(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Spacer(),
          // Refresh button
          GestureDetector(
            onTap: _loadEvents,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.glassBg,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: const Icon(Icons.refresh,
                  color: AppTheme.textSecondary, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Content ───
  Widget _buildContent() {
    final events = _filtered;
    return RefreshIndicator(
      color: AppTheme.neonCyan,
      backgroundColor: AppTheme.cardSurface,
      onRefresh: _loadEvents,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          // Subtitle
          Text(
            'Discover and participate in active campaigns. Generate & mint exclusive NFTs for a chance to win exciting rewards!',
            style: GoogleFonts.inter(
              color: AppTheme.textTertiary,
              fontSize: 13,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 24),
          // Filter tabs
          _buildFilterTabs(),
          const SizedBox(height: 28),
          // Events list
          if (events.isEmpty)
            _buildEmpty()
          else
            ...events.map((e) => _buildEventCard(e)),
        ],
      ),
    );
  }

  // ─── Filter Tabs ───
  Widget _buildFilterTabs() {
    final tabs = [
      {'label': 'All Events', 'value': 'all'},
      {'label': 'Active', 'value': 'active'},
      {'label': 'Upcoming', 'value': 'upcoming'},
      {'label': 'Completed', 'value': 'completed'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tabs.map((tab) {
          final isActive = _activeFilter == tab['value'];
          final count = _countByStatus(tab['value']!);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _activeFilter = tab['value']!),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppTheme.neonCyan.withOpacity(0.08)
                      : AppTheme.glassBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isActive
                        ? AppTheme.neonCyan.withOpacity(0.25)
                        : AppTheme.glassBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      tab['label']!,
                      style: GoogleFonts.spaceGrotesk(
                        color: isActive
                            ? AppTheme.neonCyan
                            : AppTheme.textTertiary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppTheme.neonCyan.withOpacity(0.15)
                            : Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$count',
                        style: GoogleFonts.jetBrainsMono(
                          color: isActive
                              ? AppTheme.neonCyan
                              : AppTheme.textTertiary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Event Card ───
  Widget _buildEventCard(ChainGPTEvent event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image / Placeholder
          _buildEventImage(event),
          // Content
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date row + status badge
                _buildDateRow(event),
                const SizedBox(height: 12),
                // Title
                Text(
                  event.title,
                  style: GoogleFonts.spaceGrotesk(
                    color: AppTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                // Description
                Text(
                  event.description.length > 150
                      ? '${event.description.substring(0, 150)}...'
                      : event.description,
                  style: GoogleFonts.inter(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 16),
                // Stats row
                _buildStatsRow(event),
                const SizedBox(height: 16),
                // Footer: partners + view button
                _buildFooter(event),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Event Image / Gradient Placeholder ───
  Widget _buildEventImage(ChainGPTEvent event) {
    if (event.coverImage.isNotEmpty) {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: Image.network(
          event.coverImage,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildPlaceholder(event),
        ),
      );
    }
    return _buildPlaceholder(event);
  }

  Widget _buildPlaceholder(ChainGPTEvent event) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              event.colors.from.withOpacity(0.15),
              event.colors.to.withOpacity(0.15),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // Floating shapes
            _buildFloatingShape(
              event.colors.from.withOpacity(0.12),
              80,
              80,
              0.15,
              0.2,
              12,
            ),
            _buildFloatingShape(
              event.colors.to.withOpacity(0.12),
              60,
              60,
              0.6,
              0.55,
              60,
            ),
            _buildFloatingShape(
              event.colors.from.withOpacity(0.12),
              100,
              40,
              0.25,
              0.7,
              20,
            ),
            // Radial glow
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.4, 0.0),
                    radius: 0.8,
                    colors: [
                      Colors.white.withOpacity(0.06),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Emoji
            Center(
              child: Text(
                event.emoji,
                style: const TextStyle(fontSize: 64),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingShape(
      Color color, double w, double h, double fx, double fy, double radius) {
    return Positioned(
      left: fx * MediaQuery.of(context).size.width * 0.85,
      top: fy * 200,
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }

  // ─── Date Row ───
  Widget _buildDateRow(ChainGPTEvent event) {
    return Row(
      children: [
        Icon(Icons.calendar_today, color: AppTheme.textTertiary, size: 14),
        const SizedBox(width: 8),
        Text(
          event.dateRange,
          style: GoogleFonts.jetBrainsMono(
            color: AppTheme.textTertiary,
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 12),
        _buildStatusBadge(event.status),
      ],
    );
  }

  Widget _buildStatusBadge(EventStatus status) {
    Color color;
    String label;
    switch (status) {
      case EventStatus.active:
        color = AppTheme.neonGreen;
        label = 'ACTIVE';
        break;
      case EventStatus.upcoming:
        color = AppTheme.neonCyan;
        label = 'UPCOMING';
        break;
      case EventStatus.completed:
        color = AppTheme.textTertiary;
        label = 'COMPLETED';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        label,
        style: GoogleFonts.jetBrainsMono(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
    );
  }

  // ─── Stats Row ───
  Widget _buildStatsRow(ChainGPTEvent event) {
    return Container(
      padding: const EdgeInsets.only(top: 14),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppTheme.glassBorder),
        ),
      ),
      child: Row(
        children: [
          _buildStat(Icons.people_outline, 'Participants',
              event.stats.participants),
          const SizedBox(width: 20),
          _buildStat(Icons.hexagon_outlined, 'Minted NFTs',
              event.stats.mintedNfts),
          const SizedBox(width: 20),
          _buildStat(Icons.emoji_events_outlined, 'Reward',
              event.stats.reward),
        ],
      ),
    );
  }

  Widget _buildStat(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.textTertiary, size: 11),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.textTertiary,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.spaceGrotesk(
              color: AppTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Footer ───
  Widget _buildFooter(ChainGPTEvent event) {
    return Row(
      children: [
        // Partners
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: event.partners.map((p) {
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (p.logo.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            p.logo,
                            width: 16,
                            height: 16,
                            errorBuilder: (_, __, ___) => const Text('⚡',
                                style: TextStyle(fontSize: 12)),
                          ),
                        )
                      else
                        const Text('⚡', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 6),
                      Text(
                        p.name,
                        style: GoogleFonts.inter(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // View Event button
        GestureDetector(
          onTap: () => _openLink(event.link),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white.withOpacity(0.15)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'VIEW',
                  style: GoogleFonts.spaceGrotesk(
                    color: AppTheme.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_outward,
                    color: AppTheme.textPrimary, size: 12),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openLink(String url) async {
    if (url == '#') return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ─── Loading ───
  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppTheme.neonCyan,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Loading events...',
            style: GoogleFonts.inter(
              color: AppTheme.textTertiary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Empty ───
  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📭', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            Text(
              'No $_activeFilter events at the moment.',
              style: GoogleFonts.inter(
                color: AppTheme.textTertiary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Error ───
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⚠️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            Text(
              'Error loading events',
              style: GoogleFonts.spaceGrotesk(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: AppTheme.textTertiary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _loadEvents,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.neonCyan.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.neonCyan.withOpacity(0.25)),
                ),
                child: Text(
                  'Retry',
                  style: GoogleFonts.spaceGrotesk(
                    color: AppTheme.neonCyan,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
