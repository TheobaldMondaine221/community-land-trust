# Community Land Trust

A blockchain-based community land trust system that ensures permanently affordable housing and prevents speculation. This decentralized platform features democratic land use planning and community ownership models.

## Overview

The Community Land Trust smart contract system provides a transparent, trustless solution for managing community-owned land and allocating affordable housing. By leveraging blockchain technology, it creates an immutable record of land ownership, usage rights, and housing allocation that prevents speculative practices while maintaining long-term affordability.

## Core Features

### Land Ownership Management
- **Community Control**: Democratic governance over land use decisions
- **Usage Rights Tracking**: Clear documentation of who can use land and for what purposes
- **Anti-Speculation Mechanisms**: Built-in restrictions to prevent speculative ownership
- **Development Oversight**: Community maintains control over all development decisions

### Housing Allocation
- **Fair Distribution**: Merit-based allocation considering need and community contribution
- **Waiting List Management**: Transparent queue system for housing opportunities
- **Affordability Guarantees**: Long-term price restrictions ensure housing remains accessible
- **Equity Sharing**: Resale restrictions and shared equity models protect community interests

## Smart Contracts

### 1. Land Ownership Contract (`land-ownership.clar`)
Manages all aspects of community land ownership including:
- Registration of land parcels under community control
- Tracking usage rights and restrictions
- Preventing transfers that would enable speculation
- Recording community decisions about land use

### 2. Housing Allocation Contract (`housing-allocation.clar`)
Handles the fair distribution of housing opportunities:
- Waitlist management with priority scoring
- Need-based allocation algorithms
- Resale restriction enforcement
- Equity sharing calculations

## System Architecture

The system operates on two fundamental principles:
1. **Community Ownership**: Land is held collectively, preventing individual speculation
2. **Permanent Affordability**: Mechanisms ensure housing remains affordable across generations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd community-land-trust

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
npm test
```

## Usage

The contracts work together to create a complete community land trust system:

1. **Land Registration**: Community adds land parcels to the trust
2. **Usage Rights**: Assign appropriate usage rights with restrictions
3. **Housing Requests**: Members apply for housing opportunities
4. **Fair Allocation**: System allocates based on need and contribution
5. **Ongoing Management**: Community maintains democratic control

## Technical Details

Built using Clarity smart contracts on the Stacks blockchain, ensuring:
- Transparent operations
- Immutable record-keeping
- Trustless execution
- Community sovereignty

## Benefits

- **For Residents**: Access to permanently affordable housing
- **For Communities**: Democratic control over local land use
- **For Society**: Reduced speculation and more equitable housing access

## License

This project is open source and available for community use.

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for discussion.

## Contact

For questions or collaboration opportunities, please open an issue in this repository.
