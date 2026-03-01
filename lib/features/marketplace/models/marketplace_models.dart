class MarketplaceListing {
  final String id;
  final String contractAddress;
  final String tokenId;
  final String name;
  final String description;
  final String imageUrl;
  final double price;
  final String currency;
  final String blockchain;
  final String status;
  final DateTime createdAt;

  MarketplaceListing({
    required this.id,
    required this.contractAddress,
    required this.tokenId,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.price,
    required this.currency,
    required this.blockchain,
    required this.status,
    required this.createdAt,
  });

  factory MarketplaceListing.fromJson(Map<String, dynamic> json) {
    return MarketplaceListing(
      id: json['id']?.toString() ?? '',
      contractAddress: json['contractAddress']?.toString() ?? '',
      tokenId: json['tokenId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed NFT',
      description: json['description']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? '',
      blockchain: json['blockchain']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }
}

class LiveNFTListing {
  final String id;
  final String source;
  final String contractAddress;
  final String tokenId;
  final String name;
  final String description;
  final String imageUrl;
  final double price;
  final String currency;
  final String blockchain;

  LiveNFTListing({
    required this.id,
    required this.source,
    required this.contractAddress,
    required this.tokenId,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.price,
    required this.currency,
    required this.blockchain,
  });

  factory LiveNFTListing.fromJson(Map<String, dynamic> json) {
    return LiveNFTListing(
      id: json['id']?.toString() ?? '',
      source: json['source']?.toString() ?? '',
      contractAddress: json['contractAddress']?.toString() ?? '',
      tokenId: json['tokenId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed NFT',
      description: json['description']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? '',
      blockchain: json['blockchain']?.toString() ?? '',
    );
  }
}
