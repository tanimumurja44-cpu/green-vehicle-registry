A blockchain-based system for registering electric vehicles and tracking their environmental impact through NFT ownership certificates. This smart contract creates a transparent, immutable record of green vehicle adoption and associated carbon emission reductions.

## Overview

The Green Vehicle Registry enables electric vehicle owners to mint unique NFT certificates representing their vehicles. Each registration captures detailed vehicle specifications, ownership information, and calculates carbon savings based on projected mileage and efficiency metrics.

## Core Features

### Vehicle Registration & NFT Minting
- Register electric vehicles with comprehensive metadata
- Generate unique NFT certificates for each vehicle
- Track vehicle specifications (make, model, year, battery capacity)
- Record expected annual mileage and efficiency ratings

### Carbon Savings Calculation
- Automatic calculation of CO2 savings compared to gasoline vehicles
- Real-world emission factors based on EPA standards
- Annual and lifetime carbon offset projections
- Transparent methodology for environmental impact assessment

### Ownership Management
- NFT-based ownership verification
- Secure transfer mechanism between principals
- Immutable ownership history
- Vehicle status tracking (active/inactive)

### Registry Administration
- Contract administrator controls
- Vehicle registration approval workflow
- Registry maintenance and updates
- Statistical aggregation across all vehicles

## Technical Specifications

### Data Structures

**Vehicle NFT Metadata:**
- Vehicle identification number (VIN)
- Make, model, and manufacturing year
- Battery capacity (kWh)
- Expected annual mileage
- Efficiency rating (miles per kWh)
- Registration timestamp
- Carbon savings metrics

**Ownership Records:**
- Current owner principal
- Registration date
- Transfer history
- Active status flag

### Carbon Calculation Methodology

The contract calculates carbon savings using:
- Average gasoline vehicle emissions: 404g CO2/mile (EPA standard)
- Electric vehicle emissions: Grid-dependent, averaged at 120g CO2/mile
- Net savings: 284g CO2/mile for EVs
- Projections based on expected annual mileage

## Smart Contract Functions

### Public Functions
- `register-vehicle`: Register a new electric vehicle and mint NFT
- `transfer-vehicle`: Transfer ownership to another principal
- `update-mileage`: Update actual mileage data
- `deactivate-vehicle`: Mark vehicle as no longer in service
- `get-carbon-savings`: Calculate total carbon offset

### Read-Only Functions
- `get-vehicle-info`: Retrieve complete vehicle metadata
- `get-owner`: Check current vehicle owner
- `get-total-vehicles`: Count registered vehicles
- `get-registry-statistics`: Aggregate carbon savings data
- `verify-ownership`: Confirm ownership status

## Setup Instructions

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Code editor with Clarity support

### Installation

```bash
cd green-vehicle-registry
npm install
```

### Verify Contracts

```bash
clarinet check
```

### Run Tests

```bash
npm test
```

## Usage Examples

### Registering a Vehicle

```clarity
(contract-call? .green-vehicle-registry register-vehicle
  "1HGBH41JXMN109186"
  "Tesla"
  "Model 3"
  u2023
  u75
  u15000
  u4)
```

### Checking Carbon Savings

```clarity
(contract-call? .green-vehicle-registry get-carbon-savings u1)
```

### Transferring Ownership

```clarity
(contract-call? .green-vehicle-registry transfer-vehicle u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Environmental Impact

This registry provides verifiable proof of environmental contributions through electric vehicle adoption. By tracking carbon savings on an immutable ledger, vehicle owners can demonstrate their commitment to reducing greenhouse gas emissions.

### Projected Impact
- Average EV saves 4.26 metric tons CO2/year (15,000 miles)
- Registry enables carbon credit verification
- Transparent reporting for sustainability initiatives
- Support for green vehicle incentive programs

## Security Considerations

- Only vehicle owners can transfer or update their vehicles
- Administrator controls limited to registration approval
- No cross-contract dependencies
- Immutable registration records
- Principal-based access control

## License

MIT License - See LICENSE file for details

## Contributing

This is a production smart contract. For modifications or enhancements, please follow secure development practices and comprehensive testing protocols.

## Support

For questions or technical support regarding the Green Vehicle Registry smart contract, please refer to the Clarity documentation and Stacks blockchain resources.
