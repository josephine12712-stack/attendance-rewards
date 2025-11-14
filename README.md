
A blockchain-based platform that motivates students through token incentives for maintaining consistent attendance and achieving academic milestones.

## Overview

This system enables educational institutions to recognize and reward student commitment by distributing tokens based on attendance records and performance metrics. Students accumulate tokens that can be redeemed for various benefits within the educational ecosystem.

## Core Features

### Student Management
- Register students with unique identifiers
- Track individual attendance records
- Monitor token balances per student
- Update student status and information

### Attendance Tracking
- Record daily attendance with timestamps
- Calculate attendance streaks
- Automatic token distribution for attendance
- Historical attendance logs

### Token Distribution
- Configurable reward amounts for different achievements
- Bonus tokens for attendance streaks
- Performance-based token allocation
- Transparent reward history

### Redemption System
- Students can redeem tokens for rewards
- Track redemption history
- Multiple redemption categories
- Balance verification before redemption

### Administrative Controls
- Institution admin management
- Configure reward parameters
- Set minimum attendance thresholds
- Pause/resume system operations
- Generate statistics and reports

## Token Economics

- **Daily Attendance**: Base token reward
- **Weekly Streak**: Bonus multiplier
- **Monthly Perfect Attendance**: Premium reward
- **Performance Milestones**: Special allocations

## Smart Contract Functions

### Public Functions
- `register-student`: Enroll new students
- `mark-attendance`: Record student attendance
- `claim-attendance-reward`: Students claim earned tokens
- `redeem-tokens`: Exchange tokens for rewards
- `transfer-tokens`: Peer-to-peer token transfers

### Administrative Functions
- `add-admin`: Grant administrative privileges
- `remove-admin`: Revoke admin access
- `update-reward-config`: Modify reward parameters
- `set-system-status`: Control system operations

### Read-Only Functions
- `get-student-info`: Retrieve student details
- `get-token-balance`: Check token holdings
- `get-attendance-record`: View attendance history
- `get-streak-count`: Check current streak
- `calculate-earned-rewards`: Preview available rewards

## Data Structures

### Student Record
- Unique student ID
- Total attendance count
- Current streak counter
- Total tokens earned
- Tokens redeemed
- Registration timestamp
- Active status

### Attendance Entry
- Student ID
- Date of attendance
- Reward amount issued
- Block height reference

### Reward Configuration
- Base attendance reward
- Streak bonus percentage
- Perfect attendance bonus
- Minimum redemption amount

## Security Features

- Role-based access control
- Owner-only administrative functions
- Input validation on all operations
- Overflow protection on calculations
- Reentrancy protection on transfers
- Student identity verification

## Usage Examples

### Registering a Student
```clarity
(register-student u12345 "Alice Smith")
```

### Recording Attendance
```clarity
(mark-attendance u12345)
```

### Claiming Rewards
```clarity
(claim-attendance-reward u12345)
```

### Redeeming Tokens
```clarity
(redeem-tokens u12345 u100 "Library Book")
```

## Configuration

Administrators can adjust system parameters:
- Daily reward amount
- Streak multiplier rate
- Perfect attendance threshold
- Maximum redemption per transaction

## Benefits

**For Students:**
- Tangible recognition for consistency
- Motivation to maintain attendance
- Rewards for academic dedication
- Transparent tracking system

**For Institutions:**
- Improved attendance rates
- Data-driven insights
- Automated reward distribution
- Enhanced student engagement

## Technical Requirements

- Clarinet CLI for development
- Clarity smart contract language
- Stacks blockchain network

## Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT License - Educational Use
