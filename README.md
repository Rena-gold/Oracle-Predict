# Oracle Predict Smart Contract

A sophisticated multi-source prediction aggregation smart contract built on the Stacks (STX) blockchain using Clarity. This contract enables decentralized prediction markets with accuracy-weighted oracle contributions.

## Overview

Oracle Predict allows multiple oracles to submit predictions on various questions, then aggregates these predictions using a weighted system based on each oracle's historical accuracy and confidence level. The more accurate an oracle has been historically, the more weight their future predictions carry.

## Key Features

### 🔮 Multi-Oracle Predictions
- Support for multiple independent oracles
- Configurable minimum oracle requirements
- Individual oracle reputation tracking

### ⚖️ Accuracy-Weighted Aggregation
- Dynamic weighting based on historical performance
- Confidence-based submission weighting
- Automatic accuracy score updates after resolution

### 🛡️ Security & Governance
- Owner-controlled parameters
- Oracle activation/deactivation
- Comprehensive error handling

### 📊 Transparency
- Full prediction history tracking
- Oracle performance metrics
- Public read functions for all data

## Architecture

### Data Structures

#### Oracles
```clarity
{
  address: principal,
  name: (string-ascii 50),
  total-predictions: uint,
  correct-predictions: uint,
  accuracy-score: uint,     // 0-100%
  is-active: bool,
  reputation: uint
}
```

#### Predictions
```clarity
{
  question: (string-ascii 200),
  creator: principal,
  expiry-block: uint,
  is-resolved: bool,
  final-result: (optional bool),
  total-stake: uint,
  oracle-count: uint
}
```

#### Oracle Submissions
```clarity
{
  prediction-value: bool,
  confidence: uint,         // 1-100
  stake-amount: uint,
  submission-block: uint
}
```

## Core Functions

### Oracle Management

#### `register-oracle`
```clarity
(register-oracle (name (string-ascii 50)))
```
Register as a new oracle in the system.

**Parameters:**
- `name`: Display name for the oracle (max 50 characters)

**Returns:** Oracle ID on success

**Requirements:**
- Address must not be already registered

---

#### `deactivate-oracle` (Owner Only)
```clarity
(deactivate-oracle (oracle-id uint))
```
Deactivate an oracle, preventing future submissions.

### Prediction Lifecycle

#### `create-prediction`
```clarity
(create-prediction (question (string-ascii 200)) (expiry-blocks uint))
```
Create a new prediction market.

**Parameters:**
- `question`: The prediction question (max 200 characters)
- `expiry-blocks`: Number of blocks until prediction expires

**Returns:** Prediction ID on success

---

#### `submit-prediction`
```clarity
(submit-prediction (prediction-id uint) (prediction-value bool) (confidence uint))
```
Submit a prediction as a registered oracle.

**Parameters:**
- `prediction-id`: ID of the prediction to submit for
- `prediction-value`: Boolean prediction (true/false)
- `confidence`: Confidence level (1-100)

**Requirements:**
- Must be registered and active oracle
- Prediction must not be expired or resolved
- Valid confidence level (1-100)

---

#### `resolve-prediction`
```clarity
(resolve-prediction (prediction-id uint))
```
Resolve a prediction using weighted aggregation.

**Parameters:**
- `prediction-id`: ID of prediction to resolve

**Requirements:**
- Prediction must be expired
- Not already resolved
- Minimum oracle submissions met

**Algorithm:**
The final result is calculated using weighted voting:
```
Weight = Oracle_Accuracy_Score × Submission_Confidence
Final_Result = (Weighted_True_Votes × 100) > (Total_Weight × 50)
```

### Read-Only Functions

#### `get-oracle`
```clarity
(get-oracle (oracle-id uint))
```
Retrieve oracle information by ID.

#### `get-prediction`
```clarity
(get-prediction (prediction-id uint))
```
Retrieve prediction information by ID.

#### `get-oracle-submission`
```clarity
(get-oracle-submission (prediction-id uint) (oracle-id uint))
```
Retrieve specific oracle submission for a prediction.

#### `get-oracle-id-by-address`
```clarity
(get-oracle-id-by-address (oracle-address principal))
```
Get oracle ID from wallet address.

#### `can-resolve-prediction`
```clarity
(can-resolve-prediction (prediction-id uint))
```
Check if a prediction is ready for resolution.

## Configuration

### Default Settings
- **Minimum Oracles:** 3
- **Accuracy Threshold:** 70%
- **Initial Oracle Accuracy:** 100%
- **Initial Oracle Reputation:** 100

### Owner Controls

#### `set-min-oracles`
```clarity
(set-min-oracles (new-min uint))
```
Update minimum required oracles for prediction resolution.

## Deployment Guide

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/stacks/clarinet)
- STX wallet with sufficient balance

### Local Development

1. **Clone and Setup**
```bash
git clone <repository-url>
cd oracle-predict
clarinet check
```

2. **Run Tests**
```bash
npm install
npm test
```

3. **Local Deployment**
```bash
clarinet integrate
```

### Mainnet Deployment

1. **Deploy Contract**
```bash
clarinet deploy --network mainnet
```

2. **Verify Deployment**
```bash
clarinet console --network mainnet
```

## Usage Examples

### Register as Oracle
```clarity
(contract-call? .oracle-predict register-oracle "Weather Oracle")
```

### Create Prediction
```clarity
(contract-call? .oracle-predict create-prediction 
  "Will it rain in New York tomorrow?" u144) ;; ~24 hours
```

### Submit Prediction
```clarity
(contract-call? .oracle-predict submit-prediction u1 true u85)
;; prediction-id: 1, prediction: true, confidence: 85%
```

### Resolve Prediction
```clarity
(contract-call? .oracle-predict resolve-prediction u1)
```

## Error Codes

| Code | Description |
|------|-------------|
| `u100` | Owner only operation |
| `u101` | Oracle not found |
| `u102` | Prediction not found |
| `u103` | Prediction already resolved |
| `u104` | Invalid accuracy score |
| `u105` | Prediction expired |
| `u106` | Insufficient oracles |
| `u107` | Oracle already registered |
| `u108` | Oracle not active |
| `u109` | Invalid confidence level |
| `u110` | Prediction not yet expired |

## Security Considerations

### Oracle Management
- Only active oracles can submit predictions
- Historical accuracy affects future weighting
- Owner can deactivate malicious oracles

### Prediction Integrity
- Time-locked predictions prevent manipulation
- Minimum oracle requirements ensure decentralization
- Weighted aggregation reduces single points of failure

### Economic Security
- Stake requirements for oracle submissions
- Reputation system incentivizes accuracy
- Transparent performance tracking

## Gas Optimization

The contract is optimized for:
- Minimal storage operations
- Efficient data structures
- Batch processing capabilities
- Read-heavy operations

## Testing

### Unit Tests
```bash
npm test
```

### Integration Tests
```bash
clarinet integrate
```

### Coverage
Run coverage analysis:
```bash
npm run coverage
```

## Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

### Development Guidelines
- Follow Clarity best practices
- Include comprehensive tests
- Update documentation
- Maintain gas efficiency

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Roadmap

- [ ] Multi-category predictions
- [ ] Advanced staking mechanisms
- [ ] Oracle slashing conditions
- [ ] Integration with external data feeds
- [ ] Mobile-friendly interfaces
- [ ] Analytics dashboard
