/// NFT data models matching the web app GeneratedNFT type
/// Used for AI-generated NFTs and their multi-chain minting status

class NFTMetadata {
  final String? name;
  final String? description;
  final int supply;
  final List<String> styles;
  final List<NFTAttribute>? attributes;

  NFTMetadata({
    this.name,
    this.description,
    required this.supply,
    required this.styles,
    this.attributes,
  });

  factory NFTMetadata.fromJson(Map<String, dynamic> json) {
    return NFTMetadata(
      name: json['name'] as String?,
      description: json['description'] as String?,
      supply: json['supply'] as int? ?? 1,
      styles: (json['styles'] as List<dynamic>?)?.cast<String>() ?? [],
      attributes: (json['attributes'] as List<dynamic>?)
          ?.map((e) => NFTAttribute.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'supply': supply,
      'styles': styles,
      if (attributes != null)
        'attributes': attributes!.map((a) => a.toJson()).toList(),
    };
  }
}

class NFTAttribute {
  final String traitType;
  final String value;

  NFTAttribute({required this.traitType, required this.value});

  factory NFTAttribute.fromJson(Map<String, dynamic> json) {
    return NFTAttribute(
      traitType: json['trait_type'] as String,
      value: json['value'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'trait_type': traitType,
      'value': value,
    };
  }
}

class GeneratedNFT {
  final String id;
  final String imageUrl;
  final String modelId;
  final String prompt;
  final DateTime createdAt;
  final String? transactionHash;
  final String? ipfsImageUrl;
  final String? tokenURI;
  final String? hederaTokenId;
  final int? hederaSerialNumber;
  final bool isDeployed;
  final String? hashscanUrl;
  final NFTMetadata? metadata;
  final bool web3Minted;
  final String? web3TxHash;
  final bool solanaMinted;
  final String? solanaTxHash;

  GeneratedNFT({
    required this.id,
    required this.imageUrl,
    required this.modelId,
    required this.prompt,
    required this.createdAt,
    this.transactionHash,
    this.ipfsImageUrl,
    this.tokenURI,
    this.hederaTokenId,
    this.hederaSerialNumber,
    this.isDeployed = false,
    this.hashscanUrl,
    this.metadata,
    this.web3Minted = false,
    this.web3TxHash,
    this.solanaMinted = false,
    this.solanaTxHash,
  });

  factory GeneratedNFT.fromJson(Map<String, dynamic> json) {
    return GeneratedNFT(
      id: json['id'] as String,
      imageUrl: json['imageUrl'] as String,
      modelId: json['modelId'] as String,
      prompt: json['prompt'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      transactionHash: json['transactionHash'] as String?,
      ipfsImageUrl: json['ipfsImageUrl'] as String?,
      tokenURI: json['tokenURI'] as String?,
      hederaTokenId: json['hederaTokenId'] as String?,
      hederaSerialNumber: json['hederaSerialNumber'] as int?,
      isDeployed: json['isDeployed'] as bool? ?? false,
      hashscanUrl: json['hashscanUrl'] as String?,
      metadata: json['metadata'] != null
          ? NFTMetadata.fromJson(json['metadata'] as Map<String, dynamic>)
          : null,
      web3Minted: json['web3Minted'] as bool? ?? false,
      web3TxHash: json['web3TxHash'] as String?,
      solanaMinted: json['solanaMinted'] as bool? ?? false,
      solanaTxHash: json['solanaTxHash'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'imageUrl': imageUrl,
      'modelId': modelId,
      'prompt': prompt,
      'createdAt': createdAt.toIso8601String(),
      'transactionHash': transactionHash,
      'ipfsImageUrl': ipfsImageUrl,
      'tokenURI': tokenURI,
      'hederaTokenId': hederaTokenId,
      'hederaSerialNumber': hederaSerialNumber,
      'isDeployed': isDeployed,
      'hashscanUrl': hashscanUrl,
      if (metadata != null) 'metadata': metadata!.toJson(),
      'web3Minted': web3Minted,
      'web3TxHash': web3TxHash,
      'solanaMinted': solanaMinted,
      'solanaTxHash': solanaTxHash,
    };
  }

  /// Check if NFT is minted on any chain
  bool get isMinted => isDeployed || web3Minted || solanaMinted;

  /// Get the primary chain status for display
  String get primaryStatus {
    if (isDeployed) return 'HEDERA';
    if (web3Minted) return 'EVM';
    if (solanaMinted) return 'SOLANA';
    return 'DRAFT';
  }

  /// Get all minted chains as a list
  List<String> get mintedChains {
    final chains = <String>[];
    if (isDeployed) chains.add('HEDERA');
    if (web3Minted) chains.add('EVM');
    if (solanaMinted) chains.add('SOLANA');
    return chains;
  }

  GeneratedNFT copyWith({
    String? id,
    String? imageUrl,
    String? modelId,
    String? prompt,
    DateTime? createdAt,
    String? transactionHash,
    String? ipfsImageUrl,
    String? tokenURI,
    String? hederaTokenId,
    int? hederaSerialNumber,
    bool? isDeployed,
    String? hashscanUrl,
    NFTMetadata? metadata,
    bool? web3Minted,
    String? web3TxHash,
    bool? solanaMinted,
    String? solanaTxHash,
  }) {
    return GeneratedNFT(
      id: id ?? this.id,
      imageUrl: imageUrl ?? this.imageUrl,
      modelId: modelId ?? this.modelId,
      prompt: prompt ?? this.prompt,
      createdAt: createdAt ?? this.createdAt,
      transactionHash: transactionHash ?? this.transactionHash,
      ipfsImageUrl: ipfsImageUrl ?? this.ipfsImageUrl,
      tokenURI: tokenURI ?? this.tokenURI,
      hederaTokenId: hederaTokenId ?? this.hederaTokenId,
      hederaSerialNumber: hederaSerialNumber ?? this.hederaSerialNumber,
      isDeployed: isDeployed ?? this.isDeployed,
      hashscanUrl: hashscanUrl ?? this.hashscanUrl,
      metadata: metadata ?? this.metadata,
      web3Minted: web3Minted ?? this.web3Minted,
      web3TxHash: web3TxHash ?? this.web3TxHash,
      solanaMinted: solanaMinted ?? this.solanaMinted,
      solanaTxHash: solanaTxHash ?? this.solanaTxHash,
    );
  }
}

class NFTGenerationRequest {
  final String prompt;
  final String modelId;
  final int supply;
  final List<String> styles;
  final int? steps;
  final bool? singleImage;
  final String? provider;
  final String? apiKey;
  final String? referenceImage;

  NFTGenerationRequest({
    required this.prompt,
    required this.modelId,
    required this.supply,
    required this.styles,
    this.steps,
    this.singleImage,
    this.provider,
    this.apiKey,
    this.referenceImage,
  });

  Map<String, dynamic> toJson() {
    return {
      'prompt': prompt,
      'modelId': modelId,
      'supply': supply,
      'styles': styles,
      if (steps != null) 'steps': steps,
      if (singleImage != null) 'singleImage': singleImage,
      if (provider != null) 'provider': provider,
      if (apiKey != null && apiKey!.isNotEmpty) 'apiKey': apiKey,
      if (referenceImage != null) 'referenceImage': referenceImage,
    };
  }
}

class NFTGenerationResponse {
  final bool success;
  final List<GeneratedNFT> nfts;
  final int creditsUsed;
  final int remainingCredits;
  final List<String>? jobIds;

  NFTGenerationResponse({
    required this.success,
    required this.nfts,
    required this.creditsUsed,
    required this.remainingCredits,
    this.jobIds,
  });

  factory NFTGenerationResponse.fromJson(Map<String, dynamic> json) {
    return NFTGenerationResponse(
      success: json['success'] as bool,
      nfts: (json['nfts'] as List<dynamic>)
          .map((e) => GeneratedNFT.fromJson(e as Map<String, dynamic>))
          .toList(),
      creditsUsed: json['creditsUsed'] as int,
      remainingCredits: json['remainingCredits'] as int,
      jobIds: (json['jobIds'] as List<dynamic>?)?.cast<String>(),
    );
  }
}

class NFTJobStatus {
  final String id;
  final bool isCompleted;
  final bool isFailed;
  final String? failedReason;
  final GeneratedNFT? result;

  NFTJobStatus({
    required this.id,
    required this.isCompleted,
    required this.isFailed,
    this.failedReason,
    this.result,
  });

  factory NFTJobStatus.fromJson(Map<String, dynamic> json) {
    return NFTJobStatus(
      id: json['id'] as String,
      isCompleted: json['isCompleted'] as bool,
      isFailed: json['isFailed'] as bool,
      failedReason: json['failedReason'] as String?,
      result: json['result'] != null
          ? GeneratedNFT.fromJson(json['result'] as Map<String, dynamic>)
          : null,
    );
  }
}

class MintResult {
  final bool success;
  final String? transactionHash;
  final String? hederaTokenId;
  final int? serialNumber;
  final String? hashscanUrl;
  final String? transferredTo;
  final String? explorerUrl;
  final String? error;

  MintResult({
    required this.success,
    this.transactionHash,
    this.hederaTokenId,
    this.serialNumber,
    this.hashscanUrl,
    this.transferredTo,
    this.explorerUrl,
    this.error,
  });

  factory MintResult.fromJson(Map<String, dynamic> json) {
    return MintResult(
      success: json['success'] as bool,
      transactionHash: json['transactionHash'] as String? ?? json['txHash'] as String?,
      hederaTokenId: json['hederaTokenId'] as String?,
      serialNumber: json['serialNumber'] as int?,
      hashscanUrl: json['hashscanUrl'] as String?,
      transferredTo: json['transferredTo'] as String?,
      explorerUrl: json['explorerUrl'] as String?,
      error: json['error'] as String? ?? json['message'] as String?,
    );
  }
}
