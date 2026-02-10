/// Modèles pour l'authentification Web3 (SIWE)

/// Réponse du nonce Web3
class Web3NonceResponse {
  final String nonce;
  final String walletAddress;

  Web3NonceResponse({
    required this.nonce,
    required this.walletAddress,
  });

  factory Web3NonceResponse.fromJson(Map<String, dynamic> json) {
    return Web3NonceResponse(
      nonce: json['nonce'] as String,
      walletAddress: json['walletAddress'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nonce': nonce,
      'walletAddress': walletAddress,
    };
  }
}

/// Requête de vérification Web3
class Web3VerifyRequest {
  final String message;
  final String signature;

  Web3VerifyRequest({
    required this.message,
    required this.signature,
  });

  Map<String, dynamic> toJson() {
    return {
      'message': message,
      'signature': signature,
    };
  }
}

/// Message SIWE (Sign-In with Ethereum) - EIP-4361
class SiweMessage {
  final String domain;
  final String address;
  final String statement;
  final String uri;
  final String version;
  final String chainId;
  final String nonce;
  final String issuedAt;

  SiweMessage({
    required this.domain,
    required this.address,
    required this.statement,
    required this.uri,
    required this.version,
    required this.chainId,
    required this.nonce,
    required this.issuedAt,
  });

  /// Génère le message au format EIP-4361
  String toMessage() {
    return '$domain wants you to sign in with your Ethereum account:\n'
        '$address\n'
        '\n'
        '$statement\n'
        '\n'
        'URI: $uri\n'
        'Version: $version\n'
        'Chain ID: $chainId\n'
        'Nonce: $nonce\n'
        'Issued At: $issuedAt';
  }

  /// Crée un message SIWE avec les paramètres par défaut
  factory SiweMessage.create({
    required String address,
    required String nonce,
    String? domain,
    String? uri,
  }) {
    final now = DateTime.now().toUtc().toIso8601String();

    return SiweMessage(
      domain: domain ?? 'promptchain.app',
      address: address,
      statement: 'Sign in with Ethereum to PromptChain',
      uri: uri ?? 'https://promptchain.app',
      version: '1',
      chainId: '1', // Ethereum Mainnet
      nonce: nonce,
      issuedAt: now,
    );
  }
}
