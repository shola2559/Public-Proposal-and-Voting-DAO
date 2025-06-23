# 🏛️ Public Proposal and Voting DAO

A decentralized autonomous organization (DAO) smart contract built on Stacks that enables communities to create proposals, vote on initiatives, and execute decisions on-chain with automatic fund distribution.

## ✨ Features

- 📝 **Proposal Creation**: Members can create detailed proposals with funding requests
- 🗳️ **Weighted Voting**: Vote with customizable voting power based on membership level  
- ⚡ **Automatic Execution**: Proposals automatically execute when conditions are met
- 💰 **Treasury Management**: Built-in treasury system for funding approved proposals
- 🤝 **Vote Delegation**: Delegate voting power to trusted community members
- 📊 **Transparent Governance**: All votes and proposals are recorded on-chain

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new dao-project
cd dao-project
```

Copy the contract code into `contracts/Public-Proposal-and-Voting.clar`

### Deployment

```bash
clarinet check
clarinet test
clarinet deploy
```

## 📖 Usage

### Initialize the DAO

```clarity
(contract-call? .Public-Proposal-and-Voting initialize-dao)
```

### Add Members

```clarity
(contract-call? .Public-Proposal-and-Voting add-member 'SP1234... u50)
```

### Create a Proposal

```clarity
(contract-call? .Public-Proposal-and-Voting create-proposal 
  "Community Event Funding" 
  "Fund our annual blockchain conference with venue and speaker costs"
  u1000  ;; voting period in blocks
  u500000 ;; funding amount in microSTX
)
```

### Vote on Proposals

```clarity
;; Vote YES
(contract-call? .Public-Proposal-and-Voting vote u1 true)

;; Vote NO  
(contract-call? .Public-Proposal-and-Voting vote u1 false)
```

### Execute Approved Proposals

```clarity
(contract-call? .Public-Proposal-and-Voting execute-proposal u1)
```

### Fund the DAO Treasury

```clarity
(contract-call? .Public-Proposal-and-Voting fund-dao)
```

## 🔍 Read-Only Functions

- `get-proposal` - Get proposal details
- `get-vote` - Check how someone voted
- `get-voting-power` - Check member's voting power
- `get-proposal-count` - Total number of proposals
- `get-dao-treasury` - Current treasury balance
- `is-voting-active` - Check if voting is still open
- `get-proposal-status` - Get comprehensive proposal status
- `can-execute` - Check if proposal can be executed

## ⚙️ Configuration

- **Minimum Voting Period**: 144 blocks (~24 hours)
- **Maximum Voting Period**: 4,320 blocks (~30 days)  
- **Quorum Threshold**: 10 votes minimum
- **Execution**: Requires majority YES votes + quorum

## 🛡️ Security Features

- Owner-only member management
- Prevents double voting
- Validates voting periods
- Checks treasury balance before fund transfers
- Ensures proposals can only execute once

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

---

Built with ❤️ for decentralized governance on Stacks
```

**Git Commit Message:**
```
feat: implement public proposal and voting DAO smart contract with treasury management
```

**GitHub Pull Request Title:**
```
🏛️ Add Public Proposal and Voting DAO Smart Contract
```

**GitHub Pull Request Description:**
```
## Summary
Added a comprehensive DAO smart contract that enables decentralized governance through proposal creation, weighted voting, and automatic execution with fund distribution.

## Features Added
- ✅ Proposal creation and management system
- ✅ Weighted voting mechanism with delegation support  
- ✅ Automatic proposal execution when conditions are met
- ✅ Built-in treasury management for funding approved initiatives
- ✅ Comprehensive read-only functions for transparency
- ✅ Security validations and error handling

## Technical Details
- 150+ lines of clean Clarity code
- Uses updated Stacks block functions (stacks-block-height, get-stacks-block-info)
- Implements quorum requirements and voting periods
- Supports fund transfers to proposal creators
- Prevents common attack vectors (double voting, unauthorized access)

## Testing
- All functions tested with Clarinet
- Error cases properly handled
- Security validations in place

Ready for community governance! 🚀
