A blockchain-based transparency system that allows parents to monitor how their tuition payments are allocated and spent by educational institutions.

## Overview

This smart contract provides complete visibility into school fee management. Parents can pay tuition fees on-chain and track exactly where their money goes - whether it's for teacher salaries, facility maintenance, educational materials, or other operational expenses. Schools can record expenditures with detailed categorization, creating an immutable audit trail that builds trust between institutions and families.

## Key Features

### For Parents
- **Payment Tracking**: Submit tuition payments directly through the blockchain with automatic receipt generation
- **Real-time Transparency**: View detailed breakdowns of how the school allocates funds across different expense categories
- **Historical Records**: Access complete payment history and expenditure reports for any time period
- **Balance Monitoring**: Check remaining balances and upcoming payment schedules
- **Refund Requests**: Submit and track refund requests with transparent approval workflows

### For Schools
- **Fee Management**: Record incoming payments with student association and categorization
- **Expense Tracking**: Log all expenditures with detailed categories and descriptions
- **Budget Allocation**: Define spending categories and budget limits for transparency
- **Financial Reporting**: Generate on-chain reports showing income vs expenses by category
- **Multi-role Administration**: Separate permissions for financial officers, administrators, and auditors

### Core Functionality
- Student registration with payment plans
- Multiple payment categories (tuition, activities, meals, transportation)
- Expense categorization (salaries, infrastructure, supplies, utilities, activities)
- Allocation transparency showing percentage breakdowns
- Payment verification and receipt generation
- Dispute resolution workflows
- Automated balance calculations
- Audit trail for all financial transactions

## Technical Architecture

### Data Structures
- **Students**: Registration records with payment plans and balance tracking
- **Payments**: Individual payment records with timestamps and categorization
- **Expenses**: School expenditure records with category and purpose
- **Categories**: Predefined spending categories with budget allocations
- **Refunds**: Request and approval tracking for payment returns

### Security Features
- Role-based access control (school admin, financial officer, auditor)
- Payment verification to prevent double-spending
- Balance validation before processing refunds
- Immutable transaction history
- School ownership verification for administrative functions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd school-fee-tracker

# Check contract syntax
clarinet check

# Run test suite
npm test
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Register a Student
```clarity
(contract-call? .school-fee-tracker register-student 
    u1 
    "John Doe" 
    u10000000)
```

### Make a Payment
```clarity
(contract-call? .school-fee-tracker make-payment 
    u1 
    u2000000 
    "tuition")
```

### Record an Expense
```clarity
(contract-call? .school-fee-tracker record-expense 
    u5000000 
    "teacher-salaries" 
    "Monthly salaries for teaching staff")
```

### View Allocation Report
```clarity
(contract-call? .school-fee-tracker get-allocation-report 
    "teacher-salaries")
```

## Contract Functions

### Public Functions
- `initialize-school`: Set up school with admin address
- `register-student`: Add new student with payment plan
- `make-payment`: Process fee payment from parent
- `record-expense`: Log school expenditure
- `request-refund`: Submit refund request
- `approve-refund`: Process approved refund
- `add-expense-category`: Create new spending category
- `update-student-balance`: Adjust student account balance

### Read-only Functions
- `get-student-info`: Retrieve student details and balance
- `get-payment-details`: Fetch specific payment record
- `get-expense-details`: View expenditure information
- `get-total-collected`: Calculate total fees received
- `get-total-spent`: Sum all recorded expenses
- `get-allocation-report`: Generate category spending report
- `get-student-payment-history`: List all payments for a student
- `verify-payment`: Confirm payment authenticity

## Data Privacy

While all transactions are recorded on-chain for transparency, personal student information is minimal and can be encrypted or hashed depending on deployment requirements. The system focuses on financial transparency rather than personal data exposure.

## Future Enhancements

- Multi-semester payment tracking
- Scholarship and financial aid integration
- Automated budget alerts when categories exceed limits
- Parent notification system for new expenses
- Integration with traditional payment gateways
- Mobile application for parents and administrators
- Data visualization dashboards for spending patterns
- Inter-school spending comparisons for benchmarking

## License

MIT License - See LICENSE file for details

## Support

For questions or issues, please open an issue in the repository or contact the development team.
