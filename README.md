# ResearcherScore

A decentralized security researcher reputation tracking system built on the Stacks blockchain. This Clarity smart contract provides transparent and immutable tracking of vulnerability finding accuracy, responsible disclosure compliance, and bounty quality through multi-judge verification.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Considerations](#security-considerations)
- [License](#license)

## Overview

ResearcherScore establishes a trustless reputation system for security researchers participating in bug bounty programs. The system uses a multi-judge verification mechanism where authorized judges evaluate vulnerability reports based on three key metrics:

- **Accuracy Score**: Measures the correctness and validity of vulnerability findings
- **Disclosure Score**: Evaluates compliance with responsible disclosure practices
- **Quality Score**: Assesses the overall quality of bug reports and documentation

The overall reputation is calculated using a weighted average: 40% accuracy, 30% disclosure, and 30% quality.

## Features

- **Decentralized Reputation Tracking**: Immutable on-chain records of researcher performance
- **Multi-Judge Verification**: Minimum of 3 judges required to finalize any report evaluation
- **Anti-Gaming Protections**: Judges cannot evaluate their own reports
- **Weighted Scoring System**: Customizable weighting for different evaluation criteria
- **Report Lifecycle Management**: Full tracking from submission through finalization
- **Self-Service Registration**: Researchers can register and manage their own accounts
- **Owner-Controlled Judge Management**: Secure addition and removal of authorized judges
- **Comprehensive Statistics**: Track total researchers, reports, and judges

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Maximum Score | 100 |
| Minimum Judges Required | 3 |
| Severity Range | 1-10 |
| Category Max Length | 50 characters (ASCII) |

### Report Status Codes

| Status | Code | Description |
|--------|------|-------------|
| PENDING | 0 | Awaiting judge evaluation |
| VERIFIED | 1 | Majority of judges approved |
| REJECTED | 2 | Majority of judges rejected |
| FINALIZED | 3 | Report evaluation completed |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR_UNAUTHORIZED | u100 | Caller lacks required permissions |
| ERR_NOT_FOUND | u101 | Requested resource does not exist |
| ERR_ALREADY_EXISTS | u102 | Resource already exists |
| ERR_INVALID_PARAMS | u103 | Invalid parameters provided |
| ERR_ALREADY_JUDGED | u104 | Judge has already voted on this report |
| ERR_NOT_JUDGE | u105 | Caller is not an authorized judge |
| ERR_INSUFFICIENT_VOTES | u106 | Not enough judges have voted |
| ERR_SELF_JUDGE | u107 | Judges cannot evaluate their own reports |
| ERR_REPORT_FINALIZED | u108 | Report has already been finalized |
| ERR_NOT_REGISTERED | u109 | Researcher is not registered |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/your-org/ResearcherScore.git
   cd ResearcherScore
   ```

2. Install dependencies:
   ```bash
   cd ResearcherScore_contract
   npm install
   ```

3. Verify the installation:
   ```bash
   clarinet check
   ```

### Running Tests

Execute the test suite using Vitest:

```bash
npm test
```

Or run tests with Clarinet directly:

```bash
clarinet test
```

## Usage

### For Researchers

#### Register as a Researcher

```clarity
(contract-call? .ResearcherScore register-researcher)
```

#### Submit a Vulnerability Report

```clarity
;; Parameters: severity (1-10), category (string, max 50 chars)
(contract-call? .ResearcherScore submit-report u7 "smart-contract-vulnerability")
```

#### Check Your Reputation

```clarity
(contract-call? .ResearcherScore get-researcher-scores tx-sender)
```

#### Deactivate/Reactivate Account

```clarity
;; Deactivate
(contract-call? .ResearcherScore deactivate-researcher)

;; Reactivate
(contract-call? .ResearcherScore reactivate-researcher)
```

### For Judges

#### Evaluate a Report

```clarity
;; Parameters: report-id, is-valid, accuracy-score, disclosure-score, quality-score
(contract-call? .ResearcherScore judge-report u0 true u85 u90 u80)
```

#### Finalize a Report

```clarity
;; Can be called by anyone once minimum judges have voted
(contract-call? .ResearcherScore finalize-report u0)
```

### For Contract Owner

#### Add a Judge

```clarity
(contract-call? .ResearcherScore add-judge 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Remove a Judge

```clarity
(contract-call? .ResearcherScore remove-judge 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-researcher` | None | Register the caller as a new researcher |
| `add-judge` | `judge: principal` | Add a new authorized judge (owner only) |
| `remove-judge` | `judge: principal` | Deactivate a judge (owner only) |
| `submit-report` | `severity: uint, category: string-ascii` | Submit a new vulnerability report |
| `judge-report` | `report-id: uint, is-valid: bool, accuracy-score: uint, disclosure-score: uint, quality-score: uint` | Submit evaluation for a report |
| `finalize-report` | `report-id: uint` | Finalize a report after sufficient votes |
| `deactivate-researcher` | None | Deactivate caller's researcher account |
| `reactivate-researcher` | None | Reactivate caller's researcher account |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-researcher` | `researcher: principal` | Full researcher profile |
| `get-researcher-reputation` | `researcher: principal` | Overall reputation score |
| `get-researcher-scores` | `researcher: principal` | Detailed breakdown of all scores |
| `get-report` | `report-id: uint` | Full vulnerability report data |
| `get-report-status` | `report-id: uint` | Current status of a report |
| `get-judge` | `judge: principal` | Judge profile information |
| `check-is-judge` | `address: principal` | Boolean if address is active judge |
| `check-is-researcher` | `address: principal` | Boolean if address is registered researcher |
| `get-judgment` | `report-id: uint, judge: principal` | Specific judge's evaluation |
| `has-judge-voted` | `report-id: uint, judge: principal` | Boolean if judge has voted |
| `get-stats` | None | Total researchers, reports, and judges |
| `get-owner` | None | Contract owner principal |
| `get-min-judges-required` | None | Minimum judges needed for finalization |

## Deployment

### Local Development (Devnet)

1. Start the Clarinet console:
   ```bash
   clarinet console
   ```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
   ```bash
   clarinet deploy --testnet
   ```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
   ```bash
   clarinet deploy --mainnet
   ```

4. Verify on the [Stacks Explorer](https://explorer.stacks.co/)

## Security Considerations

### Access Control

- **Owner-Only Functions**: `add-judge` and `remove-judge` are restricted to the contract owner
- **Judge-Only Functions**: `judge-report` requires active judge status
- **Researcher-Only Functions**: `submit-report` requires researcher registration

### Anti-Gaming Mechanisms

- Judges cannot evaluate reports they submitted (prevents self-approval)
- Each judge can only vote once per report (prevents vote manipulation)
- Minimum of 3 judges required for finalization (ensures consensus)
- Majority vote determines report validity

### Data Integrity

- All scores are capped at maximum value of 100
- Severity must be within valid range (1-10)
- Reports cannot be modified after finalization
- Historical data is preserved (scores use weighted averages)

### Recommendations

1. **Judge Selection**: Carefully vet judges before adding them to the system
2. **Monitoring**: Regularly monitor judge voting patterns for anomalies
3. **Upgrades**: Consider implementing proxy patterns for future upgradability
4. **Rate Limiting**: Consider adding rate limits for report submissions in production
5. **Off-Chain Data**: Store detailed vulnerability information off-chain with on-chain hashes

## Project Structure

```
ResearcherScore/
├── README.md
├── .gitignore
└── ResearcherScore_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── vitest.config.js
    ├── contracts/
    │   └── ResearcherScore.clar
    ├── settings/
    │   └── [deployment configurations]
    └── tests/
        └── [test files]
```

## License

This project is open source. Please review the repository for specific license terms.

---

For questions, issues, or contributions, please open an issue or pull request on the project repository.
