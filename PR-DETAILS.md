## Overview

This PR introduces a complete blockchain-based community land trust system with two interconnected smart contracts designed to ensure permanently affordable housing and prevent speculation.

## Changes

### Land Ownership Contract (`land-ownership.clar`)
- **Community Land Management**: Register and track land parcels with comprehensive metadata
- **Usage Rights System**: Grant, track, and revoke usage rights for community members
- **Anti-Speculation Controls**: Built-in locks preventing speculative transfers
- **Democratic Governance**: Community voting mechanism for land use decisions
- **Transfer Restrictions**: Minimum holding periods and community approval requirements

**Key Features:**
- Land parcel registration with location, size, and usage type
- Usage rights management with expiration tracking
- Community voting system with yes/no tallies and deadlines
- Speculation locks that prevent premature transfers
- Transfer approval workflow requiring community consensus

### Housing Allocation Contract (`housing-allocation.clar`)
- **Application System**: Fair housing application with priority scoring
- **Waitlist Management**: Transparent queue with position tracking
- **Equity Sharing**: Shared equity model between residents and community
- **Resale Restrictions**: Price caps preventing market speculation
- **Need-Based Allocation**: Priority scoring based on income, household size, and community contribution

**Key Features:**
- Priority score calculation considering multiple factors
- Applicant profile tracking with verification status
- Housing unit registration with income requirements
- Allocation history with equity tracking
- Equity accumulation calculation over time

## Technical Implementation

### Data Structures
- **Maps**: Efficient storage for land parcels, applications, housing units, and voting records
- **Nonces**: Sequential ID generation for parcels, applications, and allocations
- **Status Tracking**: Comprehensive state management for applications and allocations

### Access Control
- Owner-only functions for administrative tasks
- User-specific functions for applications and voting
- Multi-level authorization checks

### Business Logic
- Priority scoring algorithm balancing multiple factors
- Equity calculation with appreciation limits
- Voting threshold calculations (66% approval)
- Transfer eligibility validation

## Benefits

### For Communities
- Democratic control over land use
- Prevention of speculative ownership
- Sustainable affordable housing model

### For Residents
- Fair allocation based on need
- Path to homeownership with equity
- Long-term affordability guarantees

### For Society
- Reduced housing speculation
- Community wealth building
- Equitable access to housing

## Testing

Both contracts pass `clarinet check` with valid Clarity syntax. The implementation includes:
- 325 lines in land-ownership.clar
- 407 lines in housing-allocation.clar
- Comprehensive read-only and public functions
- Error handling with descriptive error codes

## Contract Statistics

**Land Ownership Contract:**
- 5 data maps
- 8 read-only functions
- 8 public functions
- 7 error codes

**Housing Allocation Contract:**
- 6 data maps
- 9 read-only functions
- 10 public functions
- 8 error codes

## Future Enhancements

Potential improvements for future iterations:
- Cross-contract integration for unified land and housing management
- Additional governance mechanisms
- Enhanced reporting and analytics
- Secondary market controls for resales
