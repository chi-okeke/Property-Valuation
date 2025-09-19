# Property Valuation Smart Contract

A comprehensive Clarity smart contract for decentralized property registration, valuation, and management on the Stacks blockchain.

## Overview

This smart contract enables property owners to register their properties, certified appraisers to provide valuations, and maintains a transparent history of all property assessments. It includes built-in reputation systems, staking mechanisms, and comprehensive validation.

## Features

### Core Functionality
- **Property Registration**: Register properties with detailed metadata (location, type, size, year built)
- **Appraiser Certification**: Stake-based appraiser registration with reputation tracking
- **Property Valuation**: Submit professional valuations with methodology and confidence levels
- **Ownership Transfer**: Secure property ownership transfers
- **Valuation History**: Complete audit trail of all property assessments

### Security Features
- Input sanitization and validation for all user inputs
- Bounded numeric parameters to prevent overflow attacks
- Owner-only administrative functions
- Stake-based appraiser qualification system
- Comprehensive error handling with descriptive error codes

## Contract Structure

### Data Maps
- `properties`: Core property information and current valuations
- `appraisers`: Certified appraiser profiles with reputation scores
- `valuations`: Individual valuation records with methodology
- `property-history`: Complete chronological valuation history

### Key Constants
- `max-property-id`: Maximum allowed property ID (999,999)
- `max-stake`: Maximum appraiser stake amount (1,000,000 STX)
- `max-fee`: Maximum valuation fee (10,000 STX)

## Usage Guide

### Property Owner Functions

#### Register a Property
```clarity
(contract-call? .property-valuation register-property 
  "123 Main St, City, State" 
  "residential" 
  u2000 
  u2010)
```

#### Update Property Details
```clarity
(contract-call? .property-valuation update-property-details 
  u1 
  "456 Oak Ave, City, State" 
  "active")
```

#### Transfer Property Ownership
```clarity
(contract-call? .property-valuation transfer-property 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Appraiser Functions

#### Register as Appraiser
```clarity
(contract-call? .property-valuation register-appraiser u5000)
```

#### Submit Property Valuation
```clarity
(contract-call? .property-valuation submit-valuation 
  u1 
  u250000 
  "comparative-market-analysis" 
  u85)
```

### Read-Only Functions

#### Get Property Information
```clarity
(contract-call? .property-valuation get-property u1)
```

#### Get Appraiser Profile
```clarity
(contract-call? .property-valuation get-appraiser 'SP...)
```

#### Get Contract Information
```clarity
(contract-call? .property-valuation get-contract-info)
```

## Property Types

The contract supports four property types:
- `"residential"` - Single/multi-family homes, condos
- `"commercial"` - Office buildings, retail spaces
- `"industrial"` - Warehouses, manufacturing facilities  
- `"land"` - Undeveloped land parcels

## Fee Structure

- **Appraiser Registration**: Minimum stake of 1,000 STX (configurable)
- **Valuation Submission**: 50 STX fee paid to property owner (configurable)
- **Property Registration**: Free

## Administrative Functions

Contract owner can:
- Update minimum appraiser stake requirements
- Adjust valuation fees
- Revoke appraiser certifications

## Error Codes

- `u100`: Owner-only operation attempted by non-owner
- `u101`: Requested resource not found
- `u102`: Unauthorized operation
- `u103`: Invalid input parameters
- `u104`: Resource already exists
- `u105`: Insufficient stake amount

## Reputation System

Appraisers build reputation through:
- **Initial Score**: 50 points upon registration
- **Performance Tracking**: Updated based on valuation confidence levels
- **Historical Record**: Total appraisals completed
- **Weighted Average**: Recent performance impacts overall score

## Security Considerations

- All string inputs are sanitized to prevent empty values
- Numeric inputs are bounded within reasonable limits
- Property IDs are validated for range compliance
- Stake amounts are capped to prevent economic attacks
- Administrative functions restricted to contract owner

## Testing

Before deployment, ensure thorough testing of:
- Property registration edge cases
- Appraiser stake validation
- Valuation calculation accuracy
- Ownership transfer security
- Administrative function access control

