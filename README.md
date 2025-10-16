
## Overview

VaxPass is a decentralized immunization verification system built on the Stacks blockchain that enables the creation, management, and verification of vaccination records as Non-Fungible Tokens (NFTs). This system provides a secure, privacy-preserving, and tamper-proof way to store and verify vaccination status while giving individuals full control over their health data.

## 🎯 Core Features

### Digital Vaccination Records
- **NFT-Based Certificates**: Each vaccination record is minted as a unique NFT
- **Immutable Records**: Vaccination data stored permanently on-chain
- **Privacy Controls**: Individuals control who can access their vaccination data
- **Multi-Vaccine Support**: Support for various vaccine types and boosters

### Healthcare Provider Network
- **Authorized Issuers**: Only verified healthcare providers can issue vaccination NFTs
- **Provider Registry**: Decentralized registry of certified healthcare institutions
- **Verification System**: Multi-level verification for healthcare provider authenticity
- **Audit Trail**: Complete history of all vaccination records issued

### Verification & Compliance
- **Instant Verification**: Quick QR code or wallet-based verification
- **Selective Disclosure**: Share only necessary information for verification
- **Compliance Ready**: Built to meet health authority requirements
- **Interoperability**: Standards-compliant for cross-platform compatibility

## 🏗️ Smart Contract Architecture

The system consists of two main smart contracts:

### 1. VaxPass NFT (`vax-pass-nft.clar`)
Main contract handling vaccination NFT operations:
- NFT minting and management following SIP-009 standard
- Vaccination record storage and retrieval
- Privacy and access control mechanisms
- Transfer and ownership management

### 2. Verification Registry (`verification-registry.clar`)
Healthcare provider management system:
- Provider registration and verification
- Authority delegation and management
- Issuer authentication and authorization
- Provider status and reputation tracking

## 📋 Smart Contract Functions

### VaxPass NFT Contract

#### Public Functions
- `mint-vaccination-nft(recipient, vaccine-data)` - Mint a new vaccination NFT
- `update-vaccination-record(token-id, additional-data)` - Add booster or update records
- `transfer(token-id, sender, recipient)` - Transfer NFT ownership
- `set-privacy-level(token-id, privacy-level)` - Control access permissions
- `revoke-vaccination-record(token-id)` - Revoke invalid or fraudulent records

#### Read-Only Functions
- `get-vaccination-record(token-id)` - Get vaccination details
- `get-owner(token-id)` - Get NFT owner
- `get-vaccination-status(owner, vaccine-type)` - Check vaccination status
- `verify-vaccination(token-id, verifier)` - Verify vaccination record
- `get-privacy-settings(token-id)` - Get access control settings

### Verification Registry Contract

#### Public Functions
- `register-healthcare-provider(provider-info)` - Register new healthcare provider
- `authorize-provider(provider-address)` - Authorize provider to issue certificates
- `revoke-provider-authorization(provider-address)` - Revoke provider access
- `update-provider-info(provider-info)` - Update provider information
- `report-fraudulent-activity(provider, evidence)` - Report suspicious activity

#### Read-Only Functions
- `is-authorized-provider(provider-address)` - Check if provider is authorized
- `get-provider-info(provider-address)` - Get provider details
- `get-provider-reputation(provider-address)` - Get provider reputation score
- `get-total-authorized-providers()` - Get count of authorized providers
- `get-vaccination-statistics()` - Get system-wide vaccination statistics

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) (v16 or later)
- Stacks wallet (Hiro Wallet recommended)
- Healthcare provider credentials (for issuing certificates)

### Installation

1. Clone this repository:
```bash
git clone <repository-url>
cd VaxPass
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Development Workflow

1. **Contract Development**: Edit `.clar` files in the `contracts/` directory
2. **Testing**: Write tests in the `tests/` directory
3. **Validation**: Use `clarinet check` to validate syntax
4. **Deployment**: Use `clarinet deploy` for testnet/mainnet deployment

## 🧪 Testing

The project includes comprehensive tests for both contracts:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/vax-pass-nft_test.ts

# Check contract syntax
clarinet check
```

## 📊 Data Structures

### Vaccination Record
```clarity
{
  holder: principal,
  vaccine-type: (string-ascii 50),
  manufacturer: (string-ascii 100),
  batch-number: (string-ascii 30),
  administration-date: uint,
  issuing-provider: principal,
  expiry-date: (optional uint),
  booster-count: uint,
  privacy-level: (string-ascii 20),
  additional-data: (optional (string-ascii 500))
}
```

### Healthcare Provider Profile
```clarity
{
  name: (string-ascii 100),
  license-number: (string-ascii 50),
  institution: (string-ascii 150),
  contact-info: (string-ascii 200),
  registration-date: uint,
  authorized: bool,
  reputation-score: uint,
  total-vaccinations-issued: uint,
  verification-level: (string-ascii 30)
}
```

### NFT Metadata
```clarity
{
  token-id: uint,
  token-uri: (optional (string-ascii 200)),
  name: (string-ascii 100),
  description: (string-ascii 500),
  image: (optional (string-ascii 200)),
  vaccination-hash: (buff 32)
}
```

## 🔐 Security Features

### Privacy Protection
- **Selective Disclosure**: Share only necessary vaccination information
- **Privacy Levels**: Control who can access vaccination records
- **Encrypted Metadata**: Sensitive data encrypted before on-chain storage
- **Zero-Knowledge Proofs**: Prove vaccination status without revealing details

### Security Measures
- **Multi-Signature Requirements**: Critical operations require multiple signatures
- **Provider Authentication**: Multi-level verification for healthcare providers
- **Fraud Detection**: Automated detection of suspicious activity
- **Access Control**: Fine-grained permissions for different user types

### Compliance & Standards
- **HIPAA Compliant**: Designed with healthcare privacy regulations in mind
- **SIP-009 Standard**: Follows Stacks NFT standards for interoperability
- **Audit Trail**: Complete immutable history of all operations
- **Data Sovereignty**: Users maintain full control over their health data

## 🌍 Use Cases

1. **Travel Verification**: Prove vaccination status for international travel
2. **Workplace Compliance**: Meet employer vaccination requirements
3. **Event Access**: Verify vaccination status for events and venues
4. **Healthcare Integration**: Seamless integration with electronic health records
5. **Educational Institutions**: Student vaccination tracking and compliance
6. **Government Services**: Integration with public health systems

## 📱 User Experience

### For Individuals
- Simple wallet-based vaccination record management
- QR code generation for quick verification
- Privacy control over shared information
- Easy transfer between wallets

### For Healthcare Providers
- Streamlined vaccination record issuance
- Integration with existing healthcare systems
- Provider dashboard for record management
- Compliance reporting and analytics

### For Verifiers
- Instant vaccination status verification
- Customizable verification requirements
- Integration APIs for third-party applications
- Fraud detection and reporting tools

## 🤝 Contributing

We welcome contributions from the community! Please see our contributing guidelines and submit pull requests for any improvements.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For questions, issues, or support:
- Open an issue on GitHub
- Join our Discord community
- Contact the development team
- Check our documentation wiki

## ⚠️ Disclaimer

VaxPass is designed to be a secure and privacy-preserving vaccination verification system. However, users should:
- Verify the authenticity of healthcare providers before trusting vaccination records
- Understand local laws and regulations regarding health data
- Use the system responsibly and in compliance with applicable regulations
- Report any suspicious or fraudulent activity

## 🗺️ Roadmap

### Phase 1: Core Infrastructure
- ✅ Basic NFT functionality and provider registry
- ✅ Vaccination record creation and management
- ✅ Privacy controls and access management

### Phase 2: Enhanced Features
- 🔄 Mobile app integration
- 🔄 QR code generation and scanning
- 🔄 Provider dashboard and analytics

### Phase 3: Ecosystem Integration
- 📅 Integration with major wallet providers
- 📅 Healthcare system APIs
- 📅 Government and institutional partnerships

### Phase 4: Advanced Features
- 📅 Zero-knowledge proof implementation
- 📅 Cross-chain compatibility
- 📅 AI-powered fraud detection

---

**Built with 🏥 for global health security on the Stacks blockchain.**