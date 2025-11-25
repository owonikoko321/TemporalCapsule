# TemporalCapsule

> A decentralized time-locked message archive built on the Stacks blockchain

[![Clarity](https://img.shields.io/badge/Clarity-Smart%20Contract-5546FF)](https://clarity-lang.org/)
[![Stacks](https://img.shields.io/badge/Stacks-Blockchain-5546FF)](https://www.stacks.co/)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

## Overview

TemporalCapsule is a blockchain-based protocol that enables users to create time-locked digital messages, documents, and media that can only be accessed after a predetermined block height. Built on the Stacks blockchain using Clarity smart contracts, it provides an immutable, trustless system for preserving and delivering content across time.

## Key Features

### Core Functionality
- **Time-locked Content**: Create capsules that unlock at specific blockchain heights
- **Multiple Content Categories**: Support for documents, media, and messages
- **Recipient Targeting**: Designate specific recipients or leave capsules open to anyone
- **Privacy Controls**: Create confidential capsules with restricted visibility
- **Appreciation System**: Community engagement through appreciation tokens
- **Content Moderation**: Decentralized reporting system for inappropriate content

### Technical Highlights
- **Immutable Storage**: All capsule data stored on-chain with content references via IPFS/Arweave hashes
- **No Private Keys Required**: Recipients don't need to manage keys until retrieval time
- **Gas Efficient**: Optimized data structures minimize transaction costs
- **Entropy-based Randomization**: Discover random unopened capsules using blockchain entropy
- **Comprehensive Analytics**: Track user engagement and capsule statistics

## Architecture

### Smart Contract Structure

```
TemporalCapsule Contract
├── Data Maps
│   ├── capsules (core capsule data)
│   ├── capsule-metadata (descriptive information)
│   ├── user-engagement (activity tracking)
│   └── capsule-appreciations (interaction records)
├── Public Functions
│   ├── create-capsule
│   ├── retrieve-capsule
│   ├── appreciate-capsule
│   ├── report-capsule
│   ├── deactivate-capsule
│   └── get-random-capsule
└── Read-Only Functions
    ├── get-capsule-details
    ├── get-user-statistics
    ├── is-capsule-matured
    └── get-capsule-preview
```

### Data Model

**Capsule Structure**
```clarity
{
  creator: principal,
  storage-hash: string-ascii(256),
  maturation-height: uint,
  is-confidential: bool,
  is-accessed: bool,
  is-deactivated: bool,
  recipient: optional(principal),
  appreciations: uint,
  reports: uint,
  content-category: string-ascii(8)
}
```

**Metadata Structure**
```clarity
{
  title: string-ascii(64),
  description: string-ascii(256),
  genesis-height: uint,
  last-modified: uint,
  tags: list(5, string-ascii(32))
}
```

## Usage

### Creating a Capsule

```clarity
(contract-call? .temporal-capsule create-capsule
  "QmX7Kd...abc123"           ;; IPFS hash
  "My Time Capsule"            ;; Title
  "A message for the future"   ;; Description
  "message"                    ;; Category
  u52560                       ;; Maturation period (~1 year)
  false                        ;; Not confidential
  none                         ;; No specific recipient
  (list "personal" "2025"))    ;; Tags
```

### Retrieving a Capsule

```clarity
(contract-call? .temporal-capsule retrieve-capsule u42)
```

### Checking Maturation Status

```clarity
(contract-call? .temporal-capsule is-capsule-matured u42)
```

## Installation & Deployment

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) >= 1.0
- [Stacks CLI](https://docs.stacks.co/build-apps/references/stacks-cli)
- Node.js >= 16.x

### Local Development

```bash
# Clone the repository
git clone https://github.com/owonikoko321/TemporalCapsule.git
cd temporal-capsule

# Initialize Clarinet project
clarinet integrate

# Run tests
clarinet test

# Check contract
clarinet check
```

### Deploy to Testnet

```bash
# Deploy using Clarinet
clarinet deploy --testnet

# Or deploy manually
stx deploy_contract temporal-capsule temporal-capsule.clar --testnet
```

## Configuration

### Time Parameters
- **Minimum Maturation Period**: 1 block (~10 minutes)
- **Maximum Maturation Period**: 52,560 blocks (~1 year)
- **Average Block Time**: ~10 minutes on Stacks

### Content Categories
- `document` - Text documents and PDFs
- `media` - Images, audio, video
- `message` - Short-form text messages

### Size Limits
- **Title**: 64 characters
- **Description**: 256 characters
- **Storage Hash**: 256 characters
- **Tags**: 5 tags, 32 characters each

## Security Considerations

- **Content Storage**: Store actual content off-chain (IPFS, Arweave) and reference via hash
- **Recipient Privacy**: Confidential capsules hide recipient information until maturation
- **Creator Control**: Creators can deactivate capsules pre-maturation
- **Protocol Freeze**: Emergency freeze mechanism for critical vulnerabilities
- **Moderation**: Community-driven content reporting system

## Roadmap

- [ ] Multi-signature capsule creation
- [ ] Scheduled re-locking mechanism
- [ ] NFT integration for capsule ownership
- [ ] Cross-chain bridging support
- [ ] Enhanced discovery algorithms
- [ ] Mobile SDK development