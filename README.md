# ChemTrace

ChemTrace is a supply chain tracking smart contract for chemical product safety and handling verification built on the Stacks blockchain. It enables transparent tracking of chemical products through the supply chain, ensuring safety compliance and handling verification at each step.

## Features

- **Participant Registry**: Register and manage supply chain participants (manufacturers, distributors, retailers, regulators)
- **Product Registration**: Track chemical products with detailed safety information including CAS numbers and hazard levels
- **Supply Chain Tracking**: Record all transfer and handling events with location and condition data
- **Safety Compliance**: Document safety checks and inspections with certified inspector verification
- **Product Status Management**: Update product status for recalls, disposal, and other lifecycle events
- **Authorization Controls**: Role-based access control with certification levels and regulator privileges

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.5
- **Contract Version**: 1.0.0
- **Epoch**: 2.5

## Project Structure

```
ChemTrace_contract/
├── contracts/
│   └── ChemTrace.clar          # Main smart contract
├── settings/
│   ├── Devnet.toml            # Development network configuration
│   ├── Testnet.toml           # Testnet configuration
│   └── Mainnet.toml           # Mainnet configuration
├── Clarinet.toml              # Clarinet project configuration
├── package.json               # Node.js dependencies
└── tsconfig.json              # TypeScript configuration
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development environment
- Node.js (for development dependencies)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ChemTrace
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Linux/WSL
curl -L https://github.com/hirosystems/clarinet/releases/latest/download/clarinet-linux-x64.tar.gz | tar xz
```

3. Install Node.js dependencies:
```bash
cd ChemTrace_contract
npm install
```

4. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Register a Participant

```clarity
;; Register a chemical manufacturer
(contract-call? .ChemTrace register-participant
  "Acme Chemical Corp"
  "manufacturer"
  u5)  ;; certification level 5 (highest)
```

### Register a Chemical Product

```clarity
;; Register a new chemical product
(contract-call? .ChemTrace register-product
  "Acetone"
  "C3H6O"
  "67-64-1"           ;; CAS number
  u1                  ;; manufacturer ID
  u3                  ;; hazard level 3
  "QmX1Y2Z3..."       ;; IPFS hash of safety data sheet
)
```

### Transfer Product Ownership

```clarity
;; Transfer product from manufacturer to distributor
(contract-call? .ChemTrace transfer-product
  u1                           ;; product ID
  u2                           ;; to participant ID (distributor)
  "Warehouse A, City, State"   ;; location
  "Temperature controlled"     ;; handling conditions
  "Standard transfer protocol" ;; notes
)
```

### Record Safety Check

```clarity
;; Record a safety compliance check
(contract-call? .ChemTrace record-safety-check
  u1                    ;; product ID
  u2                    ;; participant ID being checked
  "temperature"         ;; check type
  "pass"               ;; status
  "All temp readings within spec" ;; details
)
```

## Contract Functions Documentation

### Public Functions

#### `register-participant`
Registers a new participant in the supply chain.

**Parameters:**
- `name` (string-ascii 50): Participant name
- `participant-type` (string-ascii 20): Type ("manufacturer", "distributor", "retailer", "regulator")
- `certification-level` (uint): Safety certification level (1-5)

**Returns:** `(response uint uint)` - Participant ID on success

#### `register-product`
Registers a new chemical product in the system.

**Parameters:**
- `name` (string-ascii 100): Product name
- `chemical-formula` (string-ascii 50): Chemical formula
- `cas-number` (string-ascii 20): Chemical Abstracts Service number
- `manufacturer-id` (uint): ID of manufacturing participant
- `hazard-level` (uint): Hazard classification (1-5)
- `safety-data-sheet-hash` (string-ascii 64): IPFS hash of safety data sheet

**Returns:** `(response uint uint)` - Product ID on success

#### `transfer-product`
Transfers product ownership between participants.

**Parameters:**
- `product-id` (uint): ID of product to transfer
- `to-participant-id` (uint): ID of receiving participant
- `location` (string-ascii 100): Transfer location
- `handling-conditions` (string-ascii 200): Handling conditions description
- `notes` (string-ascii 500): Additional transfer notes

**Returns:** `(response uint uint)` - Event ID on success

#### `record-safety-check`
Records a safety compliance check (requires certified inspector or regulator).

**Parameters:**
- `product-id` (uint): ID of product being checked
- `participant-id` (uint): ID of participant being inspected
- `check-type` (string-ascii 30): Type of safety check
- `status` (string-ascii 10): Check result ("pass", "fail", "warning")
- `details` (string-ascii 300): Check details

**Returns:** `(response uint uint)` - Record ID on success

#### `update-product-status`
Updates product status (contract owner or regulators only).

**Parameters:**
- `product-id` (uint): ID of product to update
- `new-status` (string-ascii 20): New status ("active", "recalled", "disposed")

**Returns:** `(response bool uint)` - Success boolean on completion

### Read-Only Functions

- `get-product`: Retrieve product information by ID
- `get-participant`: Retrieve participant information by ID
- `get-participant-by-address`: Find participant by wallet address
- `get-supply-chain-event`: Retrieve supply chain event by ID
- `get-safety-record`: Retrieve safety record by ID
- `is-authorized-regulator`: Check if address is an authorized regulator
- `get-product-history`: Get supply chain history for a product

## Deployment Guide

### Development Network

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract ChemTrace ChemTrace.clar
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Security Notes

### Access Controls
- Only registered participants can perform operations related to their role
- Product registration requires valid manufacturer authentication
- Product transfers require current owner authorization
- Safety checks require certified inspectors (level 4+) or regulators
- Product status updates restricted to contract owner or regulators

### Data Integrity
- All supply chain events are immutably recorded on-chain
- Product ownership transfers are automatically tracked
- Safety compliance records include inspector verification
- CAS numbers and chemical formulas provide standardized identification

### Certification Levels
1. **Level 1-2**: Basic participants (retailers, basic distributors)
2. **Level 3**: Standard distributors and processors
3. **Level 4**: Certified inspectors and advanced handlers
4. **Level 5**: Manufacturers and specialized facilities

### Best Practices
- Always verify participant status before transfers
- Include detailed handling conditions for audit trails
- Regular safety checks for high-hazard products
- Maintain off-chain documentation linked via IPFS hashes
- Monitor product status for recalls and regulatory updates

## Error Codes

- `u100`: Owner-only operation attempted by non-owner
- `u101`: Resource not found
- `u102`: Unauthorized operation
- `u103`: Invalid participant
- `u104`: Product already exists
- `u105`: Invalid status
- `u106`: Safety check failed

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test with `clarinet check` and `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.