import 'package:flutter/material.dart';

enum EventStatus { active, upcoming, completed }

class EventColors {
  final Color from;
  final Color to;

  const EventColors({required this.from, required this.to});
}

class EventStats {
  final String participants;
  final String mintedNfts;
  final String reward;

  const EventStats({
    required this.participants,
    required this.mintedNfts,
    required this.reward,
  });
}

class EventPartner {
  final String name;
  final String logo;

  const EventPartner({required this.name, required this.logo});
}

class ChainGPTEvent {
  final String id;
  final String title;
  final String slug;
  final String dateRange;
  final String startTime;
  final String endTime;
  final EventStatus status;
  final String description;
  final String coverImage;
  final String logo;
  final EventStats stats;
  final List<EventPartner> partners;
  final String link;
  final EventColors colors;
  final String emoji;

  const ChainGPTEvent({
    required this.id,
    required this.title,
    required this.slug,
    required this.dateRange,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.description,
    required this.coverImage,
    required this.logo,
    required this.stats,
    required this.partners,
    required this.link,
    required this.colors,
    required this.emoji,
  });
}
