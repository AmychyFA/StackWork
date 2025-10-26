# StackWork 🔗💼

A decentralized job board built on the Stacks blockchain, enabling trustless connections between employers and freelancers with Bitcoin-backed escrow payments.

## Overview

StackWork revolutionizes freelance marketplaces by removing intermediaries and leveraging smart contracts for secure, transparent transactions. Employers post jobs with escrowed funds, freelancers apply with proposals, and payments are automatically released upon completion.

## Features

### For Employers
- **Post Jobs** - Create job listings with descriptions, budgets, and deadlines
- **Automatic Escrow** - Funds are held securely in smart contract
- **Select Freelancers** - Review applications and choose the best candidate
- **Release Payment** - Mark jobs complete and automatically pay freelancers
- **Cancel & Refund** - Cancel open jobs and receive full refund

### For Freelancers
- **Create Profile** - Build your on-chain reputation
- **Browse Jobs** - Find opportunities matching your skills
- **Submit Proposals** - Apply with custom bids and proposals
- **Earn in STX** - Get paid directly in STX tokens
- **Build Reputation** - Track completed jobs and earnings on-chain

### Platform Features
- **Trustless Escrow** - Smart contract holds funds until job completion
- **Transparent Fees** - 2.5% platform fee (adjustable by admin)
- **On-Chain Reputation** - Track jobs completed, earnings, and ratings
- **No Chargebacks** - Immutable payment records on Bitcoin
- **Decentralized** - No single point of failure

## Smart Contract Functions

### User Management
- `create-profile` - Create user profile with username and bio
- `get-user-profile` - Retrieve user profile information

### Job Management
- `post-job` - Create new job listing with escrow
- `get-job` - Retrieve job details
- `cancel-job` - Cancel job and refund escrow (open jobs only)
- `complete-job` - Mark job complete and release payment

### Applications
- `apply-to-job` - Submit application with proposal and bid
- `get-application` - Retrieve application details
- `has-applied` - Check if user has applied to job
- `select-freelancer` - Choose freelancer for job (employers only)

### Platform
- `get-platform-fee` - View current platform fee
- `set-platform-fee` - Update platform fee (admin only)

## Usage Examples

### Creating a Profile

```clarity
(contract-call? .stackwork create-profile "alice-dev" u"Full-stack developer with 5 years experience")
```

### Posting a Job

```clarity
;; Post job with 1000 STX budget, deadline at block 100000
(contract-call? .stackwork post-job 
  "Build DeFi Dashboard" 
  u"Need React developer for DeFi analytics dashboard"
  u1000000000 ;; 1000 STX in micro-STX
  u100000)
```

### Applying to a Job

```clarity
(contract-call? .stackwork apply-to-job 
  u1 
  u"I have 3 years React experience and have built similar dashboards" 
  u800000000) ;; Bidding 800 STX
```

### Completing a Job

```clarity
;; Employer releases payment
(contract-call? .stackwork complete-job u1)
```

## Security Considerations

- **Escrow Protection** - Funds locked in contract until completion
- **Authorization Checks** - Only employers can complete/cancel their jobs
- **No Double Applications** - Freelancers can't apply twice to same job
- **Fee Limits** - Platform fee capped at 10%
- **Immutable Records** - All transactions recorded on Bitcoin

## Roadmap

- [ ] Dispute resolution mechanism
- [ ] Milestone-based payments
- [ ] Reputation/rating system
- [ ] Multi-sig for large contracts
- [ ] Integration with Stacks NFTs for credentials
- [ ] Cross-chain payments (Bitcoin L1)
- [ ] DAO governance for platform fees

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request
