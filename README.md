# Meeting-Survivability-Optimizer

A decentralized smart contract system that predicts meeting engagement metrics and tracks organizational meeting dynamics on the Stacks blockchain.

## Overview

The Meeting-Survivability-Optimizer is a humorous yet practical blockchain-based system designed to quantify and optimize meeting survival strategies. Built with Clarity smart contracts, this project analyzes meeting entropy and decision lifecycle patterns.

## Problem Statement

Modern organizational meetings often suffer from:
- **Agenda Drift**: Meetings frequently deviate from their planned agenda into unrelated discussions
- **Action Item Evaporation**: Decisions and action items tend to dissolve after the meeting concludes
- **Engagement Optimization**: Participants need to strategically manage their visible engagement levels

## Solution

This smart contract system provides two core analytical modules:

### 1. Agenda Entropy Analyzer
Measures how quickly meetings drift from their intended agenda into chaos. Tracks entropy scores over time to identify patterns and predict meeting effectiveness.

### 2. Action Item Evaporator
Monitors the lifecycle of decisions and action items, tracking how they dissolve upon leaving the call. Provides visibility into commitment persistence rates.

## Features

- **Entropy Measurement**: Quantifies meeting chaos on a decentralized ledger
- **Decision Tracking**: Immutable record of action items and their follow-through rates
- **Engagement Metrics**: Calculates minimum required "great points" nods for perceived engagement
- **Historical Analytics**: Blockchain-based audit trail for meeting patterns
- **Decentralized Storage**: All metrics stored immutably on the Stacks blockchain

## Smart Contracts

### agenda-entropy-analyzer.clar
- Records meeting entropy scores
- Tracks agenda drift metrics
- Provides historical entropy analysis
- Calculates chaos quotients

### action-item-evaporator.clar
- Monitors action item creation
- Tracks completion and evaporation rates
- Measures decision persistence
- Provides accountability metrics

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Stacks wallet for testnet/mainnet deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/ashrafmuhammad6355-code/Meeting-Survivability-Optimizer.git

# Navigate to project directory
cd Meeting-Survivability-Optimizer

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage

### Testing Contracts

```bash
# Verify all contracts
clarinet check

# Run test suite
clarinet test
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Functions

### Agenda Entropy Analyzer
- `record-entropy`: Log meeting entropy score
- `get-entropy-score`: Retrieve entropy for specific meeting
- `calculate-average-entropy`: Compute average across meetings
- `get-meeting-stats`: Retrieve comprehensive meeting statistics

### Action Item Evaporator
- `create-action-item`: Record new action item
- `mark-completed`: Update action item status
- `mark-evaporated`: Flag dissolved action items
- `get-persistence-rate`: Calculate completion vs evaporation rates
- `get-action-item`: Retrieve specific action item details

## Architecture

The system follows a modular design with two independent contracts:
- No cross-contract dependencies
- Simple, clean implementations
- Gas-efficient operations
- Immutable audit trails

## Use Cases

1. **Meeting Organizers**: Track and improve meeting effectiveness
2. **Participants**: Optimize engagement strategies
3. **Management**: Analyze organizational meeting patterns
4. **Researchers**: Study decision-making dynamics

## Contributing

Contributions are welcome! Please feel free to submit pull requests.

## License

MIT License - feel free to use this project for any purpose.

## Acknowledgments

Built for the Stacks blockchain ecosystem using Clarinet development framework.

## Contact

For questions or suggestions, please open an issue on GitHub.

---

**Note**: This project uses humor to address real problems in organizational communication. While the naming is lighthearted, the metrics and analytics provide genuine value for meeting optimization.
