
class OpenSeaNftModel {
  final String name;
  final String description;
  final String imageUrl;
  final String collectionName;
  final String permalink;

  OpenSeaNftModel({
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.collectionName,
    required this.permalink,
  });

  factory OpenSeaNftModel.fromJson(Map<String, dynamic> json) {
    // OpenSea API v2 structure — match web's field priority
    return OpenSeaNftModel(
      name: json['name'] ?? '${json['collection'] ?? 'NFT'} #${json['identifier'] ?? ''}',
      description: json['description'] ?? '',
      imageUrl: json['display_image_url'] ?? json['image_url'] ?? '',
      collectionName: json['collection'] ?? 'Unknown Collection',
      permalink: json['opensea_url'] ?? '',
    );
  }
}
