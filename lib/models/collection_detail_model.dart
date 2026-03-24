class CollectionDetailModel {
  final String name;
  final String slug;
  final String image;
  final String banner;
  final String description;
  final String owner;
  final String contract;
  final double floorPrice;
  final double totalVolume;
  final int owners;
  final int totalSupply;

  CollectionDetailModel({
    required this.name,
    required this.slug,
    required this.image,
    required this.banner,
    required this.description,
    required this.owner,
    required this.contract,
    required this.floorPrice,
    required this.totalVolume,
    required this.owners,
    required this.totalSupply,
  });

  factory CollectionDetailModel.fromJson(Map<String, dynamic> json) {
    return CollectionDetailModel(
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      image: json['image_url'] ?? '',
      banner: json['banner_image_url'] ?? '',
      description: json['description'] ?? '',
      owner: json['owner'] ?? '',
      contract: json['contract'] ?? '',
      floorPrice: (json['floor_price'] ?? 0).toDouble(),
      totalVolume: (json['total_volume'] ?? 0).toDouble(),
      owners: (json['num_owners'] ?? 0).toInt(),
      totalSupply: (json['total_supply'] ?? 0).toInt(),
    );
  }
}
