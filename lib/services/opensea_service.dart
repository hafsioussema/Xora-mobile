
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/opensea_nft_model.dart';
import 'package:logger/logger.dart';

class OpenSeaService {
  final Logger _logger = Logger();
  
  // Proxy through the backend so the Android emulator can reach OpenSea.
  // The backend endpoint: GET /api/nft/opensea/:collection?limit=20&next=...
  String get _proxyBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:3001/api/nft/opensea';
    } else if (Platform.isAndroid) {
      return 'http://10.0.2.2:3001/api/nft/opensea';
    } else {
      return 'http://localhost:3001/api/nft/opensea';
    }
  }
  
  // List of top collections to cycle through for the "Explore" feed
  final List<String> _topCollections = [
    'boredapeyachtclub',
    'azuki',
    'mutant-ape-yacht-club',
    'clonex',
    'doodles-official',
    'proof-moonbirds',
    'otherdeed',
    'beanzofficial',
    'pudgypenguins',
    'cool-cats-nft'
  ];

  Future<OpenSeaFetchResult> fetchNFTs({
    String chain = 'ethereum',
    String? walletAddress,
    String? collectionSlug,
    String? nextCursor,
  }) async {
    try {
      // Determine collection
      final collection = collectionSlug ?? _topCollections[0];
      
      // Build proxy URL
      String url = '$_proxyBaseUrl/$collection?limit=20';
      if (nextCursor != null) {
        url += '&next=$nextCursor';
      }
      
      print('Fetching NFTs via proxy: $url');
      
      try {
        final response = await http.get(
          Uri.parse(url),
          headers: { 'Accept': 'application/json' },
        );

        print('Proxy Response: ${response.statusCode}');

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final List<dynamic> nftsList = data['nfts'] ?? [];
          final String? next = data['next']; // Cursor for next page
          
          final nfts = nftsList.map((json) {
            String permalink = json['opensea_url'] ?? '';
            if (permalink.isEmpty && json['contract'] != null && json['identifier'] != null) {
               permalink = 'https://opensea.io/assets/$chain/${json['contract']}/${json['identifier']}';
            }
            return OpenSeaNftModel.fromJson({...json, 'opensea_url': permalink});
          }).where((nft) => nft.imageUrl.isNotEmpty).map((nft) {
            // On Android emulator, proxy images through backend to avoid DNS issues
            if (!kIsWeb && Platform.isAndroid && nft.imageUrl.startsWith('http')) {
               final proxyUrl = '$_proxyBaseUrl/../image-proxy?url=${Uri.encodeComponent(nft.imageUrl)}';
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

  // Helper method to get a random collection slug for variety
  String getRandomCollection() {
    return _topCollections[DateTime.now().millisecond % _topCollections.length];
  }

  /// Fetch collection info (name, image_url) from OpenSea via backend proxy
  Future<Map<String, String>> fetchCollectionInfo(String slug) async {
    try {
      final url = '$_proxyBaseUrl/../opensea-collection/$slug';
      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'name': (data['name'] ?? slug).toString(),
          'image_url': (data['image_url'] ?? '').toString(),
        };
      }
    } catch (e) {
      _logger.e('Error fetching collection info for $slug: $e');
    }
    return {'name': slug, 'image_url': ''};
  }
}

class OpenSeaFetchResult {
  final List<OpenSeaNftModel> nfts;
  final String? nextCursor;

  OpenSeaFetchResult({required this.nfts, this.nextCursor});
}
