import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/chaingpt_event_model.dart';

/// Service to fetch ChainGPT NFT events from the public API.
/// Mirrors the web's chaingpt-events.ts logic.
class ChainGPTEventsService {
  static const String _endpoint =
      'https://nftgenapi.chaingpt.org/api/event/public?sortBy=createdAt&sortOrder=desc&limit=100&pageNo=1';

  static const List<EventColors> _colorPresets = [
    EventColors(from: Color(0xFF00F0FF), to: Color(0xFF8B5CF6)),
    EventColors(from: Color(0xFFFF9500), to: Color(0xFFFF006E)),
    EventColors(from: Color(0xFF00FF87), to: Color(0xFF00F0FF)),
    EventColors(from: Color(0xFF8B5CF6), to: Color(0xFF3B82F6)),
    EventColors(from: Color(0xFFFF006E), to: Color(0xFFFF9500)),
    EventColors(from: Color(0xFF3B82F6), to: Color(0xFF00FF87)),
  ];

  static const List<String> _emojiPresets = [
    '🎉', '🚀', '🎨', '👾', '💎', '⚙️', '🏰', '🎶', '🔥', '🛡️', '🌊', '🎮', '🎂',
  ];

  // ── Helpers ──

  static String _formatDate(String iso) {
    try {
      final d = DateTime.parse(iso);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${months[d.month - 1]} ${d.day}';
    } catch (_) {
      return iso;
    }
  }

  static String _formatNumber(num n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) {
      final str = n.toString();
      final parts = <String>[];
      for (var i = str.length; i > 0; i -= 3) {
        final start = i - 3 < 0 ? 0 : i - 3;
        parts.insert(0, str.substring(start, i));
      }
      return parts.join(',');
    }
    return n.toString();
  }

  static String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#x27;', "'")
        .replaceAll('&#39;', "'");
  }

  static EventStatus _mapStatus(String? apiStatus) {
    final s = (apiStatus ?? '').toLowerCase();
    if (s == 'live' || s == 'active') return EventStatus.active;
    if (s == 'upcoming') return EventStatus.upcoming;
    return EventStatus.completed;
  }

  // ── Public API ──

  Future<List<ChainGPTEvent>> fetchEvents() async {
    try {
      final response = await http
          .get(Uri.parse(_endpoint), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('API returned ${response.statusCode}');
      }

      final body = json.decode(response.body);

      // The API can wrap events in different ways
      List<dynamic> rawEvents;
      if (body is Map) {
        rawEvents = body['data']?['events'] ??
            body['events'] ??
            body['data'] ??
            [];
      } else {
        rawEvents = [];
      }

      if (rawEvents.isEmpty) {
        return _getFallbackEvents();
      }

      return rawEvents.asMap().entries.map((entry) {
        final i = entry.key;
        final e = entry.value as Map<String, dynamic>;

        final status = _mapStatus(e['status'] as String?);
        final stats = (e['completionStats'] ?? {}) as Map<String, dynamic>;
        final pricePool = (e['pricePool'] ?? {}) as Map<String, dynamic>;

        final startTime = e['startTime']?.toString() ?? '';
        final endTime = e['endTime']?.toString() ?? '';

        return ChainGPTEvent(
          id: e['_id']?.toString() ?? e['id']?.toString() ?? 'event-$i',
          title: e['title']?.toString() ?? 'Untitled Event',
          slug: e['slug']?.toString() ?? '',
          dateRange: '${_formatDate(startTime)} – ${_formatDate(endTime)}',
          startTime: startTime,
          endTime: endTime,
          status: status,
          description: _stripHtml(e['description']?.toString() ?? ''),
          coverImage: e['coverImage']?.toString() ?? '',
          logo: e['logo']?.toString() ?? '',
          stats: EventStats(
            participants: stats['participants'] != null
                ? _formatNumber(stats['participants'] as num)
                : '—',
            mintedNfts: stats['mintedNfts'] != null
                ? _formatNumber(stats['mintedNfts'] as num)
                : '—',
            reward: pricePool['price']?.toString() ?? '—',
          ),
          partners: [
            const EventPartner(
              name: 'ChainGPT',
              logo: 'https://static.nft.chaingpt.org/cgpt-favicon_32px.png',
            ),
            if ((e['logo']?.toString() ?? '').isNotEmpty)
              EventPartner(
                name: (e['title']?.toString() ?? '').split(' ').first,
                logo: e['logo'].toString(),
              ),
          ],
          link: (e['slug']?.toString() ?? '').isNotEmpty
              ? 'https://nft.chaingpt.org/events/${e['slug']}'
              : '#',
          colors: _colorPresets[i % _colorPresets.length],
          emoji: _emojiPresets[i % _emojiPresets.length],
        );
      }).toList();
    } catch (e) {
      debugPrint('ChainGPT events fetch failed: $e');
      return _getFallbackEvents();
    }
  }

  List<ChainGPTEvent> _getFallbackEvents() {
    return [
      ChainGPTEvent(
        id: 'trust-wallet-anniversary',
        title: "Trust Wallet's 7th Anniversary Celebration",
        slug: 'TrustWallet7',
        dateRange: 'Sep 30 – Oct 14',
        startTime: '2024-09-30T00:00:00Z',
        endTime: '2024-10-14T00:00:00Z',
        status: EventStatus.completed,
        description:
            "To celebrate Trust Wallet's anniversary, ChainGPT and Trust came together to host a unique on-chain celebration. Generate & mint an NFT with the theme of a celebration or a birthday party in mind, win a share of the \$50,000 prize pool in \$CGPT.",
        coverImage: '',
        logo: '',
        stats: const EventStats(participants: '35,376', mintedNfts: '364,893', reward: '\$50k'),
        partners: const [EventPartner(name: 'ChainGPT', logo: ''), EventPartner(name: 'Trust Wallet', logo: '')],
        link: 'https://nft.chaingpt.org/events/TrustWallet7',
        colors: const EventColors(from: Color(0xFF00F0FF), to: Color(0xFF3B82F6)),
        emoji: '🎂',
      ),
      ChainGPTEvent(
        id: 'carbon-browser-speed',
        title: 'Speed Through Web3 — Carbon Browser',
        slug: 'CarbonBrowser',
        dateRange: 'Jan 28 – Feb 18',
        startTime: '2025-01-28T00:00:00Z',
        endTime: '2025-02-18T00:00:00Z',
        status: EventStatus.completed,
        description:
            "Celebrate the speed and precision of Carbon Browser! Create NFTs inspired by high-speed adventures — whether it's a rocket ship, an epic jetpack, or something even more powerful.",
        coverImage: '',
        logo: '',
        stats: const EventStats(participants: '24,143', mintedNfts: '456,083', reward: '\$20k'),
        partners: const [EventPartner(name: 'ChainGPT', logo: ''), EventPartner(name: 'Carbon', logo: '')],
        link: 'https://nft.chaingpt.org/events/CarbonBrowser',
        colors: const EventColors(from: Color(0xFFFF9500), to: Color(0xFFFF006E)),
        emoji: '🚀',
      ),
      ChainGPTEvent(
        id: 'arcade-adventures',
        title: 'Arcade Adventures — TON Station',
        slug: 'TonStation',
        dateRange: 'Jan 20 – Feb 11',
        startTime: '2025-01-20T00:00:00Z',
        endTime: '2025-02-11T00:00:00Z',
        status: EventStatus.completed,
        description:
            'Take the TON Station mascot on an epic 8-bit arcade adventure! Create NFTs featuring the mascot in retro-inspired quests.',
        coverImage: '',
        logo: '',
        stats: const EventStats(participants: '23,363', mintedNfts: '234,891', reward: '\$35k'),
        partners: const [EventPartner(name: 'ChainGPT', logo: ''), EventPartner(name: 'TON Station', logo: '')],
        link: 'https://nft.chaingpt.org/events/TonStation',
        colors: const EventColors(from: Color(0xFF00FF87), to: Color(0xFF00F0FF)),
        emoji: '👾',
      ),
    ];
  }
}
