# ModeratorScore

A Stacks blockchain smart contract for community moderation reputation management. This contract provides a decentralized system for tracking moderation effectiveness, bias metrics, and appeal rates with community-validated scoring through decentralized oracles.

## Overview

ModeratorScore enables transparent and accountable community moderation by creating an on-chain reputation system. The contract allows moderators to register, track their moderation actions, and have their performance validated by community oracles. It implements comprehensive metrics including effectiveness scores, bias detection, and appeal resolution mechanisms.

## Features

- **Moderator Registration and Profiles**: Self-service registration for moderators with comprehensive reputation tracking
- **Oracle-Based Validation**: Decentralized community oracles validate moderation actions for transparency
- **Action Tracking**: Complete audit trail of all moderation actions with timestamps and validation status
- **Appeal System**: Users can appeal moderation decisions with resolution tracking
- **Effectiveness Scoring**: Automated calculation of moderator effectiveness based on upheld actions and appeal outcomes
- **Bias Detection and Reporting**: Community-driven bias reporting with metric tracking
- **Reputation Management**: Dynamic reputation scores based on performance metrics
- **Consensus Mechanism**: Requires minimum 3 oracle validations for action consensus
- **Appeal Rate Metrics**: Automatic calculation of appeal rates and successful appeal rates
- **Active Status Management**: Enable/disable moderators and oracles

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Contract Owner**: Set at deployment (tx-sender)
- **Minimum Oracle Validations**: 3 validations required for consensus

### Data Structures

#### Moderators Map
Stores comprehensive moderator profiles:
- `total-actions`: Total moderation actions performed
- `upheld-actions`: Actions that were not successfully appealed
- `appealed-actions`: Number of actions that received appeals
- `successful-appeals`: Number of appeals that were successful
- `bias-reports`: Number of bias reports filed
- `effectiveness-score`: Calculated effectiveness score (0-100)
- `reputation`: Reputation tier based on performance
- `active`: Status flag for moderator account

#### Oracles Map
Tracks community validation oracles:
- `oracle-id`: Unique identifier for the oracle
- `validations-performed`: Total validations completed
- `accuracy-score`: Oracle accuracy rating (0-100)
- `active`: Status flag for oracle account

#### Moderation Actions Map
Records all moderation actions:
- `moderator`: Principal who performed the action
- `action-type`: Type of moderation action (max 32 ASCII characters)
- `timestamp`: Block height when action was recorded
- `appealed`: Whether action has been appealed
- `appeal-successful`: Result of appeal if resolved
- `validated`: Whether action has reached oracle consensus
- `validation-count`: Number of oracle validations received
- `validation-score`: Average validation score from oracles

#### Action Validations Map
Stores individual oracle validations:
- `score`: Validation score from oracle (0-100)
- `bias-detected`: Boolean flag for bias detection
- `timestamp`: Block height of validation

#### Bias Metrics Map
Tracks moderator bias statistics:
- `false-positive-rate`: Percentage of false positive actions
- `false-negative-rate`: Percentage of false negative actions
- `consistency-score`: Consistency rating based on bias reports
- `last-updated`: Block height of last metric update

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 14+ (for testing)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ModeratorScore
```

2. Navigate to the contract directory:
```bash
cd ModeratorScore_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet checks:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as a Moderator

```clarity
(contract-call? .ModeratorScore register-moderator)
```

Returns: `(ok true)` on success

### Record a Moderation Action

```clarity
(contract-call? .ModeratorScore record-moderation-action "spam-removal")
```

Returns: `(ok <action-id>)` with the unique action ID

### Oracle Validation of an Action

```clarity
(contract-call? .ModeratorScore validate-action u1 u85 false)
```

Parameters:
- `action-id`: The ID of the action to validate
- `score`: Validation score (0-100)
- `bias-detected`: Boolean flag for bias detection

### File an Appeal

```clarity
(contract-call? .ModeratorScore file-appeal u1)
```

Parameters:
- `action-id`: The ID of the action being appealed

### Resolve an Appeal (Oracle or Owner)

```clarity
(contract-call? .ModeratorScore resolve-appeal u1 true)
```

Parameters:
- `action-id`: The ID of the appealed action
- `successful`: Boolean indicating if appeal was successful

### Report Bias

```clarity
(contract-call? .ModeratorScore report-bias 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Parameters:
- `moderator`: Principal address of the moderator to report

### Query Moderator Profile

```clarity
(contract-call? .ModeratorScore get-moderator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Returns complete moderator profile data

### Get Appeal Rate

```clarity
(contract-call? .ModeratorScore get-appeal-rate 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Returns appeal rate as a percentage (0-100)

### Get Effectiveness Score

```clarity
(contract-call? .ModeratorScore get-effectiveness-score 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Returns effectiveness score (0-100)

## Contract Functions Documentation

### Public Functions

#### register-moderator
```clarity
(define-public (register-moderator))
```
Registers the transaction sender as a new moderator with initial scores.

**Returns**: `(ok true)` on success
**Errors**:
- `err-already-exists (u104)`: Moderator already registered

#### register-oracle
```clarity
(define-public (register-oracle (oracle principal)))
```
Registers a new community oracle (owner only).

**Parameters**:
- `oracle`: Principal address to register as oracle

**Returns**: `(ok true)` on success
**Errors**:
- `err-owner-only (u100)`: Only contract owner can call
- `err-already-exists (u104)`: Oracle already registered

#### record-moderation-action
```clarity
(define-public (record-moderation-action (action-type (string-ascii 32))))
```
Records a new moderation action performed by the caller.

**Parameters**:
- `action-type`: String description of action type (max 32 characters)

**Returns**: `(ok <action-id>)` with the new action ID
**Errors**:
- `err-not-found (u101)`: Moderator not registered
- `err-unauthorized (u102)`: Moderator account is inactive

#### validate-action
```clarity
(define-public (validate-action (action-id uint) (score uint) (bias-detected bool)))
```
Allows an oracle to validate a moderation action with a score.

**Parameters**:
- `action-id`: ID of the action to validate
- `score`: Validation score (0-100)
- `bias-detected`: Whether bias was detected

**Returns**: `(ok true)` on success
**Errors**:
- `err-invalid-oracle (u103)`: Caller is not a registered oracle
- `err-not-found (u101)`: Action not found
- `err-unauthorized (u102)`: Oracle account is inactive
- `err-invalid-value (u105)`: Score exceeds 100
- `err-already-validated (u106)`: Oracle already validated this action

#### file-appeal
```clarity
(define-public (file-appeal (action-id uint)))
```
Files an appeal against a moderation action.

**Parameters**:
- `action-id`: ID of the action being appealed

**Returns**: `(ok true)` on success
**Errors**:
- `err-not-found (u101)`: Action not found
- `err-already-exists (u104)`: Action already appealed

#### resolve-appeal
```clarity
(define-public (resolve-appeal (action-id uint) (successful bool)))
```
Resolves an appeal (callable by owner or oracles).

**Parameters**:
- `action-id`: ID of the appealed action
- `successful`: Whether the appeal is successful

**Returns**: `(ok true)` on success
**Errors**:
- `err-not-found (u101)`: Action not found or not appealed
- `err-unauthorized (u102)`: Caller is not owner or oracle
- `err-not-validated (u107)`: Action not yet validated by oracles

#### report-bias
```clarity
(define-public (report-bias (moderator principal)))
```
Reports bias for a specific moderator.

**Parameters**:
- `moderator`: Principal address of the moderator

**Returns**: `(ok true)` on success
**Errors**:
- `err-not-found (u101)`: Moderator not found

### Read-Only Functions

#### get-moderator
```clarity
(define-read-only (get-moderator (moderator principal)))
```
Retrieves complete moderator profile.

**Returns**: `(ok (some {...}))` with moderator data or `(ok none)`

#### get-oracle
```clarity
(define-read-only (get-oracle (oracle principal)))
```
Retrieves oracle information.

**Returns**: `(ok (some {...}))` with oracle data or `(ok none)`

#### get-action
```clarity
(define-read-only (get-action (action-id uint)))
```
Retrieves moderation action details.

**Returns**: `(ok (some {...}))` with action data or `(ok none)`

#### get-bias-metrics
```clarity
(define-read-only (get-bias-metrics (moderator principal)))
```
Retrieves bias metrics for a moderator.

**Returns**: `(ok (some {...}))` with bias metrics or `(ok none)`

#### get-appeal-rate
```clarity
(define-read-only (get-appeal-rate (moderator principal)))
```
Calculates the percentage of actions that were appealed.

**Returns**: `(ok <percentage>)` as uint (0-100)

#### get-successful-appeal-rate
```clarity
(define-read-only (get-successful-appeal-rate (moderator principal)))
```
Calculates the percentage of appeals that were successful.

**Returns**: `(ok <percentage>)` as uint (0-100)

#### get-action-validation
```clarity
(define-read-only (get-action-validation (action-id uint) (oracle principal)))
```
Retrieves a specific oracle's validation of an action.

**Returns**: `(ok (some {...}))` with validation data or `(ok none)`

#### get-effectiveness-score
```clarity
(define-read-only (get-effectiveness-score (moderator principal)))
```
Retrieves the effectiveness score for a moderator.

**Returns**: `(ok <score>)` as uint (0-100)

### Private Functions

#### update-moderator-effectiveness
Calculates and updates moderator effectiveness score based on:
- Base score from upheld actions ratio
- Penalties for successful appeals
- Penalties for bias reports
- Automatic reputation tier assignment

#### update-bias-metrics
Updates bias metrics including:
- False positive rate calculation
- Consistency score based on bias reports
- Timestamp tracking

## Deployment Guide

### Deploy to Devnet

1. Start local devnet:
```bash
clarinet integrate
```

2. Deploy contract:
```bash
clarinet deploy --devnet
```

### Deploy to Testnet

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Or deploy manually using Stacks Explorer with your wallet

### Deploy to Mainnet

1. Review and finalize contract code

2. Audit the contract thoroughly

3. Configure mainnet settings in `settings/Mainnet.toml`

4. Deploy using a secure wallet:
```bash
clarinet deploy --mainnet
```

5. Verify contract on Stacks Explorer

### Post-Deployment Steps

1. Register initial community oracles using `register-oracle`
2. Document the contract address for frontend integration
3. Set up monitoring for contract events
4. Create user documentation for moderators and community members

## Security Notes

### Access Control

- **Owner-Only Functions**: `register-oracle` can only be called by the contract owner
- **Oracle-Only Functions**: `validate-action` requires registered oracle status
- **Moderator-Only Functions**: `record-moderation-action` requires active moderator status
- **Appeal Resolution**: Limited to contract owner and registered oracles

### Validation Requirements

- Minimum 3 oracle validations required for consensus
- Scores must be between 0-100
- Each oracle can only validate an action once
- Actions must be validated before appeals can be resolved

### Best Practices

1. **Oracle Selection**: Carefully vet and select trusted community oracles
2. **Regular Audits**: Periodically review moderator performance metrics
3. **Bias Monitoring**: Track bias reports and take appropriate action
4. **Appeal Timeliness**: Resolve appeals promptly to maintain system trust
5. **Score Validation**: Oracles should use consistent scoring criteria

### Known Limitations

- False negative rate calculation requires additional data not currently tracked
- No built-in mechanism to remove or replace inactive oracles
- Reputation scores are calculated but not enforced in contract logic
- No time limits on appeals or validations
- Action types are stored as strings without validation

### Upgrade Considerations

This contract does not include upgrade mechanisms. If upgrades are needed:
- Deploy a new contract version
- Migrate data through read/write operations
- Update frontend to point to new contract
- Consider implementing a contract registry pattern for future deployments

## Error Codes

- `u100` - Owner only: Caller is not the contract owner
- `u101` - Not found: Requested data does not exist
- `u102` - Unauthorized: Caller lacks required permissions or account is inactive
- `u103` - Invalid oracle: Caller is not a registered oracle
- `u104` - Already exists: Resource already registered
- `u105` - Invalid value: Parameter value is outside acceptable range
- `u106` - Already validated: Oracle has already validated this action
- `u107` - Not validated: Action has not reached validation consensus

## License

This project is provided as-is for educational and development purposes.

## Contributing

Contributions are welcome. Please ensure all code changes include appropriate tests and documentation updates.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
