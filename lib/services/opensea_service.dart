
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/collection_detail_model.dart';
import '../models/opensea_nft_model.dart';
import 'package:logger/logger.dart';

class TopCollection {
  final String name;
  final String slug;
  final String image;
  final String contract;

  TopCollection({
    required this.name,
    required this.slug,
    required this.image,
    required this.contract,
  });

  factory TopCollection.fromJson(Map<String, dynamic> json) {
    return TopCollection(
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image'] ?? '',
      contract: json['contract'] ?? '',
    );
  }
}

class OpenSeaService {
  final Logger _logger = Logger();
  
  // Proxy through the backend so the Android emulator can reach OpenSea.
  String get _proxyBaseUrl {
    if (kIsWeb) {
      final envUrl = dotenv.env['API_BASE_URL']?.trim();
      if (envUrl != null && envUrl.isNotEmpty) return '$envUrl/nft';
      return 'http://localhost:3001/api/nft';
    } else if (Platform.isAndroid) {
      final envUrl = dotenv.env['API_BASE_URL_ANDROID']?.trim() ?? dotenv.env['API_BASE_URL']?.trim();
      if (envUrl != null && envUrl.isNotEmpty) return '$envUrl/nft';
      return 'http://192.168.1.129:3001/api/nft';
    } else {
      final envUrl = dotenv.env['API_BASE_URL']?.trim();
      if (envUrl != null && envUrl.isNotEmpty) return '$envUrl/nft';
      return 'http://localhost:3001/api/nft';
    }
  }

  /// Fetch top collections from OpenSea via backend proxy
  Future<List<TopCollection>> fetchTopCollections({int limit = 50}) async {
    try {
      final url = '$_proxyBaseUrl/opensea-collections?limit=$limit';
      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> list = data['collections'] ?? [];
        return list.map((c) => TopCollection.fromJson(c)).toList();
      }
    } catch (e) {
      _logger.e('Error fetching top collections: $e');
    }
    return [];
  }

  /// Fetch NFTs for a specific collection via backend proxy
  Future<OpenSeaFetchResult> fetchNFTs({
    String? collectionSlug,
    String? nextCursor,
  }) async {
    try {
      final collection = collectionSlug ?? 'boredapeyachtclub';
      
      String url = '$_proxyBaseUrl/opensea/$collection?limit=20';
      if (nextCursor != null) {
        url += '&next=$nextCursor';
      }
      
      try {
        final response = await http.get(
          Uri.parse(url),
          headers: { 'Accept': 'application/json' },
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final List<dynamic> nftsList = data['nfts'] ?? [];
          final String? next = data['next'];
          
          final nfts = nftsList.map((json) {
            String permalink = json['opensea_url'] ?? '';
            if (permalink.isEmpty && json['contract'] != null && json['identifier'] != null) {
               permalink = 'https://opensea.io/assets/ethereum/${json['contract']}/${json['identifier']}';
            }
            return OpenSeaNftModel.fromJson({...json, 'opensea_url': permalink});
          })
          // Only keep NFTs that have a display_image_url (filters out SVG/text NFTs)
          .where((nft) => nft.imageUrl.isNotEmpty && nft.imageUrl.startsWith('http'))
          .map((nft) {
            // On Android emulator, proxy images through backend to avoid DNS issues
            if (!kIsWeb && Platform.isAndroid && nft.imageUrl.startsWith('http')) {
               final proxyUrl = '$_proxyBaseUrl/image-proxy?url=${Uri.encodeComponent(nft.imageUrl)}';
               return OpenSeaNftModel(
                 name: nft.name,
                 description: nft.description,
                 imageUrl: proxyUrl,
                 collectionName: nft.collectionName,
                 permalink: nft.permalink,
               );
            }
            return nft;
          }).toList();
          
          return OpenSeaFetchResult(nfts: nfts, nextCursor: next);
        } else {
          _logger.w('Proxy API failed (${response.statusCode}), returning empty');
          return OpenSeaFetchResult(nfts: [], nextCursor: null);
        }
      } catch (e) {
        _logger.e('Network error fetching NFTs via proxy: $e');
        return OpenSeaFetchResult(nfts: [], nextCursor: null);
      }
    } catch (e) {
      _logger.e('Error in fetchNFTs: $e');
      return OpenSeaFetchResult(nfts: [], nextCursor: null);
    }
  }

  /// Fetch collection detailed info (stats, banner, etc.) via backend proxy
  Future<CollectionDetailModel?> fetchCollectionDetail(String slug) async {
    try {
      final url = '$_proxyBaseUrl/opensea-collection/$slug';
      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return CollectionDetailModel.fromJson(data);
      }
    } catch (e) {
      _logger.e('Error fetching collection detail for $slug: $e');
    }
    return null;
  }
}

class OpenSeaFetchResult {
  final List<OpenSeaNftModel> nfts;
  final String? nextCursor;

  OpenSeaFetchResult({required this.nfts, this.nextCursor});
}
